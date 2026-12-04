-- Language servers stay out of Git views: Diffview's index buffer (diffview:///repo/.git/:0:/path)
-- is a normal buffer with a filetype, so terraformls attached to it and quit on the diffview://
-- workspace folder, and Java / sonarlint diagnostics landed on it before its lines were there
-- ("Index out of bounds" when Diffview or a file from the tree opened). jdt:// (decompiled
-- classes) still gets jdtls.
-- sonarlint finds its jdtls by the same project root only, but a Maven project in a subfolder of
-- the repo has the repo as sonarlint's root and the pom.xml folder as jdtls' root ("Cannot find
-- sonarlint client that matches to Java LSP client" on every Java file); either root inside the
-- other matches now, and a jdtls that attaches before sonarlint is up waits for it.

local M = {}

local SCHEMES = { diffview = true, fugitive = true, gitsigns = true }

function M.git_view(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return true
  end
  local scheme = vim.api.nvim_buf_get_name(bufnr):match '^(%a[%w+.-]*)://'
  return scheme ~= nil and SCHEMES[scheme] == true
end

local start = vim.lsp.start
vim.lsp.start = function(config, opts)
  local bufnr = opts and opts.bufnr or 0
  if M.git_view(bufnr == 0 and vim.api.nvim_get_current_buf() or bufnr) then
    return nil
  end
  return start(config, opts)
end

local attach = vim.lsp.buf_attach_client
vim.lsp.buf_attach_client = function(bufnr, client_id)
  if M.git_view(bufnr == 0 and vim.api.nvim_get_current_buf() or bufnr) then
    return false
  end
  return attach(bufnr, client_id)
end

local function inside(a, b)
  return a == b or vim.fs.relpath(a, b) ~= nil or vim.fs.relpath(b, a) ~= nil
end

-- A Java file jdtls does not have in its project (another project in a subfolder, a file
-- opened from outside): sonarlint asks jdtls whether it is a test and for its classpath, jdtls
-- answers "Given URI does not belong to an existing Java source file", and sonarlint.nvim turned
-- that into an error on screen (an assert, then "Error executing java.project.getClasspaths";
-- the log 2026-11-24). Such a file is analysed without a classpath, quietly.
local FOREIGN = 'does not belong to an existing Java source file'

local function foreign(err)
  if type(err) ~= 'table' then
    return false
  end
  local text = tostring(err.message or '') .. ' ' .. tostring(type(err.data) == 'table' and err.data.message or '')
  return text:find(FOREIGN, 1, true) ~= nil
end

-- jdtls has the file's folder only as a plain (non-Java) project: its import of that project
-- failed or is stale. sonarlint asked for the classpath on every change and showed "Error
-- executing java.project.getClasspaths: Launch configuration … references non-existing project"
-- 171 times in four days (the log 2026-11-26..30), while Go to Declaration did nothing there.
-- Now: analysed without a classpath, and one warning per project that says what fixes it.
local NO_PROJECT = 'references non-existing project'
local warned_no_project = {}

local function no_project(err)
  return type(err) == 'table' and tostring(err.message or ''):find(NO_PROJECT, 1, true) ~= nil
end

local function warn_no_project(cmd)
  local uri = type(cmd) == 'table' and type(cmd.arguments) == 'table' and cmd.arguments[1]
  local file = type(uri) == 'string' and uri:match '^file:' and vim.uri_to_fname(uri) or nil
  local root = file and vim.fs.root(file, { 'pom.xml', 'build.gradle', 'build.gradle.kts', '.git' }) or '?'
  if warned_no_project[root] then
    return
  end
  warned_no_project[root] = true
  vim.schedule(function()
    vim.notify(
      ('The Java server has no Java project for %s (its import failed or is stale): navigation and completion do not work there. :JdtWipeDataAndRestart imports it again; the reason is in :JdtShowLogs'):format(
        vim.fn.fnamemodify(root, ':~')
      ),
      vim.log.levels.WARN
    )
  end)
end
M._no_project = no_project

function M.sonarlint_foreign_files()
  local util = require 'sonarlint.jdtlsutil'
  if util.pc_foreign then
    return
  end
  util.pc_foreign = true
  local execute = util.execute_command
  util.execute_command = function(cmd, ...)
    local err, result = execute(cmd, ...)
    if no_project(err) then
      warn_no_project(cmd)
    end
    if foreign(err) or no_project(err) then
      if type(cmd) == 'table' and cmd.command == 'java.project.isTestFile' then
        return nil, false
      end
      return nil, nil
    end
    return err, result
  end
end

function M.sonarlint()
  local utils = require 'sonarlint.utils'
  local java = require 'sonarlint.java'

  local find_sonarlint = utils.get_sonarlint_client
  utils.get_sonarlint_client = function(jdtls_client)
    local found = find_sonarlint(jdtls_client)
    if found or not jdtls_client or not jdtls_client.config.root_dir then
      return found
    end
    for _, client in ipairs(utils.get_clients { name = 'sonarlint.nvim' }) do
      if client.config.root_dir and inside(client.config.root_dir, jdtls_client.config.root_dir) then
        return client
      end
    end
  end

  -- sonarlint starts after jdtls sometimes (both are JVMs); try again for half a minute, quietly
  local attached = java.jdtls_attached_callback
  java.jdtls_attached_callback = function(event, tries)
    local jdtls = vim.lsp.get_client_by_id(event.data.client_id)
    if not jdtls or jdtls.name ~= 'jdtls' then
      return
    end
    if utils.get_sonarlint_client(jdtls) then
      return attached(event)
    end
    if (tries or 0) < 30 then
      vim.defer_fn(function()
        java.jdtls_attached_callback(event, (tries or 0) + 1)
      end, 1000)
    end
  end
end

return M
