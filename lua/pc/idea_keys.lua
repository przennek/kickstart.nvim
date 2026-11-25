-- The rest of your IntelliJ keymap (macOS keymap, Cmd -> Alt) that isn't part of a feature
-- module. Keys a terminal can't send (Ctrl+Tab, Ctrl+Shift+<letter>, Ctrl+Enter) are
-- translated by Alacritty into Ctrl+Shift+F1…F7, which arrive here as F37…F43 (named in pc.keys).
-- The full IDEA ↔ Neovim comparison is in ~/Projects/test/KEYMAP.md.

local map = vim.keymap.set
local keys = require 'pc.keys'
local function tb(picker, opts)
  return function()
    require('telescope.builtin')[picker](opts)
  end
end

-- Switcher (Ctrl+Tab / Ctrl+Shift+Tab): recent files and tool windows (pc.switcher); keep pressing
-- Ctrl+Tab to move down
map('n', keys.CTRL_TAB, function()
  require('pc.switcher').open()
end, { desc = 'Switcher' })
map('n', keys.CTRL_SHIFT_TAB, function()
  require('pc.switcher').open()
end, { desc = 'Switcher' })

-- Find (Cmd+F), Find Next / Previous (F3 / Shift+F3), Find Word at Caret (Cmd+F3)
map('n', '<M-f>', '/', { desc = 'Find' })
map('n', '<F3>', 'n', { desc = 'Find Next' })
keys.map('n', 'S-F3', 'N', { desc = 'Find Previous' })
keys.map('n', 'M-F3', '*', { desc = 'Find word at caret' })

-- Select All (Cmd+A); in one-line inputs (pickers, dialog fields) see lua/pc/single_line.lua
map('n', '<M-a>', 'ggVG', { desc = 'Select All' })

-- Find in Path (Ctrl+Shift+F)
map('n', keys.CTRL_SHIFT_F, function()
  require('pc.find_in_path').open()
end, { desc = 'Find in Path' })
map('x', keys.CTRL_SHIFT_F, function()
  require('pc.find_in_path').open_selection()
end, { desc = 'Find in Path: the selected text' })

