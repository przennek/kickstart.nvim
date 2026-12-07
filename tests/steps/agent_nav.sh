# Ctrl+H / Ctrl+L out of the agent terminal to the tmux panes beside Neovim, and back (the user,
# 2026-12-07: "nie da się skoczyć z splita tmuxowego z otwartego panelu z agentem na lewo prawo"):
# with an agent running in it the keys went to the agent (Ctrl+H = Backspace there), and from the
# popup Neovim moved "left" into the editor window under it, so tmux never got the move.
# tmux panes: shell | nvim | shell. Coming back the agent is shown again, typing.
# Other programs (less, a TUI, a build) keep Ctrl+H / Ctrl+L; Ctrl+J / Ctrl+K stay the agent's.
NV=$(t display -p -t $SES '#{pane_id}')
t split-window -hb -t $NV "zsh -f"; LEFT=$(t display -p '#{pane_id}')
t split-window -h -t $NV "zsh -f"; RIGHT=$(t display -p '#{pane_id}')
t select-pane -t $NV
mkdir -p $WORK/bin && cp "$(command -v sleep)" $WORK/bin/claude   # an agent: comm = claude
active() { t display -p -t $SES '#{pane_id}'; }
where() { ql '(vim.api.nvim_win_get_config(0).relative ~= "" and "popup" or "editor") .. " " .. vim.fn.mode()'; }
# a key typed in a pane, as tmux + vim-tmux-navigator deliver it: to nvim's pane it is nvim's;
# from a shell pane the navigator's binding moves (send-keys skips bindings: done here)
nvk() { t send-keys -t $NV "$@"; sleep 0.8; }
focus_nvim() { t select-pane -t $NV; t send-keys -t $NV -H 1b 5b 49; sleep 1.2; }   # + focus-in
agent() { ql "(function() vim.g.pc_agent_cmd = '$1 #' end)()" >/dev/null; nvk M-i; sleep 2; }

# (1) the agent: left and right out of it, and back into it, a few times
agent "$WORK/bin/claude 999"
expect "1: agent popup open" "$(where)" "popup t"
for i in 1 2 3; do
  nvk C-h
  expect "1.$i: Ctrl+H -> left pane" "$(active)" "$LEFT"
  focus_nvim
  expect "1.$i: back: agent shown, typing" "$(where)" "popup t"
  nvk C-l
  expect "1.$i: Ctrl+L -> right pane" "$(active)" "$RIGHT"
  focus_nvim
  expect "1.$i: back again: agent" "$(where)" "popup t"
done
# Ctrl+J is the agent's (a new line in its prompt): no move, still typing in it
nvk C-j
expect "1: Ctrl+J stays in the agent" "$(active):$(where)" "$NV:popup t"
t send-keys -t $NV -l 'typed'; sleep 0.5
expect "1: typing reaches the agent" "$(screen | grep -c typed)" 1
check 1-agent

# (2) coming back to nvim by other means (Alt+I hid it): the editor, no surprise popup
nvk M-i
expect "2: Alt+I hides the agent" "$(where)" "editor n"
focus_nvim
expect "2: focus back: editor stays" "$(where)" "editor n"

# (3) a split in nvim: from the popup Ctrl+L goes to the split right of the window under it
ex 'vsplit'; ex 'wincmd h'
nvk M-i
expect "3: agent over the split" "$(where)" "popup t"
nvk C-l
expect "3: Ctrl+L -> the right split" "$(active):$(where):$(q 'winnr()')" "$NV:editor n:2"
ex 'only'

# (4) another program in the popup (not an agent) keeps Ctrl+H / Ctrl+L
ql 'require("pc.fullscreen_terminal").toggle("Other", "sleep 999")' >/dev/null; sleep 2
ql '(function() vim.cmd "startinsert" end)()' >/dev/null; sleep 0.5
nvk C-h
expect "4: Ctrl+H stays in the program" "$(active):$(where)" "$NV:popup t"
nvk C-l
expect "4: Ctrl+L stays in the program" "$(active):$(where)" "$NV:popup t"
check 4-program
