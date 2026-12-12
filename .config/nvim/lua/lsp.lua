-- Project configs. Linters and formatters run only where the project configures them, never
-- with user-level or built-in defaults (there are no ~/.config fallbacks; dev-templates holds
-- the templates). Each finder returns the nearest directory holding that config, or nil.
local function exists(dir, names)
  for _, name in ipairs(names) do
    if vim.uv.fs_stat(dir .. "/" .. name) then
      return true
    end
  end
  return false
end

-- TOML file has a [tbl] or [tbl.*] table
local function has_table(file, tbl)
  local f = io.open(file)
  if not f then
    return false
  end
  local pattern = "^%[" .. vim.pesc(tbl) .. "[%].]"
  for line in f:lines() do
    if line:match(pattern) then
      f:close()
      return true
    end
  end
  f:close()
  return false
end

local function finder(pred)
  return function(path)
    if path == "" then
      return nil
    end
    for dir in vim.fs.parents(path) do
      if pred(dir) then
        return dir
      end
    end
  end
end

local configs = {
  ruff = {
    desc = "ruff ([tool.ruff] or ruff.toml)",
    find = finder(function(dir)
      return exists(dir, { "ruff.toml", ".ruff.toml" }) or has_table(dir .. "/pyproject.toml", "tool.ruff")
    end),
  },
  ty = {
    desc = "ty ([tool.ty] or ty.toml)",
    find = finder(function(dir)
      return exists(dir, { "ty.toml" }) or has_table(dir .. "/pyproject.toml", "tool.ty")
    end),
  },
  -- rust-analyzer runs both rustfmt and clippy, so it needs all three in the workspace root
  rust = {
    desc = "rustfmt.toml, clippy.toml and [lints] in Cargo.toml",
    find = finder(function(dir)
      local cargo = dir .. "/Cargo.toml"
      return exists(dir, { "rustfmt.toml", ".rustfmt.toml" })
        and exists(dir, { "clippy.toml", ".clippy.toml" })
        and (has_table(cargo, "lints") or has_table(cargo, "workspace.lints"))
    end),
  },
  tsc = {
    desc = "tsconfig.json",
    find = finder(function(dir)
      return exists(dir, { "tsconfig.json" })
    end),
  },
  oxlint = {
    desc = ".oxlintrc.json",
    find = finder(function(dir)
      return exists(dir, { ".oxlintrc.json" })
    end),
  },
  oxfmt = {
    desc = ".oxfmtrc.json",
    find = finder(function(dir)
      return exists(dir, { ".oxfmtrc.json", ".oxfmtrc.jsonc" }) or vim.fn.glob(dir .. "/oxfmt.config.*") ~= ""
    end),
  },
  stylua = {
    desc = "stylua.toml",
    find = finder(function(dir)
      return exists(dir, { "stylua.toml", ".stylua.toml" })
    end),
  },
}

-- Nearest executable `rel` (e.g. "node_modules/.bin/tsc") at or above dir, or nil
local function project_bin(dir, rel)
  local found = vim.fs.find(rel, { upward = true, path = dir, type = "file" })[1]
  if found and vim.fn.executable(found) == 1 then
    return found
  end
end

-- Servers whose version changes a result run at the version the project's lockfile pins, never
-- one from PATH. Each returns the command for a root dir, or nil and why not.
local function python_server(tool)
  return function(root)
    local bin = project_bin(root, ".venv/bin/" .. tool)
    if bin then
      return { bin, "server" }
    end
    if vim.fs.root(root, { "pyproject.toml", "uv.lock" }) then
      return nil, tool .. " is not in the project's .venv (run uv sync; uv add --dev " .. tool .. ")"
    end
    return { "uvx", tool, "server" } -- outside a uv project: uv's cached copy
  end
end

local function node_server(tool, args)
  return function(root)
    local bin = project_bin(root, "node_modules/.bin/" .. tool)
    if bin then
      return vim.list_extend({ bin }, args)
    end
    return nil, tool .. " is not in the project's node_modules (run pnpm install)"
  end
end

-- rust-analyzer through rustup's proxy is the copy in the project's toolchain; the proxy fails
-- when that toolchain lacks the component, so probe it once per root before attaching
local rust_ok = {}
local function rust_server(root)
  if rust_ok[root] == nil then
    local ok, res = pcall(function()
      return vim.system({ "rust-analyzer", "--version" }, { cwd = root }):wait(10000)
    end)
    rust_ok[root] = ok and res.code == 0
  end
  if rust_ok[root] then
    return { "rust-analyzer" }
  end
  return nil, "rust-analyzer is not in the project's toolchain (add it to components in rust-toolchain.toml)"
