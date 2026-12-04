-- [[ Basic Keymaps ]]
--  See `:help vim.keymap.set()`

-- netrw
-- vim.keymap.set('n', '<leader>pv', vim.cmd.Ex)

-- <Esc> clears the search highlight (and closes a diff); it is defined in split_diff.lua

-- Exit terminal mode in the builtin terminal with a shortcut that is a bit easier
-- for people to discover. Otherwise, you normally need to press <C-\><C-n>, which
-- is not what someone will guess without a bit more experience.
--
-- NOTE: This won't work in all terminal emulators/tmux/etc. Try your own mapping
-- or just use <C-\><C-n> to exit terminal mode
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- [[ Ported from .ideavimrc ]]
local map = vim.keymap.set
local keys = require 'pc.keys'

-- Escape
map('i', 'jk', '<Esc>`^', { desc = 'Escape' })
map('i', '<C-q>', '<Esc>`^', { desc = 'Escape' })
map({ 'n', 'v', 'o' }, '<C-q>', '<Esc>', { desc = 'Escape' })
map('c', '<C-q>', '<C-c>', { desc = 'Escape' })

-- Insert mode arrows
map('i', '<C-h>', '<Left>')
map('i', '<C-j>', '<Down>')
map('i', '<C-k>', '<Up>')
map('i', '<C-l>', '<Right>')

-- Visual mode: Ctrl+J/K move and scroll the screen with the cursor, Ctrl+H/L move left/right
-- (in normal mode Ctrl+H/J/K/L switch splits / tmux panes, as in .ideavimrc)
map('x', '<C-j>', 'gj<C-e>')
map('x', '<C-k>', 'gk<C-y>')
map('x', '<C-h>', 'h')
map('x', '<C-l>', 'l')

-- Previous / next f/t match
map({ 'n', 'v', 'o' }, 'H', ',', { desc = 'Previous f/t match' })
map({ 'n', 'v', 'o' }, 'L', ';', { desc = 'Next f/t match' })

-- Editing
map('n', 'U', '<C-r>', { desc = 'Redo' })
map('n', 'K', 'ciw', { desc = 'Change word' })
map('n', 'J', 'ci"', { desc = 'Change in double quotes' })
map('n', '<leader>J', 'J', { desc = '[J]oin lines' })
map('v', '<', '<gv')
map('v', '>', '>gv')
map('n', '<leader>a', 'ggVG', { desc = 'Select [a]ll' })
map('n', '<leader>I', 'gg=G``', { desc = '[I]ndent whole file' })
map('n', '<leader>i', '==', { desc = '[i]ndent line' })
map('v', '<leader>i', '=', { desc = '[i]ndent selection' })

-- <CR> enters the command line, but only in regular file buffers
-- (quickfix, help etc. keep their own <CR>)
map('n', '<CR>', function()
  return vim.bo.buftype == '' and ':' or '<CR>'
end, { expr = true, desc = 'Command line' })

