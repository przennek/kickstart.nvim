# The log (2026-12-03): in a .yml under src/main/resources, Ctrl+F11, Down ×15, Ctrl+F11,
# Shift+F11 → the list was closed at once with Esc; in another .yml Ctrl+F11 ×6; later
# Ctrl+F11, j ×15, Ctrl+F11 again. Ctrl+F11 must toggle a bookmark (sign shown), Shift+F11 lists it.
R=$(q 'getcwd()'); mkdir -p $R/src/main/resources/cfg
for f in a b; do seq -f 'key%g: v' 40 > $R/src/main/resources/cfg/$f.yml; done
CF11='\e[23;5~'; SF11='\e[23;2~'
ex 'e src/main/resources/cfg/a.yml'; sleep 0.8
ex 'call cursor(3,1)'; esc "$CF11"; sleep 0.5
ex 'call cursor(18,1)'; esc "$CF11"; sleep 0.5
count() { ql "#vim.tbl_keys(require(\"bookmarks.config\").config.cache.data[vim.fn.fnamemodify(\"$1\", \":p\")] or {})"; }
signs() { ql "#vim.api.nvim_buf_get_extmarks(vim.fn.bufnr(\"$1\"), -1, 0, -1, {type=\"sign\", details=true})"; }
expect "two bookmarks in a.yml" "$(count src/main/resources/cfg/a.yml)" "2"
expect "two signs in a.yml" "$(signs src/main/resources/cfg/a.yml)" "2"
check yaml-toggle
esc "$SF11"; sleep 1.5
expect "list open" "$(q '&filetype')" "TelescopePrompt"
screen > $WORK/list.txt
expect "list shows a.yml" "$(grep -c 'a.yml' $WORK/list.txt | awk '{print ($1>=1)}')" "1"
k Escape; k Escape; sleep 0.5
ex 'e src/main/resources/cfg/b.yml'; sleep 0.8
ex 'call cursor(5,1)'; esc "$CF11"; sleep 0.5
expect "one bookmark in b.yml" "$(count src/main/resources/cfg/b.yml)" "1"
expect "one sign in b.yml" "$(signs src/main/resources/cfg/b.yml)" "1"
esc "$CF11"; sleep 0.5
expect "toggled off" "$(count src/main/resources/cfg/b.yml)" "0"
check yaml-toggle-off
