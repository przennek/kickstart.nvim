-- Project windows, like the FrameSwitcher plugin: every project is a tmux session
-- (same naming as ~/.local/bin/tmux-sessionizer).
--   Alt+F2, <leader>P   pick a project: open sessions first, then directories
--                       from ~/Projects, ~/IdeaProjects and ~/.config

local M = {}

M.ROOTS = { '~/Projects', '~/IdeaProjects', '~/.config' }

local function in_tmux()
  return vim.env.TMUX ~= nil
end

local function tmux(args)
  return vim.system(vim.list_extend({ 'tmux' }, args), { text = true }):wait()
end

local function session_name(dir)
  return (vim.fs.basename(dir):gsub('%.', '_'))
end

-- Open sessions, most recently used first
local function sessions()
  local out = tmux({ 'list-sessions', '-F', '#{session_last_attached} #{session_name} #{session_path}' }).stdout or ''
  local list = {}
  for line in out:gmatch '[^\n]+' do
    local time, name, path = line:match '^(%d*) (%S+) (.*)$'
    table.insert(list, { time = tonumber(time) or 0, name = name, path = path })
  end
  table.sort(list, function(a, b)
    return a.time > b.time
  end)
  return list
end

local function same_dir(a, b)
  return vim.fs.normalize(vim.fn.fnamemodify(a, ':p')):gsub('/$', '') == vim.fs.normalize(vim.fn.fnamemodify(b, ':p')):gsub('/$', '')
end

-- The session of `dir`: the open one started there, else a new one. Two projects with the same
-- directory name (~/Projects/x and ~/.config/x, worktrees named alike) got one session: switching
-- to the second one went to the first one's Neovim, and its diffs were of the other project
-- (the user, 2026-12-07). The name is the directory's, with its parent's added when taken.
local function session_for(dir)
  local taken = {}
  for _, s in ipairs(sessions()) do
    if same_dir(s.path, dir) then
      return s.name, true
    end
    taken[s.name] = true
  end
  local name = session_name(dir)
  if taken[name] then
    name = session_name(vim.fs.dirname(dir)) .. '_' .. name
  end
  local base, n = name, 2
  while taken[name] do
    name, n = base .. n, n + 1
  end
  return name, false
end

local function open(dir)
  if not in_tmux() then
    vim.cmd.tcd(vim.fn.fnameescape(dir))
    return require('telescope.builtin').find_files()
  end
  local name, exists = session_for(dir)
  if not exists then
    tmux { 'new-session', '-ds', name, '-c', dir }
  end
  tmux { 'switch-client', '-t', '=' .. name }
end
M._session_for = session_for

function M.pick()
  local items, seen = {}, {}
  local current = in_tmux() and vim.trim(tmux({ 'display-message', '-p', '#{session_path}' }).stdout or '') or nil
  -- one entry per directory (a session is the directory it was started in, not its name)
  local function shown(dir)
    for _, d in ipairs(seen) do
      if same_dir(d, dir) then
        return true
      end
    end
    return current and same_dir(dir, current)
  end
  if in_tmux() then
    for _, s in ipairs(sessions()) do
      if not shown(s.path) then
        table.insert(items, { label = '● ' .. s.name .. '  ' .. vim.fn.fnamemodify(s.path, ':~'), dir = s.path })
        table.insert(seen, s.path)
      end
    end
  end
  for _, root in ipairs(M.ROOTS) do
    for name, type in vim.fs.dir(vim.fn.expand(root)) do
      local dir = vim.fn.expand(root) .. '/' .. name
      if type == 'directory' and not shown(dir) then
        table.insert(items, { label = '  ' .. vim.fn.fnamemodify(dir, ':~'), dir = dir })
      end
    end
  end
  vim.ui.select(items, {
    prompt = 'Switch project (● = open)',
    format_item = function(item)
      return item.label
    end,
  }, function(item)
    if item then
      open(item.dir)
    end
  end)
end

require('pc.keys').map('n', 'M-F2', M.pick, { desc = 'Switch Project' })
vim.keymap.set('n', '<leader>P', M.pick, { desc = 'Switch Project' })

return M