-- [[ IDE-like actions that don't need LSP ]]
-- (<leader>d is the Git branches popup now, as in the new .ideavimrc)
map('n', '<leader>bd', function()
  require('mini.bufremove').delete()
end, { desc = '[B]uffer: close file (keep window)' })

-- Jump to last / next change (Ctrl+Alt+P / N in .ideavimrc) = Neovim's change list
map('n', '<C-M-p>', 'g;', { desc = 'Jump to last change' })
map('n', '<C-M-n>', 'g,', { desc = 'Jump to next change' })

-- Cmd shortcuts from the macOS keymap, on Alt (the key next to space, like Cmd with Karabiner)
map('n', '<M-/>', 'gcc', { remap = true, desc = 'Comment line' })
map('x', '<M-/>', 'gc', { remap = true, desc = 'Comment selection' })
-- the whole statement (lua/pc/move_statement.lua); a selection moves as lines
map('n', '<M-S-Down>', function()
  require('pc.move_statement').move(1)
end, { desc = 'Move statement down' })
map('n', '<M-S-Up>', function()
  require('pc.move_statement').move(-1)
end, { desc = 'Move statement up' })
map('x', '<M-S-Down>', ":move '>+1<CR>gv=gv", { desc = 'Move selection down' })
map('x', '<M-S-Up>', ":move '<-2<CR>gv=gv", { desc = 'Move selection up' })
map('n', '<M-s>', '<cmd>wall<CR>', { desc = 'Save all' })
-- Replace word under cursor in file (gdefault already replaces every match in a line)
map('n', '<M-r>', [[:%s/\<<C-r><C-w>\>//<Left>]], { desc = 'Replace' })
map('n', '<M-e>', function()
  require('telescope.builtin').oldfiles { cwd_only = true }
end, { desc = 'Recent Files' })
map('n', '<M-E>', function()
  require('telescope.builtin').jumplist()
end, { desc = 'Recent locations' })
map({ 'n', 'i' }, '<M-V>', function()
  require('pc.clipboard_history').pick()
end, { desc = 'Paste from history' })

-- Scratch file (New Scratch File): an unnamed buffer with a filetype you pick
map('n', '<leader>N', function()
  vim.ui.select({ 'java', 'sql', 'json', 'yaml', 'python', 'markdown', 'sh', 'text' }, { prompt = 'Scratch file type' }, function(ft)
    if ft then
      vim.cmd 'enew'
      vim.bo.buftype = 'nofile'
      vim.bo.filetype = ft
    end
  end)
end, { desc = '[N]ew scratch file' })

-- Back / Forward (Ctrl+Alt+H/L in IDEA, but Ctrl+Alt+H/L switches GNOME workspaces here)
-- (in a diff, Back leaves the whole diff instead of stepping back in one side: pc.diff_ui)
-- A place in a file an agent / git rewrote shorter (reloaded: Neovim does not move the marks then)
-- said "E19: Mark has invalid line number" on every press and stayed put (the log 2026-11-26);
-- such places are passed over, as IDEA does
local function jump(key)
  local count = vim.v.count1
  for _ = 1, 100 do
    local buf, pos = vim.api.nvim_get_current_buf(), vim.api.nvim_win_get_cursor(0)
    local ok, err = pcall(vim.cmd, 'normal! ' .. count .. key)
    count = 1
    if ok then
      return
    end
    if not tostring(err):find('E19', 1, true) then
      return
    end
    -- it did get to that file: done; still the same place: the next one
    if vim.api.nvim_get_current_buf() ~= buf or not vim.deep_equal(vim.api.nvim_win_get_cursor(0), pos) then
      return
    end
  end
end
map('n', '<M-h>', function()
  if require('pc.diff_ui').active() then
    vim.schedule(require('pc.diff_ui').close)
    return
  end
  jump '\15'
end, { desc = 'Back' })
map('n', '<M-l>', function()
  jump '\t'
end, { desc = 'Forward' })

-- Problems: F2 / Shift+F2 = next / previous, Alt+F1 = error description
-- Alt+6 window is in ide-ui.lua
local function jump_diag(count)
  return function()
    vim.diagnostic.jump { count = count, float = true }
  end
end
map('n', '<F2>', jump_diag(1), { desc = 'Next problem' })
keys.map('n', 'S-F2', jump_diag(-1), { desc = 'Previous problem' })
keys.map('n', 'M-F1', vim.diagnostic.open_float, { desc = 'Show error description' })

-- Ctrl+T (back from a tag) says nothing when there's nowhere to go back to, instead of E73
-- (a Ctrl+T meant for the agent terminal that lands in the editor)
map('n', '<C-t>', function()
  pcall(vim.cmd, vim.v.count1 .. 'pop')
end, { desc = 'Back from tag' })

-- Option+Left / Option+Right (Alt): a word left / right, as on macOS; unmapped, Neovim took Alt+key
-- as Esc then the key (the log: <Left> <Esc> <Left> <Esc>… one character at a time, then b)
map({ 'n', 'x', 'o' }, '<M-Left>', 'b', { desc = 'Word left' })
map({ 'n', 'x', 'o' }, '<M-Right>', 'w', { desc = 'Word right' })
map({ 'i', 'c' }, '<M-Left>', '<C-Left>', { desc = 'Word left' })
map({ 'i', 'c' }, '<M-Right>', '<C-Right>', { desc = 'Word right' })
map('i', '<M-BS>', '<C-w>', { desc = 'Delete the word before the cursor' })
