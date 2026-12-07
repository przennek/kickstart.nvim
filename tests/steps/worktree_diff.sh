# Projects and diffs across tmux sessions and git worktrees (the user, 2026-12-07: "czasem jak
# przeskakiwałem z jednego projektu w drugi na tmuxie to diff mi robił się chyba w ogóle z innym
# projektem"):
#  - two projects with the same directory name were one tmux session: Alt+F2 to the second one
#    went to the first one's Neovim (its diffs were of the other project), and the list showed it once;
#  - a diff in a git worktree: its left side (diffview://<repo>/.git/worktrees/<wt>/<rev>/<path>)
#    was read as a file of the main checkout: F4, Alt+D and the agent's file reference went wrong.
R=$(q 'getcwd()')
G() { git -C $R -c user.name=t -c user.email=t@t "$@"; }
G branch -M master
seq 1 100 | sed 's/^/b /' > $R/b.txt; G add -A; G commit -qm base
G worktree add -q $WORK/wt -b feature
sed -i 's/^b 30$/b 30 WT/' $WORK/wt/b.txt; git -C $WORK/wt -c user.name=t -c user.email=t@t commit -qam wt
sed -i 's/^b 70$/b 70 MAIN/' $R/b.txt

# (1) the worktree's Neovim: Compare with master, the left side of the diff
ex "cd $WORK/wt"; ex "e! $WORK/wt/b.txt"
k ' vW'; sleep 1.5; lit master; sleep 1.2; k Enter; sleep 3
expect "1: diff of the worktree" "$(ql 'require("diffview.lib").get_current_view().adapter.ctx.toplevel')" "$WORK/wt"
ql 'vim.api.nvim_set_current_win(require("diffview.lib").get_current_view().cur_layout.a.id)' >/dev/null; sleep 0.3
expect "1: left side is the worktree's file" "$(ql 'require("pc.git_bufname").parse(vim.api.nvim_buf_get_name(0)).file')" "$WORK/wt/b.txt"
k F4; sleep 1.5
expect "1: F4 from the left side: the worktree's file" "$(q 'expand("%:p")')" "$WORK/wt/b.txt"
check 1-worktree
ex 'DiffviewClose'; sleep 1; ex 'tabonly'
# (2) Alt+D on the left side of a worktree Diffview: the worktree's file against HEAD
ex "e! $WORK/wt/b.txt"
k ' vW'; sleep 1.5; lit master; sleep 1.2; k Enter; sleep 3
ql 'vim.api.nvim_set_current_win(require("diffview.lib").get_current_view().cur_layout.a.id)' >/dev/null; sleep 0.3
ql 'require("pc.split_diff").toggle_file_diff()' >/dev/null; sleep 2
expect "2: Alt+D: split diff in the worktree" "$(ql 'require("pc.split_diff").current() and require("pc.split_diff").current().root or "none"')" "$WORK/wt"
expect "2: of its b.txt" "$(q 'expand("%:p")')" "$WORK/wt/b.txt"
k Escape; sleep 1
# fugitive's side in a worktree
expect "2: fugitive name in a worktree" "$(ql "require([[pc.git_bufname]]).parse([[fugitive://$R/.git/worktrees/wt//0123abcd/src/X.java]]).file")" "$WORK/wt/src/X.java"
expect "2: checkout names unchanged" "$(ql "require([[pc.git_bufname]]).parse([[diffview://$R/.git/:0:/b.txt]]).file"):$(ql "require([[pc.git_bufname]]).parse([[fugitive://$R/.git//0123ab/b.txt]]).file")" "$R/b.txt:$R/b.txt"
check 2-altd

# (3) two projects named alike: each its own session; the open one is found by its directory
mkdir -p $WORK/x/proj $WORK/y/proj
t new-session -d -s proj -c $WORK/x/proj
P() { ql "(function() local n, e = require([[pc.projects]])._session_for([[$1]]) return n .. [[:]] .. tostring(e) end)()"; }
expect "3: x/proj is the open session" "$(P $WORK/x/proj)" "proj:true"
expect "3: y/proj gets its own" "$(P $WORK/y/proj)" "y_proj:false"
# Alt+F2 lists both, and picking y/proj makes its session there
ql "(function() require([[pc.projects]]).ROOTS = { [[$WORK/x]], [[$WORK/y]] } end)()" >/dev/null
items=$(ql "(function() local got; local sel = vim.ui.select; vim.ui.select = function(items, _, cb) got = items; vim.ui.select = sel end; require([[pc.projects]]).pick(); return #vim.tbl_filter(function(i) return i.dir:match([[/proj\$]]) end, got) end)()")
expect "3: both proj in the list" "$items" 2
ql "(function() local sel = vim.ui.select; vim.ui.select = function(items, _, cb) vim.ui.select = sel; for _, i in ipairs(items) do if i.dir == [[$WORK/y/proj]] then return cb(i) end end end; require([[pc.projects]]).pick() end)()" >/dev/null; sleep 1
expect "3: y_proj session in y/proj" "$(t display -p -t '=y_proj:' '#{session_path}')" "$WORK/y/proj"
expect "3: proj still in x/proj" "$(t display -p -t '=proj:' '#{session_path}')" "$WORK/x/proj"
check 3-sessions
git -C $R worktree remove --force $WORK/wt
