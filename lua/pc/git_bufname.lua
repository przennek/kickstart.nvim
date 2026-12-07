-- What a Git view buffer (a side of a diff) shows, from its name:
--   diffview://<repo>/.git/<rev>/<path>                    Diffview, a checkout
--   diffview://<repo>/.git/worktrees/<name>/<rev>/<path>   Diffview in a git worktree
--   fugitive://<repo>/.git//<rev>/<path>                   fugitive (Gvdiffsplit)
--   fugitive://<repo>/.git/worktrees/<name>//<rev>/<path>  fugitive in a worktree
-- In a worktree the file is the worktree's, not the main checkout's: read as a checkout the name
-- gave "<main repo>/<name>/<rev>/<path>" (F4 went nowhere, the agent got a file that is not there)

local M = {}

-- the directory of the worktree whose git dir is `gitdir` (its `gitdir` file names <wt>/.git)
local function worktree_root(gitdir)
  local ok, lines = pcall(vim.fn.readfile, gitdir .. '/gitdir', '', 1)
  if ok and lines[1] and lines[1] ~= '' then
    return vim.fs.dirname(vim.trim(lines[1]))
  end
end

---@return { root: string, rev: string, path: string, file: string }?
function M.parse(name)
  local repo, wt, rev, path = name:match '^diffview://(.+)/%.git/worktrees/([^/]+)/([^/]+)/(.+)$'
  if not repo then
    repo, wt, rev, path = name:match '^fugitive://(.+)/%.git/worktrees/([^/]+)//(%x+)/(.+)$'
  end
  local root
  if repo then
    root = worktree_root(repo .. '/.git/worktrees/' .. wt)
  else
    root, rev, path = name:match '^diffview://(.-)/%.git/([^/]+)/(.+)$'
    if not root then
      root, rev, path = name:match '^fugitive://(.-)/%.git//(%x+)/(.+)$'
    end
  end
  if not root then
    return nil
  end
  return { root = root, rev = rev, path = path, file = root .. '/' .. path }
end

return M
