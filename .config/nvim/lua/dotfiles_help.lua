-- The dotfiles' Neovim help (NVIM-013, NVIM-014, REPO-038): `:help dotfiles`, `:help REPO-036`.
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

local function spec_files(dir)
  return vim.fn.glob(vim.fs.joinpath(dir, "spec", "*.md"), true, true)
end

-- Tags for the spec rules and decisions (NVIM-014), as tags file lines keyed by tag. Paths are
-- relative to doc/; help searches with 'nomagic', so `*` needs no escape.
local function spec_tags(dir)
  local tags = {}
  for _, file in ipairs(spec_files(dir)) do
    local rel = "../spec/" .. vim.fs.basename(file)
    for _, line in ipairs(vim.fn.readfile(file)) do
      local id = line:match("^%- %*%*([A-Z]+%-%d+)%*%*")
      if id then
        tags[id] = ("%s\t%s\t/**%s**"):format(id, rel, id)
      end
    end
  end
  local decisions = vim.fs.joinpath(dir, "decisions.md")
  if vim.uv.fs_stat(decisions) then
    for _, line in ipairs(vim.fn.readfile(decisions)) do
      local id = line:match("^## (D%-%d+) ")
      if id then
        tags[id] = ("%s\t../decisions.md\t/^## %s "):format(id, id)
      end
    end
  end
  return tags
end

-- Appends the spec and decision tags to the tags file :helptags wrote, sorted by byte as
-- Neovim's binary tag search expects.
local function append_spec_tags(tags_file)
  local lines = vim.fn.readfile(tags_file)
  for _, line in pairs(spec_tags(M.dir)) do
    table.insert(lines, line)
  end
  table.sort(lines)
  vim.fn.writefile(lines, tags_file)
end

-- Regenerates doc/tags when it is missing or older than the doc folder, a help file in it, the
-- spec folder, a spec file or decisions.md (NVIM-013, NVIM-014). Silent unless that fails, so
-- a headless start prints nothing (NVIM-007).
function M.build()
  local doc = vim.fs.joinpath(M.dir, "doc")
  local files = help_files(doc)
  if #files == 0 then
    return
  end
  local tags = mtime(vim.fs.joinpath(doc, "tags"))
  local stale = tags == nil
  local sources =
    vim.list_extend({ doc, vim.fs.joinpath(M.dir, "spec"), vim.fs.joinpath(M.dir, "decisions.md") }, files)
  vim.list_extend(sources, spec_files(M.dir))
  for _, source in ipairs(sources) do
    local time = mtime(source)
    stale = stale or (time ~= nil and newer(time, tags))
  end
  if not stale then
    return
  end
  local ok, err = pcall(function()
    vim.cmd.helptags(vim.fn.fnameescape(doc))
    append_spec_tags(vim.fs.joinpath(doc, "tags"))
  end)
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
-- no duplicate tag, no help tag is a spec rule or decision ID, every link resolves (to a help
-- tag, a spec rule or decision, or Neovim's own help), no line is wider than 78 columns, and
-- `dotfiles` is a tag. Prints one line per finding to stderr and quits Neovim, with exit code 1 on a finding.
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
  for tag in pairs(spec_tags(vim.fs.dirname(doc))) do
    if known[tag] then
      fail(doc .. ": help tag " .. tag .. " is also a spec rule or decision")
    end
    known[tag] = true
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
