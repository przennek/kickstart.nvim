# Branch pickers for a diff start on the main branch (the log, 2026-11-25: Alt+Shift+A "Compare…",
# then Up ×6 in the branch list to reach master: it lists the newest branches first). Typing
# still filters as before; on master itself it picks origin/master.
R=$(q 'getcwd()')
G() { git -C $R -c user.name=t -c user.email=t@t "$@"; }
G branch -M master
seq 1 50 > $R/b.txt; G add -A; G commit -qm base
for n in 1 2 3 4 5 6 7; do G checkout -q -b feat$n master; echo $n >> $R/b.txt; G commit -qam f$n; sleep 1; done
G checkout -q feat7
ex 'e! b.txt'
sel() { ql 'require("telescope.actions.state").get_selected_entry().value'; }
for key in ' d' ' vW' ' vw'; do
  k "$key"; sleep 2
  expect "'$key': starts on master" "$(sel)" "master"
  k Escape; k Escape; sleep 0.5
done
# typing: the match, not master
k ' d'; sleep 2; lit 'feat3'; sleep 1.5
expect "typing feat3: feat3" "$(sel)" "feat3"
k Escape; k Escape; sleep 0.5
# Enter right away: the diff with master
k ' d'; sleep 2; k Enter; sleep 2
expect "Enter: split diff with master" "$(ql 'require("pc.split_diff").current() and require("pc.split_diff").current().branch or "none"')" "master"
k Escape; sleep 0.5
# on master: origin/master (what you have not pulled / pushed), not master itself
G checkout -q master 2>/dev/null; ex 'e! b.txt'
G update-ref refs/remotes/origin/master master
k ' d'; sleep 2
expect "on master: origin/master" "$(sel)" "origin/master"
k Escape; k Escape
check branch-pick