end

local server_cmds = {
  ruff = python_server("ruff"),
  ty = python_server("ty"),
  rust = rust_server,
  tsc = node_server("tsc", { "--lsp", "--stdio" }),
  oxlint = node_server("oxlint", { "--lsp" }),
}

-- LSP cmd for a project server: resolved per root dir (see config_root, which checked it)
local function project_cmd(name)
  return function(dispatchers, config)
    local cmd = assert(server_cmds[name](config.root_dir))
    return vim.lsp.rpc.start(cmd, dispatchers, { cwd = config.root_dir })
  end
end

-- LSP root_dir: attach only where the config exists, rooted at its directory, and, for a
-- project server, only where its binary does (else one warning per root)
local warned_roots = {}
local function config_root(name)
  return function(buf, on_dir)
    local dir = configs[name].find(vim.api.nvim_buf_get_name(buf))
    if not dir then
      return
    end
    if server_cmds[name] then
      local cmd, why = server_cmds[name](dir)
      if not cmd then
        if not warned_roots[name .. dir] then
          warned_roots[name .. dir] = true
          vim.notify(why .. ". Not attached.", vim.log.levels.WARN)
        end
        return
      end
    end
    on_dir(dir)
  end
end

-- One line per file buffer listing the configs it lacks, so a skipped tool is never silent
local required = {
  python = { "ruff", "ty" },
  rust = { "rust" },
  javascript = { "tsc", "oxlint", "oxfmt" },
  javascriptreact = { "tsc", "oxlint", "oxfmt" },
  typescript = { "tsc", "oxlint", "oxfmt" },
  typescriptreact = { "tsc", "oxlint", "oxfmt" },
  json = { "oxfmt" },
  jsonc = { "oxfmt" },
  lua = { "stylua" },
}
vim.api.nvim_create_autocmd("FileType", {
  pattern = vim.tbl_keys(required),
  callback = function(args)
    local path = vim.api.nvim_buf_get_name(args.buf)
    if vim.bo[args.buf].buftype ~= "" or path == "" or vim.b[args.buf].missing_configs_warned then
      return
    end
    local missing = {}
    for _, name in ipairs(required[args.match]) do
      if not configs[name].find(path) then
        table.insert(missing, configs[name].desc)
      end
    end
    if #missing > 0 then
      vim.b[args.buf].missing_configs_warned = true
      vim.notify(
        "No project config: " .. table.concat(missing, "; ") .. ". Not linted/formatted by those tools.",
        vim.log.levels.WARN
      )
    end
  end,
})

vim.lsp.config("lua_ls", {
  cmd = { "lua-language-server" },
  filetypes = { "lua" },
  root_markers = { ".luarc.json", ".luarc.jsonc", "stylua.toml", ".stylua.toml", ".git" },
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      workspace = {
        checkThirdParty = false,
        library = { vim.env.VIMRUNTIME, "${3rd}/luv/library" },
      },
    },
  },
})

vim.lsp.config("ty", {
  cmd = project_cmd("ty"),
  filetypes = { "python" },
  root_dir = config_root("ty"),
})

vim.lsp.config("ruff", {
  cmd = project_cmd("ruff"),
  filetypes = { "python" },
  root_dir = config_root("ruff"),
})

vim.lsp.config("rust_analyzer", {
  cmd = project_cmd("rust"),
  filetypes = { "rust" },
  root_dir = config_root("rust"),
  settings = {
    ["rust-analyzer"] = {
      check = { command = "clippy" },
    },
  },
})

-- TypeScript 7's native compiler is its own language server
vim.lsp.config("tsc", {
  cmd = project_cmd("tsc"),
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root_dir = config_root("tsc"),
})

vim.lsp.config("oxlint", {
  cmd = project_cmd("oxlint"),
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root_dir = config_root("oxlint"),
})

-- Editor-only servers (from mise; their version changes no result). Diagnostics and navigation
-- only: they never format, and bashls runs neither shellcheck nor shfmt with its defaults.
vim.lsp.config("bashls", {
  cmd = { "bash-language-server", "start" },
  filetypes = { "sh", "bash" },
  root_markers = { ".git" },
  settings = { bashIde = { shellcheckPath = "", shfmt = { path = "" } } },
})

