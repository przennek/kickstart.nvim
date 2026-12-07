# Reviewing a branch against master (the user, 2026-12-07: "diffview potrzebuje opcji globalnego
# switcha gdzie mogę mieć uncollapsed te diffy … z cmd shift a"; "UX przeglądania diff branch vs
# master pozostawia wiele do życzenia"):
#  - Collapse Unchanged Fragments off (from Alt+Shift+A) stays off in every diff: Diffview folded
#    everything again on each file F7 went into;
#  - master moved on since the branch left it: its newer commits are not in the review (they were
#    listed as changes, reversed); master moving while the diff is open does not bring them in;
#  - only master moved (the branch has no commits of its own): the plain diff, its changes shown.
R=$(q 'getcwd()')
G() { git -C $R -c user.name=t -c user.email=t@t "$@"; }
G branch -M master
for n in b c d; do seq 1 150 | sed "s/^/$n /" > $R/$n.txt; done
G add -A; G commit -qm base
G checkout -qb feature
for n in b c d; do sed -i 's/^\(. 30\)$/\1 changed/;s/^\(. 120\)$/\1 changed/' $R/$n.txt; done
G commit -qam feat
G checkout -q master; seq 1 5 > $R/onmaster.txt; G add -A; G commit -qm m; G checkout -q feature
ex 'e! b.txt'
folds() { ql 'vim.iter(vim.api.nvim_tabpage_list_wins(0)):filter(function(w) return vim.wo[w].diff end):map(function(w) return tostring(vim.wo[w].foldenable) end):join(",")'; }
dvfiles() { ql '(function() local t = {} for _, f in ipairs(require("diffview.lib").get_current_view().files.working) do t[#t+1] = f.path end return table.concat(t, " ") end)()'; }
dvfile() { ql 'require("diffview.lib").get_current_view().cur_entry.path'; }
action() { k M-A; sleep 1; lit "$1"; sleep 1; k Enter; sleep 1; }
branch() { lit "$1"; sleep 1.2; k Enter; sleep 3; }

# (1) Compare project with branch (Space vW) master: the branch's changes only
k ' vW'; sleep 1.5; branch master
expect "1: diffview: the branch's files" "$(dvfiles)" "b.txt c.txt d.txt"
expect "1: folded by default" "$(folds)" "true,true"
# (2) Alt+Shift+A "unchanged": whole files, and they stay whole through F7 into the next files
action 'unchanged fragments'
expect "2: Find Action expands" "$(folds)" "false,false"
expect "2: setting saved off" "$(q 'string(g:pc_diff_collapse)')" "v:false"
for i in 1 2 3; do k F7; done; sleep 2
expect "2: F7 moved to another file" "$(dvfile)" "c.txt"
expect "2: still whole files there" "$(folds)" "false,false"
for i in 1 2 3; do k F7; done; sleep 2
expect "2: third file whole too" "$(dvfile):$(folds)" "d.txt:false,false"
# back on: folded at once, and stays folded on the next file
action 'unchanged fragments'
expect "2: on again: folded" "$(folds)" "true,true"
check 2-diffview
ex 'DiffviewClose'; sleep 1
# (3) a new Diffview with the switch off opens whole
action 'unchanged fragments'
k ' vW'; sleep 1.5; branch master
expect "3: new diffview whole" "$(folds)" "false,false"
ex 'DiffviewClose'; sleep 1
# (4) the diff in the split (Space d, Enter): same files, the switch holds
ex 'e! b.txt'
k ' d'; sleep 1.5; branch master
expect "4: split diff: branch's files" "$(ql 'table.concat(require("pc.split_diff").current().files, " ")')" "b.txt c.txt d.txt"
expect "4: split diff whole" "$(folds)" "false,false"
expect "4: list says what it is" "$(ql 'vim.wo[require("pc.split_diff").current().listwin].winbar')" "%#Title# 3 files%* vs master (since the branch left it; 1 newer on master not shown)"
# master moves on while the diff is open (a pull in the terminal): still the branch's changes
git -C $R worktree add -q $WORK/wt master
seq 1 3 > $WORK/wt/onmaster2.txt; git -C $WORK/wt add -A; git -C $WORK/wt -c user.name=t -c user.email=t@t commit -qm m2
ql 'require("pc.split_diff").refresh()' >/dev/null; sleep 1.5
expect "4: master moved: still the branch's files" "$(ql 'table.concat(require("pc.split_diff").current().files, " ")')" "b.txt c.txt d.txt"
for i in 1 2 3; do k F7; done; sleep 1.5
expect "4: F7 to the next file, whole" "$(q 'expand("%:t")'):$(folds)" "c.txt:false,false"
check 4-split
k Escape; sleep 1
# (5) only master moved (this branch has nothing of its own): the plain diff, master's files shown
G checkout -q -b behind master~2 2>/dev/null
ex 'e! b.txt'
k ' d'; sleep 1.5; branch master
expect "5: behind master: its new files shown" "$(ql 'table.concat(require("pc.split_diff").current().files, " ")')" "onmaster.txt onmaster2.txt"
k Escape; sleep 1
action 'unchanged fragments'
expect "5: switch back on" "$(q 'string(g:pc_diff_collapse)')" "v:true"
check 5-behind
git -C $R worktree remove --force $WORK/wt
