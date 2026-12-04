# The log (2026-11-26): "E19: Mark has invalid line number" on Back (Alt+H) — a place in a file
# that was rewritten shorter on disk and reloaded. Back gets to that file without an error, the
# next Back goes on to the place before it.
R=$(q 'getcwd()'); seq 1 100 > $R/j.txt; seq 1 10 > $R/k.txt
ex 'e j.txt'; ex 'normal! 10G'; ex 'e k.txt'; ex 'normal! 5G'
ex 'e j.txt'; ex 'normal! 80G'; ex 'normal! 90G'; ex 'e k.txt'; ex 'normal! 3G'
seq 1 5 > $R/j.txt; ql 'vim.cmd("checktime")' >/dev/null; sleep 1
k M-h; sleep 0.3; k M-h; sleep 0.5
expect "Back: in the shortened file" "$(q 'expand("%:t")')" "j.txt"
check back-no-e19
k M-h; sleep 0.5
expect "Back again: on to k.txt" "$(q 'expand("%:t")')" "k.txt"
check back-past-stale
k M-l; sleep 0.5
check forward
