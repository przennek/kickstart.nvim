-- Ctrl+H/J/K/L from a terminal window (vim-tmux-navigator's own terminal mappings are Vim's:
-- `<C-w>:` in Neovim types the command into the shell)

local M = {}

-- The process group in the terminal's foreground when it is a program (fzf, less, vim, htop, a
-- database TUI, an agent…) instead of the shell, else nil. (`ps`: /proc is Linux only, on macOS
-- the key always moved and hid lazysql)
local function foreground(buf)
  local pid = vim.b[buf].terminal_job_pid
  if not pid then
    return nil
  end
  local out = vim.system({ 'ps', '-o', 'tpgid=', '-p', tostring(pid) }, { text = true }):wait()
  local tpgid = out.code == 0 and tonumber(vim.trim(out.stdout or ''))
  return tpgid and tpgid > 0 and tpgid ~= pid and tpgid or nil
end

--- Is a program running in the terminal instead of the shell? Then the key is that program's.
function M.program_running(buf)
  return foreground(buf) ~= nil
end

-- Agents in a terminal (the Alt+I one, or started in Alt+T): Ctrl+H / Ctrl+L still move left /
-- right, to a split or the tmux pane beside Neovim (the user, 2026-12-07: "nie da się skoczyć z
-- panelu z agentem na lewo prawo"; in their prompts Ctrl+H is only a second Backspace and
-- Ctrl+L a redraw). Ctrl+J / Ctrl+K stay theirs: a new line in the prompt, delete to the end.
M.AGENTS = { '^kiro', '^claude', '^codex', '^q$', '^qchat', '^gemini', '^aider', '^opencode', '^cursor%-agent', '^amp$' }
local AGENT_KEYS = { h = true, l = true }

--- Is the program in the foreground of the terminal an agent CLI?
function M.agent_running(buf)
  local group = foreground(buf)
  if not group then
    return false
  end
  -- the group's leader; `args` too: on macOS comm is a path, an npm agent is `node …/claude`
  local out = vim.system({ 'ps', '-o', 'comm=,args=', '-p', tostring(group) }, { text = true }):wait()
  if out.code ~= 0 then
    return false
  end
  for _, word in ipairs(vim.split(vim.trim(out.stdout or ''), '%s+', { trimempty = true })) do
    local name = vim.fs.basename(word)
    for _, pattern in ipairs(M.AGENTS) do
      if name:match(pattern) then
        return true
      end
    end
  end
  return false
end

--- Keys for an expr mapping of Ctrl+<key> in Terminal mode
function M.keys(key, dir)
  local buf = vim.api.nvim_get_current_buf()
  if M.program_running(buf) and not (AGENT_KEYS[key] and M.agent_running(buf)) then
    return '<C-' .. key .. '>'
  end
  return ('<C-\\><C-n><cmd>lua require("pc.terminal_nav").navigate %q<cr>'):format(dir)
end

-- Is this Neovim's tmux pane (still) the active one? true outside tmux
local function own_pane_active()
  local pane = vim.env.TMUX_PANE
  if not (vim.env.TMUX and pane) then
    return true
  end
  local out = vim.system({ 'tmux', 'display-message', '-p', '-t', pane, '#{pane_active}' }, { text = true }):wait()
  return out.code ~= 0 or vim.trim(out.stdout) == '1'
end

local WINCMD = { Left = 'h', Down = 'j', Up = 'k', Right = 'l' }
local EDGE = { Left = 'left', Down = 'bottom', Up = 'top', Right = 'right' }

-- Is there nothing to move to that way from `win`: no split, no tmux pane beside Neovim's?
local function at_edge(win, dir)
  local split = vim.api.nvim_win_call(win, function()
    return vim.fn.winnr(WINCMD[dir]) ~= vim.fn.winnr()
  end)
  if split then
    return false
  end
  local pane = vim.env.TMUX_PANE
  if not (vim.env.TMUX and pane) then
    return true
  end
  local out = vim.system({ 'tmux', 'display-message', '-p', '-t', pane, '#{pane_at_' .. EDGE[dir] .. '}' }, { text = true }):wait()
  return out.code ~= 0 or vim.trim(out.stdout) == '1'
end

-- The window a popup terminal (Alt+I agent, Alt+T float) covers: the one you came from
local function under_popup()
  local prev = vim.fn.win_getid(vim.fn.winnr '#')
  if prev ~= 0 and vim.api.nvim_win_get_config(prev).relative == '' then
    return prev
  end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(w).relative == '' then
      return w
    end
  end
end

-- Leaves typing and moves; staying in the same window (no split / pane that way) types in the
-- shell again. Ctrl+L with nothing to the right clears the screen as in any terminal (the tmux
-- prefix + Ctrl+L sends the same key). From a popup terminal over the editor the move starts at
-- the window under it: the split or tmux pane beside it, the popup hides; nothing there, the
-- popup stays and you type on (moving "left" into the window under it went nowhere you could see)
function M.navigate(dir)
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_get_current_buf()
  local stay = function()
    vim.cmd 'startinsert'
    if dir == 'Right' and own_pane_active() then
      pcall(vim.api.nvim_chan_send, vim.bo[buf].channel, vim.keycode '<C-l>')
    end
  end
  if vim.api.nvim_win_get_config(win).relative ~= '' then
    local under = under_popup()
    if not under or at_edge(under, dir) then
      return stay()
    end
    vim.api.nvim_set_current_win(under)
    if vim.fn.winnr(WINCMD[dir]) == vim.fn.winnr() then
      -- no split that way: straight to the tmux pane (TmuxNavigate would look at the popup)
      vim.system({ 'tmux', 'select-pane', '-t', vim.env.TMUX_PANE, '-' .. dir:sub(1, 1) }):wait()
      -- back in this pane (Ctrl+L / Ctrl+H from there): the agent is shown again, typing
      local name = require('pc.fullscreen_terminal').name_of(buf)
      if name then
        M.reopen = { name = name, win = under }
      end
      return
    end
    vim.cmd('wincmd ' .. WINCMD[dir])
    return
  end
  vim.cmd('TmuxNavigate' .. dir)
  if vim.api.nvim_get_current_win() == win and vim.bo.buftype == 'terminal' then
    stay()
  end
end

vim.api.nvim_create_autocmd('FocusGained', {
  group = vim.api.nvim_create_augroup('pc-terminal-nav', { clear = true }),
  callback = function()
    local back = M.reopen
    M.reopen = nil
    local term = require 'pc.fullscreen_terminal'
    if back and vim.api.nvim_get_current_win() == back.win and not term.is_open(back.name) then
      vim.schedule(function()
        term.toggle(back.name)
      end)
    end
  end,
})

return M