vim.lsp.config("yamlls", {
  cmd = { "yaml-language-server", "--stdio" },
  filetypes = { "yaml" },
  root_markers = { ".git" },
  settings = { yaml = { format = { enable = false } } },
})

vim.lsp.config("jsonls", {
  cmd = { "vscode-json-language-server", "--stdio" },
  filetypes = { "json", "jsonc" },
  root_markers = { ".git" },
})

vim.lsp.config("marksman", {
  cmd = { "marksman", "server" },
  filetypes = { "markdown" },
  root_markers = { ".marksman.toml", ".git" },
})

vim.lsp.config("taplo", {
  cmd = { "taplo", "lsp", "stdio" },
  filetypes = { "toml" },
  root_markers = { ".taplo.toml", "taplo.toml", ".git" },
})

-- Servers that never format. CLI formatters run on save instead (see below): oxfmt for JS/TS,
-- stylua for Lua. lua_ls's built-in formatter differs from stylua, which `stylua --check`
-- enforces. Editor-only servers have no project config, so they must not format either.
local cli_formatted = {
  tsc = true,
  oxlint = true,
  lua_ls = true,
  bashls = true,
  yamlls = true,
  jsonls = true,
  marksman = true,
  taplo = true,
}

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_attach_grp", {}),
  callback = function(args)
    local client = assert(vim.lsp.get_client_by_id(args.data.client_id))

    -- Disable hover in favor of ty
    if client.name == "ruff" then
      client.server_capabilities.hoverProvider = false
    end

    if cli_formatted[client.name] then
      client.server_capabilities.documentFormattingProvider = false
      client.server_capabilities.documentRangeFormattingProvider = false
    end

    -- Native completion
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end

    -- Auto-format on save, once per buffer. Which clients format is decided at save time, not
    -- here: ruff registers its formatter dynamically, after LspAttach has fired.
    if not vim.b[args.buf].lsp_format_on_save then
      vim.b[args.buf].lsp_format_on_save = true
      vim.api.nvim_create_autocmd("BufWritePre", {
        group = vim.api.nvim_create_augroup("lsp_attach_grp", { clear = false }),
        buffer = args.buf,
        callback = function()
          local function formats(c)
            return not cli_formatted[c.name] and not c:supports_method("textDocument/willSaveWaitUntil", args.buf)
          end
          local clients = vim.lsp.get_clients({ bufnr = args.buf, method = "textDocument/formatting" })
          if vim.iter(clients):any(formats) then
            vim.lsp.buf.format({ bufnr = args.buf, filter = formats, timeout_ms = 1000 })
          end
        end,
      })
    end
  end,
})

-- Run a formatter that reads the buffer on stdin and writes the result to stdout
local function format_stdin(buf, cmd, cwd)
  local input = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
  local res = vim.system(cmd, { stdin = input, cwd = cwd, text = true }):wait(5000)
  if res.code ~= 0 then
    vim.notify(vim.fs.basename(cmd[1]) .. ": " .. (res.stderr or "failed"), vim.log.levels.WARN)
    return
  end
  if res.stdout ~= input then
    local view = vim.fn.winsaveview()
    local out = vim.split(res.stdout, "\n", { plain = true })
    if out[#out] == "" then
      table.remove(out)
    end
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, out)
    vim.fn.winrestview(view)
  end
end

-- Register a BufWritePre formatter for the given filetypes; fn(buf, file, dir) formats
local function format_on_save(name, filetypes, fn)
  vim.api.nvim_create_autocmd("FileType", {
    pattern = filetypes,
    callback = function(args)
      vim.api.nvim_create_autocmd("BufWritePre", {
        group = vim.api.nvim_create_augroup(name .. "_" .. args.buf, { clear = true }),
        buffer = args.buf,
        callback = function()
          local file = vim.api.nvim_buf_get_name(args.buf)
          fn(args.buf, file, vim.fs.dirname(file))
        end,
      })
    end,
  })
end

-- oxfmt for JS/TS/JSON, only under a project oxfmt config, and only the project's own install
format_on_save("oxfmt", {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
  "json",
  "jsonc",
}, function(buf, file, dir)
  if not configs.oxfmt.find(file) then
    return -- the FileType warning already said so
  end
  local bin = project_bin(dir, "node_modules/.bin/oxfmt")
  if not bin then
    vim.notify("oxfmt is not in the project's node_modules (run pnpm install); file not formatted", vim.log.levels.WARN)
    return
  end
  format_stdin(buf, { bin, "--stdin-filepath", file }, dir)
end)