-- Replace in Path (Ctrl+Shift+R): matches go to the Find window, then confirm to replace all
local function replace_in_path()
  vim.ui.input({ prompt = 'Replace in Path', default = vim.fn.expand '<cword>' }, function(search)
    if not search or search == '' then
      return
    end
    vim.ui.input({ prompt = 'Replace "' .. search .. '" with', history = 'Replace with' }, function(replacement)
      if not replacement then
        return
      end
      local out = vim.system({ 'rg', '--vimgrep', '--fixed-strings', '--', search }, { text = true, cwd = vim.fn.getcwd() }):wait()
      local lines = vim.split(out.stdout or '', '\n', { trimempty = true })
      if #lines == 0 then
        return vim.notify('No occurrences of ' .. search)
      end
      vim.fn.setqflist({}, ' ', { title = ('Replace %s → %s'):format(search, replacement), lines = lines, efm = '%f:%l:%c:%m' })
      require('trouble').open 'quickfix'
      -- ask once the Find window has opened (it takes the focus asynchronously)
      vim.defer_fn(function()
        vim.ui.select({ ('Replace all %d occurrences'):format(#lines), 'Cancel' }, { prompt = 'Replace in Path' }, function(choice)
          if choice and choice:match '^Replace' then
            -- exactly what was found and listed: case-sensitive like rg (not 'ignorecase'), and
            -- gdefault is on, so no g flag: every match in a line is replaced. In an editor
            -- window: the Find window (focused now) cannot show other buffers ('winfixbuf')
            local cmd = ('silent cfdo %%s/\\V\\C%s/%s/e | update'):format(vim.fn.escape(search, '/\\'), vim.fn.escape(replacement, '/\\&~'))
            local editor = require('pc.wins').editor() or vim.api.nvim_get_current_win()
            vim.api.nvim_win_call(editor, function()
              vim.cmd(cmd)
            end)
            local files = {}
            for _, line in ipairs(lines) do
              files[line:match '^[^:]+'] = true
            end
            vim.notify(('Replaced %d occurrences in %d files'):format(#lines, vim.tbl_count(files)))
          end
        end)
      end, 200)
    end)
  end)
end
map('n', keys.CTRL_SHIFT_R, replace_in_path, { desc = 'Replace in Path' })
map('n', '<leader>sR', replace_in_path, { desc = 'Replace in Path' })

-- Go to Type Declaration (Ctrl+Shift+B)
map('n', keys.CTRL_SHIFT_B, tb 'lsp_type_definitions', { desc = 'Go to Type Declaration' })

-- Generate (Ctrl+Enter); in the project tree it is New… (see neo-tree.lua)
map({ 'n', 'x' }, keys.CTRL_ENTER, function()
  require('pc.code_actions').show()
end, { desc = 'Generate' })

-- Jump to Source (F4) / Jump to Last Window (F12) / Restore Default Layout (Shift+F12)
map('n', '<F4>', function()
  -- in a diff: the file being read, in the editor (pc.diff_ui)
  local diff = require 'pc.diff_ui'
  if diff.active() then
    return diff.jump_to_source()
  end
  require('telescope.builtin').lsp_definitions()
end, { desc = 'Jump to Source' })
map({ 'n', 't' }, '<F12>', '<cmd>wincmd p<CR>', { desc = 'Jump to last window' })
local function restore_layout()
  require('pc.hide_windows').reset()
  vim.cmd 'wincmd ='
end
keys.map('n', 'S-F12', restore_layout, { desc = 'Restore default layout' })

-- Next project window (Cmd+`), Git Branches (Cmd+Shift+`)
map('n', '<M-`>', function()
  if vim.env.TMUX then
    vim.system { 'tmux', 'switch-client', '-n' }
  end
end, { desc = 'Next project window' })
map('n', '<M-~>', function()
  -- the <leader>d Git branches popup (a lazy-loaded key, so it is typed rather than called)
  vim.api.nvim_feedkeys(vim.keycode '<leader>d', 'm', false)
end, { desc = 'Git Branches' })

-- Jump to Last Change (Cmd+Shift+Backspace)
map('n', '<M-BS>', 'g;', { desc = 'Jump to last change' })

-- Collapse / Expand (Cmd+- / Cmd+=): treesitter folds, all open by default
map('n', '<M-->', 'zc', { desc = 'Collapse' })
map('n', '<M-=>', 'zo', { desc = 'Expand' })
map('x', '<M-.>', 'zf', { desc = 'Collapse selection' })

-- IDE shortcuts work in the terminal too, as in IDEA's Terminal tool window: the key leaves
-- the terminal for the last editor window and runs there (a picked file opens in the editor,
-- not over the terminal). Shell word keys (Alt+B/F/D/.) stay with the shell.
local last_editor_window = require('pc.wins').last_editor
local IDE_KEYS = keys.flat {
  '<A-1>',
  '<M-2>',
  '<M-3>',
  '<M-4>',
  '<M-5>',
  '<M-6>',
  '<M-7>',
  '<M-8>',
  '<M-9>',
  '<M-0>',
  '<M-n>',
  '<M-N>',
  '<M-e>',
  '<M-E>',
  'M-F12',
  'M-F2',
  keys.CTRL_TAB,
  keys.CTRL_SHIFT_F,
  keys.CTRL_SHIFT_R,
}
for _, lhs in ipairs(IDE_KEYS) do
  map('t', lhs, function()
    vim.cmd 'stopinsert'
    vim.schedule(function()
      local win = last_editor_window()
      if win then
        vim.api.nvim_set_current_win(win)
      end
      vim.api.nvim_feedkeys(vim.keycode(lhs), 'm', false)
    end)
  end, { desc = 'IDE shortcut from the terminal' })
end
-- While typing in the editor they work too (IDEA's do): without this Alt+1 was Esc + 1 and
-- Alt+T Esc + t, waiting for a character
for _, lhs in ipairs(vim.list_extend({ '<M-t>', '<F12>' }, IDE_KEYS)) do
  map('i', lhs, function()
    vim.cmd 'stopinsert'
    vim.schedule(function()
      vim.api.nvim_feedkeys(vim.keycode(lhs), 'm', false)
    end)
  end, { desc = 'IDE shortcut while typing' })
  -- and with a selection (the selection ends, as when IDEA's focus moves)
  if vim.fn.maparg(lhs, 'x') == '' then
    map('x', lhs, '<Esc>' .. lhs, { remap = true, desc = 'IDE shortcut with a selection' })
  end
end

-- Cmd+Option shortcuts (macOS Alacritty sends them as Ctrl+Alt+F1…F7; on Linux Ctrl+Alt
-- belongs to the window manager). Each runs the existing <leader> mapping.
local cmd_option = {
  { '<C-M-F1>', '<leader>ev', 'Introduce Variable (Cmd+Option+V)', { 'n', 'x' } },
  { '<C-M-F2>', '<leader>ec', 'Introduce Constant (Cmd+Option+C)', { 'n', 'x' } },
  { '<C-M-F3>', '<leader>vr', 'Rollback (Cmd+Option+Z)', { 'n', 'x' } },
  { '<C-M-F4>', '<leader>vC', 'Commit and Push (Cmd+Option+K)' },
  { '<C-M-F5>', '<leader>i', 'Auto-Indent Lines (Cmd+Option+I)', { 'n', 'x' } },
  { '<C-M-F7>', '<leader>yr', 'Copy Reference (Cmd+Option+Shift+C)' },
}
for _, k in ipairs(cmd_option) do
  map(k[4] or 'n', k[1], k[2], { remap = true, desc = k[3] })
end

-- Every F-key works while typing too (stops typing, then runs as in Normal mode): Shift+F11 in
-- Insert mode typed "<F23>" into the code (the log: clicked from in.txt into a file, still typing,
-- Shift+F11, then u to remove it). Looked up when pressed, so the F-keys a language server adds to
-- its buffers (Shift+F6 Rename, Alt+F7 Find Usages) count; one without a meaning types nothing.
-- F13…F63 are the modified F-keys as tmux delivers them (see pc.keys); this loop is
-- deliberately numeric, it covers every F-key. Insert mode's own F-keys stay.
local function f_key_while_typing(lhs)
  if vim.fn.maparg(lhs, 'i') ~= '' then
    return
  end
  map('i', lhs, function()
    if vim.fn.maparg(lhs, 'n') == '' then
      return
    end
    vim.cmd 'stopinsert'
    vim.schedule(function()
      vim.api.nvim_feedkeys(vim.keycode(lhs), 'm', false)
    end)
  end, { desc = 'F-key shortcut while typing' })
end
for n = 2, 63 do -- F1 stays Help
  f_key_while_typing('<F' .. n .. '>')
end
for _, mods in ipairs { 'S', 'C', 'M', 'C-S', 'M-S', 'C-M' } do
  for n = 1, 12 do
    f_key_while_typing('<' .. mods .. '-F' .. n .. '>')
  end
end

-- Every other Alt shortcut of Normal mode works while typing too.
vim.api.nvim_create_autocmd('VimEnter', {
  group = vim.api.nvim_create_augroup('pc-ide-keys-typing', { clear = true }),
  once = true,
  callback = function()
    vim.schedule(function()
      for _, m in ipairs(vim.api.nvim_get_keymap 'n') do
        local lhs = vim.fn.keytrans(vim.keycode(m.lhs))
        local ide = lhs:match '^<[MA]%-.>$'
        if ide and vim.fn.maparg(lhs, 'i') == '' then
          map('i', lhs, function()
            vim.cmd 'stopinsert'
            vim.schedule(function()
              vim.api.nvim_feedkeys(vim.keycode(lhs), 'm', false)
            end)
          end, { desc = (m.desc or 'IDE shortcut') .. ' (while typing)' })
        end
      end
    end)
  end,
})

-- Tab after an auto-inserted closing bracket / quote jumps over it (BraceOrQuoteOut);
-- completion and snippets come first (autocomplete.lua)

return {
  brace_out = function()
    local col = vim.fn.col '.'
    local next_char = vim.api.nvim_get_current_line():sub(col, col)
    if next_char:match '[%)%]%}"\'`>]' then
      vim.api.nvim_win_set_cursor(0, { vim.fn.line '.', col })
      return true
    end
    return false
  end,
}
