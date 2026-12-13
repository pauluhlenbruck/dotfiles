-- The dotfiles' Neovim help (NVIM-013, REPO-038): `:help dotfiles`.
local M = {}

-- `.config/dotfiles` of the checkout this config comes from, so `try nvim` in a worktree reads
-- that checkout's help.
M.dir = vim.fs.joinpath(vim.fs.dirname(vim.fn.stdpath("config")), "dotfiles")

local function mtime(path)
  local stat = vim.uv.fs_stat(path)
  return stat and stat.mtime or nil
end

local function newer(a, b)
  return a.sec > b.sec or (a.sec == b.sec and a.nsec > b.nsec)
end

local function help_files(doc)
  return vim.fn.glob(vim.fs.joinpath(doc, "*.txt"), true, true)
end

-- Regenerates doc/tags when it is missing or older than the doc folder or a help file in it.
-- Silent unless :helptags fails, so a headless start prints nothing (NVIM-007).
function M.build()
  local doc = vim.fs.joinpath(M.dir, "doc")
  local files = help_files(doc)
  if #files == 0 then
    return
  end
  local tags = mtime(vim.fs.joinpath(doc, "tags"))
  local stale = tags == nil or newer(mtime(doc), tags)
  for _, file in ipairs(files) do
    stale = stale or newer(mtime(file), tags)
  end
  if not stale then
    return
  end
  local ok, err = pcall(vim.cmd.helptags, vim.fn.fnameescape(doc))
  if not ok then
    vim.notify("dotfiles help: " .. err, vim.log.levels.WARN)
  end
end

function M.setup()
  vim.opt.runtimepath:append(M.dir)
  M.build()
end

-- Tag names from a tags file.
local function read_tags(file, into)
  for _, line in ipairs(vim.fn.readfile(file)) do
    local tag = line:match("^([^\t]+)\t")
    if tag and tag ~= "!_TAG_FILE_ENCODING" then
      into[tag] = true
    end
  end
end

-- Checks the help files in `doc` (REPO-038): the vimdoc parse has no error, :helptags finds
-- no duplicate tag, every link resolves, no line is wider than 78 columns, and `dotfiles` is a
-- tag. Prints one line per finding to stderr and quits Neovim, with exit code 1 on a finding.
function M.check(doc)
  local findings = {}
  local function fail(msg)
    table.insert(findings, msg)
  end

  local files = help_files(doc)
  if #files == 0 then
    io.stderr:write(doc, ": no help files\n")
    vim.cmd("cquit 1")
    return
  end

  -- :helptags on a copy, so the check writes nothing into the checkout.
  local tmp = vim.fn.tempname()
  vim.fn.mkdir(tmp, "p")
  for _, file in ipairs(files) do
    vim.fn.writefile(vim.fn.readfile(file, "b"), vim.fs.joinpath(tmp, vim.fs.basename(file)), "b")
  end
  local known = {}
  local ok, err = pcall(vim.cmd.helptags, vim.fn.fnameescape(tmp))
  if ok then
    read_tags(vim.fs.joinpath(tmp, "tags"), known)
  else
    fail("helptags: " .. err)
  end
  vim.fn.delete(tmp, "rf")
  if ok and not known.dotfiles then
    fail(doc .. ": no tag dotfiles")
  end
  -- Neovim's own help, without plugins (--clean).
  for _, file in ipairs(vim.api.nvim_get_runtime_file("doc/tags", true)) do
    read_tags(file, known)
  end

  local links =
    vim.treesitter.query.parse("vimdoc", "(taglink text: (_) @link) (optionlink text: (_) @option) (ERROR) @error")
  vim.o.tabstop = 8
  for _, file in ipairs(files) do
    local lines = vim.fn.readfile(file)
    local text = table.concat(lines, "\n") .. "\n"
    local root = vim.treesitter.get_string_parser(text, "vimdoc"):parse()[1]:root()
    for id, node in links:iter_captures(root, text) do
      local name = links.captures[id]
      local row = node:start() + 1
      local where = ("%s:%d: "):format(file, row)
      local tag = vim.treesitter.get_node_text(node, text)
      if name == "error" then
        fail(where .. "vimdoc syntax error")
      elseif name == "link" and not known[tag] then
        fail(where .. "broken link |" .. tag .. "|")
      elseif name == "option" and not known["'" .. tag .. "'"] then
        fail(where .. "broken option link '" .. tag .. "'")
      end
    end
    for row, line in ipairs(lines) do
      local width = vim.fn.strdisplaywidth(line)
      if width > 78 then
        fail(("%s:%d: %d columns, more than 78"):format(file, row, width))
      end
    end
  end

  for _, msg in ipairs(findings) do
    io.stderr:write(msg, "\n")
  end
  vim.cmd(#findings == 0 and "qall!" or "cquit 1")
end

return M
