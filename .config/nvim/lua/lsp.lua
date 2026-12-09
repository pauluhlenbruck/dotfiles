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

-- LSP root_dir: attach only where the config exists, rooted at its directory
local function config_root(name)
  return function(buf, on_dir)
    local dir = configs[name].find(vim.api.nvim_buf_get_name(buf))
    if dir then
      on_dir(dir)
    end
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
  cmd = { "ty", "server" },
  filetypes = { "python" },
  root_dir = config_root("ty"),
})

vim.lsp.config("ruff", {
  cmd = { "ruff", "server" },
  filetypes = { "python" },
  root_dir = config_root("ruff"),
})

vim.lsp.config("rust_analyzer", {
  cmd = { "rust-analyzer" },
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
  cmd = { "tsc", "--lsp", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root_dir = config_root("tsc"),
})

vim.lsp.config("oxlint", {
  cmd = { "oxlint", "--lsp" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root_dir = config_root("oxlint"),
})

-- CLI formatters run on save instead (see below): oxfmt for JS/TS, stylua for Lua.
-- lua_ls's built-in formatter differs from stylua, which `stylua --check` enforces.
local cli_formatted = { tsc = true, oxlint = true, lua_ls = true }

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

-- oxfmt for JS/TS/JSON, only under a project oxfmt config (prefers the project's local install)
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
  local local_bin = vim.fs.find("node_modules/.bin/oxfmt", { upward = true, path = dir })[1]
  local bin = local_bin or "oxfmt"
  if vim.fn.executable(bin) == 0 then
    vim.notify("oxfmt is not installed; file not formatted", vim.log.levels.WARN)
    return
  end
  format_stdin(buf, { bin, "--stdin-filepath", file }, dir)
end)

-- stylua for Lua, only under a project stylua.toml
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
})
