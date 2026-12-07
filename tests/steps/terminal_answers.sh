# Back to the start of an answer in the agent's terminal (log: the wheel ×100…727 there, 5000+
# steps a week, to find where an answer began): Alt+Up goes to where you last pressed Enter above,
# your prompt at the top of the window; again: the one before; Alt+Down: the next one, past the
# last: the end, typing. Works for whatever runs there (the agent, the shell).
ql 'vim.g.pc_agent_cmd = false' >/dev/null
k M-i; sleep 1.5
expect "agent terminal open" "$(q '&buftype'):$(q 'mode()')" "terminal:t"
ask() { lit "echo Q$1; seq -f 'A$1 %g' 1 $2"; k Enter; for _ in $(seq 1 20); do [ "$(ql "vim.fn.search([[^A$1 $2\$]], [[nw]])")" -gt 0 ] && break; sleep 0.3; done; sleep 0.5; }
ask 1 150; ask 2 120; ask 3 200
top() { q 'getline(line("w0"))'; q 'getline(line("w0") + 1)'; }   # scrolloff 1: one line above it
cur() { q 'getline(".")'; }
# (1) typing at the prompt: Alt+Up = the last answer's start
k M-Up; sleep 0.8
expect "1: Alt+Up from typing: last prompt" "$(cur | grep -o 'echo Q3')" "echo Q3"
expect "1: prompt at the top of the window" "$(top | grep -o 'echo Q3')" "echo Q3"
expect "1: Normal mode, reading" "$(q 'mode()')" n
k M-Up; sleep 0.5
expect "1: again: the one before" "$(cur | grep -o 'echo Q2')" "echo Q2"
k M-Up; sleep 0.5; k M-Up; sleep 0.5
expect "1: first prompt, no further" "$(cur | grep -o 'echo Q1')" "echo Q1"
k M-Down; sleep 0.5
expect "1: Alt+Down: the next one" "$(cur | grep -o 'echo Q2')" "echo Q2"
k M-Down; sleep 0.5; k M-Down; sleep 0.8
expect "1: past the last: typing at the end" "$(q 'mode()')" t
# (2) the wheel up somewhere in the middle, then Alt+Up: the answer you are in
for _ in $(seq 1 20); do ql 'vim.api.nvim_input("<ScrollWheelUp><5,5>")' >/dev/null; sleep 0.05; done; sleep 0.3
ln=$(q 'line(".")'); q2=$(ql 'vim.fn.search([[echo Q2]], [[nw]])'); q3=$(ql 'vim.fn.search([[echo Q3]], [[nw]])')
k M-Up; sleep 0.5
want=$([ "$ln" -gt "$q3" ] && echo Q3 || { [ "$ln" -gt "$q2" ] && echo Q2 || echo Q1; })
expect "2: from the middle: start of that answer" "$(cur | grep -o "echo $want")" "echo $want"
# (3) a new prompt after jumping: typed into the shell, marked too
k M-Down; k M-Down; k M-Down; k M-Down; k M-Down; sleep 0.5
expect "3: typing again" "$(q 'mode()')" t
ask 4 80
k M-Up; sleep 0.5
expect "3: the new prompt" "$(cur | grep -o 'echo Q4')" "echo Q4"
k M-Up; sleep 0.5
expect "3: then the one before" "$(cur | grep -o 'echo Q3')" "echo Q3"
check 3-new-prompt
# (4) Alt+I hides it and shows it again: the marks stay
k M-i; sleep 0.8; k M-i; sleep 1
k M-Up; sleep 0.5
expect "4: after hide/show: last prompt" "$(cur | grep -o 'echo Q4')" "echo Q4"
check 4-hide-show
