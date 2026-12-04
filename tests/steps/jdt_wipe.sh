# The log (2026-11-30): :JdtWipeDataAndRestart in the tree and in a Java file said "E492: Not an
# editor command"; nvim-jdtls' own one left .idea/nvim/eclipse (behind a link) and the stale
# project came back. It exists before any Java file is opened, wipes both, jdtls starts again.
R=$(q 'getcwd()')
expect "command exists without Java" "$(q 'exists(":JdtWipeDataAndRestart")')" "2"
mkdir -p $R/src/main/java/p; printf 'package p;\nclass A {}\n' > $R/src/main/java/p/A.java
ex 'e src/main/java/p/A.java'; sleep 8
expect "jdtls running" "$(ql '#vim.lsp.get_clients({name="jdtls"})')" "1"
expect "still ours after nvim-jdtls loaded" "$(ql 'vim.api.nvim_get_commands({})["JdtWipeDataAndRestart"].definition')" "Java server: wipe its data of this project and restart"
WS=$(ql 'vim.lsp.get_clients({name="jdtls"})[1].config.cmd[#vim.lsp.get_clients({name="jdtls"})[1].config.cmd]')
mkdir -p $R/.idea/nvim/eclipse/stale-marker
pid_before=$(ql 'vim.lsp.get_clients({name="jdtls"})[1].id')
ex 'JdtWipeDataAndRestart'; sleep 4
expect "eclipse project files wiped" "$([ -e $R/.idea/nvim/eclipse/stale-marker ] && echo kept || echo wiped)" "wiped"
sleep 6
expect "jdtls running again" "$(ql '#vim.lsp.get_clients({name="jdtls"})')" "1"
expect "a new jdtls" "$(ql 'vim.lsp.get_clients({name="jdtls"})[1].id ~= '$pid_before'')" "true"
expect "workspace link back" "$([ -L "$WS/.metadata/.plugins/org.eclipse.core.resources/.projects" ] && echo link || echo none)" "link"
check jdt-wipe
