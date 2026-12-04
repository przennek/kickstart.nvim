# The log (2026-11-25, an agent's report): Java files deleted by the agent while a diff showed
# them came back as empty files (git: M instead of D). Diffview opened the deleted file again
# and nvim-jdtls' "implicit save" wrote the empty buffer before it attached. A deleted file stays
# deleted; a new Java file still gets jdtls once it is written.
R=$(q 'getcwd()')
for f in A B; do printf 'class %s {\n  int x;\n}\n' $f > $R/$f.java; done
(cd $R && git add -A && git -c user.name=t -c user.email=t@t commit -qm j)
printf 'class A {\n  int y;\n}\n' > $R/A.java; printf 'class B {\n  int y;\n}\n' > $R/B.java
ex 'e A.java'; sleep 2
ex 'DiffviewOpen'; sleep 3
(cd $R && git rm -q -f A.java B.java); sleep 4
ql 'vim.cmd("checktime")' >/dev/null; sleep 2
ex 'DiffviewClose'; sleep 2
expect "A.java stays deleted" "$([ -e $R/A.java ] && echo exists || echo gone)" "gone"
expect "B.java stays deleted" "$([ -e $R/B.java ] && echo exists || echo gone)" "gone"
expect "git: both deleted" "$(cd $R && git status --short -- A.java B.java | tr '\n' ' ')" "D  A.java D  B.java "
check deleted-stay-deleted
# opening a deleted tracked file by hand does not write it either
ex 'e A.java'; sleep 3
expect "re-opened deleted file not written" "$([ -e $R/A.java ] && echo exists || echo gone)" "gone"
# a new Java file: written by typing (autosave), then jdtls attaches
ex 'e N.java'; sleep 1; k i; lit 'class N {}'; k Escape; sleep 3
expect "new file written" "$(cat $R/N.java 2>/dev/null)" "class N {}"
sleep 2
expect "jdtls attached after the write" "$(ql '#vim.lsp.get_clients({bufnr=0, name="jdtls"})')" "1"
check new-java-file
