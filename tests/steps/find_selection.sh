# The log (2026-11-24 11:21): a selection copied with y, then Space sg and the text typed again
# by hand (Find in Path had no Visual mapping; Space s g on a selection was "substitute" + g and
# would have deleted it). Like IDEA, Find in Path on a selection searches the selected text; the
# file is left as it was.
R=$(q 'getcwd()'); printf 'alpha needle_word beta\nneedle_word again\n' > $R/n.txt
git -C $R add -A; git -C $R -c user.name=t -c user.email=t@t commit -qm n
ex 'e n.txt'; sleep 0.5
q "execute('call cursor(1,7)')" >/dev/null
lit 'viw'; sleep 0.3; k ' sg'; sleep 1.5
expect "Space sg on a selection: picker open" "$(q '&filetype')" TelescopePrompt
expect "the selected text is the query" "$(ql 'require("telescope.actions.state").get_current_line()')" "needle_word"
sleep 1
expect "both lines found" "$(ql 'require("telescope.actions.state").get_current_picker(vim.api.nvim_get_current_buf()).manager:num_results()')" 2
k Escape; k Escape; sleep 0.5
expect "file unchanged" "$(cat $R/n.txt | head -1)" "alpha needle_word beta"
expect "buffer unchanged" "$(q 'getline(1)')" "alpha needle_word beta"
check find-selection-space
# Ctrl+Shift+F (Alacritty: Ctrl+Shift+F3 = F39) on a selection of part of a line
q "execute('call cursor(2,1)')" >/dev/null
lit 'v'; lit 'e'; sleep 0.3; esc '\e[1;6R'; sleep 1.5
expect "Ctrl+Shift+F on a selection: the text" "$(ql 'require("telescope.actions.state").get_current_line()')" "needle_word"
k Escape; k Escape; sleep 0.3
# without a selection it opens empty as before
k ' sg'; sleep 1.2
expect "Space sg without a selection: empty" "$(ql 'require("telescope.actions.state").get_current_line()')" ""
k Escape; k Escape
check find-selection