-- stylua for Lua, only under a project stylua.toml; mise's copy, as Lua has no project lockfile
format_on_save("stylua", { "lua" }, function(buf, file, dir)
  if not configs.stylua.find(file) then
    return -- the FileType warning already said so
  end
  if vim.fn.executable("stylua") == 0 then
    vim.notify("stylua is not installed; file not formatted", vim.log.levels.WARN)
    return
  end
  format_stdin(buf, { "stylua", "--search-parent-directories", "--stdin-filepath", file, "-" }, dir)
end)

-- Colour column one past the line limit in the project config of the filetype's formatter.
-- A config without one gives a warning and no column; a missing config is warned about above.
local function first_file(dir, names)
  for _, name in ipairs(names) do
    local file = dir .. "/" .. name
    if vim.uv.fs_stat(file) then
      return file
    end
  end
end

-- Integer `key` in table `tbl` ("" for the top level) of a TOML file, or nil
local function toml_int(file, tbl, key)
  local f = io.open(file)
  if not f then
    return nil
  end
  local current = ""
  for line in f:lines() do
    local header = line:match("^%s*%[([^%]]+)%]")
    if header then
      current = vim.trim(header)
    elseif current == tbl then
      local value = line:match("^%s*" .. vim.pesc(key) .. "%s*=%s*(%d+)")
      if value then
        f:close()
        return tonumber(value)
      end
    end
  end
  f:close()
end

-- Per formatter: fn(dir) returning the limit (or nil) and the file read,
-- in the formatter's own lookup order
local line_limit = {
  ruff = function(dir)
    local file = first_file(dir, { ".ruff.toml", "ruff.toml" })
    if file then
      return toml_int(file, "", "line-length"), file
    end
    file = dir .. "/pyproject.toml"
    return toml_int(file, "tool.ruff", "line-length"), file
  end,
  rust = function(dir)
    local file = assert(first_file(dir, { "rustfmt.toml", ".rustfmt.toml" }))
    return toml_int(file, "", "max_width"), file
  end,
  oxfmt = function(dir)
    local file = first_file(dir, { ".oxfmtrc.json", ".oxfmtrc.jsonc" })
      or vim.fn.glob(dir .. "/oxfmt.config.*", false, true)[1]
    local f = assert(io.open(file))
    local text = f:read("*a")
    f:close()
    return tonumber(text:match("printWidth[\"']?%s*:%s*(%d+)")), file
  end,
  stylua = function(dir)
    local file = assert(first_file(dir, { "stylua.toml", ".stylua.toml" }))
    return toml_int(file, "", "column_width"), file
  end,
}
local limit_key = { ruff = "line-length", rust = "max_width", oxfmt = "printWidth", stylua = "column_width" }
local formatter_of = {
  python = "ruff",
  rust = "rust",
  javascript = "oxfmt",
  javascriptreact = "oxfmt",
  typescript = "oxfmt",
  typescriptreact = "oxfmt",
  json = "oxfmt",
  jsonc = "oxfmt",
  lua = "stylua",
}
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("colorcolumn", { clear = true }),
  callback = function(args)
    vim.opt_local.colorcolumn = ""
    local name = formatter_of[args.match]
    local path = vim.api.nvim_buf_get_name(args.buf)
    if not name or vim.bo[args.buf].buftype ~= "" then
      return
    end
    local dir = configs[name].find(path)
    if not dir then
      return
    end
    local limit, file = line_limit[name](dir)
    if limit then
      vim.opt_local.colorcolumn = tostring(limit + 1)
    elseif not vim.b[args.buf].line_limit_warned then
      vim.b[args.buf].line_limit_warned = true
      vim.notify("No " .. limit_key[name] .. " in " .. file .. ". No colour column.", vim.log.levels.WARN)
    end
  end,
})

-- Diagnostics
vim.diagnostic.config({
  virtual_text = {
    format = function(diagnostic)
      if diagnostic.code then
        return string.format("%s [%s]", diagnostic.message, diagnostic.code)
      end
      return diagnostic.message
    end,
  },
  severity_sort = true,
})

-- Enable LSPs
vim.lsp.enable({
  "lua_ls",
  "ty",
  "ruff",
  "rust_analyzer",
  "tsc",
  "oxlint",
  "bashls",
  "yamlls",
  "jsonls",
  "marksman",
  "taplo",
})
