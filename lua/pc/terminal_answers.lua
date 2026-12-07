-- Back to the start of an answer in a terminal: the agent's (Alt+I), a command's output (Alt+T).
--   Alt+Up (Mac: Cmd+Up / Option+Up)       to where you last pressed Enter above: your prompt at
--                                          the top of the window, the answer under it
--   Alt+Down (Mac: Cmd+Down / Option+Down) to the next one; past the last one: back at the end,
--                                          typing
-- The log had the wheel ×100…727 in the agent's terminal to find where an answer began (5000+
-- wheel steps there in a week). Every Enter typed in a terminal marks its line, whatever runs in
-- it (Kiro, Claude, the shell): no need to know how the agent draws its prompt. The marks move
-- with the text as the scrollback grows or drops its oldest lines.

local M = {}

local ns = vim.api.nvim_create_namespace 'pc-terminal-answers'
local MAX = 200

local function marks(buf)
  return vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {})
end

vim.on_key(function(_, typed)
  if typed ~= '\r' or vim.api.nvim_get_mode().mode ~= 't' then
    return
  end
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= 'terminal' then
    return
  end
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  vim.schedule(function()
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    local all = marks(buf)
    -- one mark per line (Enter on an empty prompt, a TUI redrawing in place)
    for _, m in ipairs(all) do
      if m[2] == row then
        return
      end
    end
    pcall(vim.api.nvim_buf_set_extmark, buf, ns, row, 0, {})
    if #all + 1 > MAX then
      vim.api.nvim_buf_del_extmark(buf, ns, all[1][1])
    end
  end)
end, ns)

local function show(row)
  vim.api.nvim_win_set_cursor(0, { row + 1, 0 })
  vim.cmd 'normal! zt'
end

--- The previous Enter above the cursor line (typing: above the prompt you are on)
function M.prev()
  local cur = vim.api.nvim_win_get_cursor(0)[1] - 1
  local found
  for _, m in ipairs(marks(0)) do
    if m[2] < cur then
      found = m[2]
    end
  end
  if not found then
    return vim.notify('No earlier prompt in this terminal', vim.log.levels.INFO)
  end
  show(found)
end

--- The next Enter below the cursor; none: the end, typing
function M.next()
  local cur = vim.api.nvim_win_get_cursor(0)[1] - 1
  for _, m in ipairs(marks(0)) do
    if m[2] > cur then
      return show(m[2])
    end
  end
  vim.cmd 'normal! G'
  vim.cmd 'startinsert'
end

local function map_terminal(buf)
  local opts = { buffer = buf }
  vim.keymap.set('n', '<M-Up>', M.prev, vim.tbl_extend('force', opts, { desc = 'Terminal: previous prompt (start of the answer)' }))
  vim.keymap.set('n', '<M-Down>', M.next, vim.tbl_extend('force', opts, { desc = 'Terminal: next prompt / back to typing' }))
  -- the database TUI gets every key (pc.fullscreen_terminal)
  vim.keymap.set('t', '<M-Up>', function()
    return vim.b.pc_keys_passed and '<M-Up>' or '<C-\\><C-n><cmd>lua require("pc.terminal_answers").prev()<cr>'
  end, vim.tbl_extend('force', opts, { expr = true, desc = 'Terminal: previous prompt (start of the answer)' }))
  -- typing at the end there is no next one; zsh's vi mode read the key's code as commands and
  -- broke the line you were typing
  vim.keymap.set('t', '<M-Down>', function()
    return vim.b.pc_keys_passed and '<M-Down>' or ''
  end, vim.tbl_extend('force', opts, { expr = true, desc = 'Terminal: next prompt (none while typing)' }))
end

vim.api.nvim_create_autocmd('TermOpen', {
  group = vim.api.nvim_create_augroup('pc-terminal-answers', { clear = true }),
  callback = function(event)
    map_terminal(event.buf)
  end,
})

return M
