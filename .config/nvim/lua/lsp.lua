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
  root_markers = { "ty.toml", "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" },
})

vim.lsp.config("ruff", {
  cmd = { "ruff", "server" },
  filetypes = { "python" },
  root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml", ".git" },
  init_options = {
    settings = {
      configurationPreference = "filesystemFirst",
      configuration = "~/.config/ruff/ruff.toml",
    },
  },
})

vim.lsp.config("rust_analyzer", {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
  root_markers = { "Cargo.toml", "rust-project.json", ".git" },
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
  root_markers = { "tsconfig.json", "jsconfig.json", "package.json", ".git" },
})

vim.lsp.config("oxlint", {
  cmd = { "oxlint", "--lsp" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root_markers = { ".oxlintrc.json" },
  workspace_required = true,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_attach_grp", {}),
  callback = function(args)
    local client = assert(vim.lsp.get_client_by_id(args.data.client_id))

    -- Disable hover in favor of ty
    if client.name == "ruff" then
      client.server_capabilities.hoverProvider = false
    end

    -- oxfmt formats JS/TS (see below), not tsc or oxlint
    if client.name == "tsc" or client.name == "oxlint" then
      client.server_capabilities.documentFormattingProvider = false
      client.server_capabilities.documentRangeFormattingProvider = false
    end

    -- Native completion
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end

    -- Auto-format on save.
    if
      not client:supports_method("textDocument/willSaveWaitUntil")
      and client:supports_method("textDocument/formatting")
    then
      vim.api.nvim_create_autocmd("BufWritePre", {
        group = vim.api.nvim_create_augroup("lsp_attach_grp", { clear = false }),
        buffer = args.buf,
        callback = function()
          vim.lsp.buf.format({ bufnr = args.buf, id = client.id, timeout_ms = 1000 })
        end,
      })
    end
  end,
})

-- oxfmt on save for JS/TS/JSON (prefers the project's local install)
local oxfmt_filetypes = {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
  "json",
  "jsonc",
}
local function oxfmt_has_config(dir)
  return vim.fs.find(function(name)
    return name:match("^%.oxfmtrc%.jsonc?$") ~= nil or name:match("^oxfmt%.config%.") ~= nil
  end, { upward = true, path = dir, limit = 1 })[1] ~= nil
end
vim.api.nvim_create_autocmd("FileType", {
  pattern = oxfmt_filetypes,
  callback = function(args)
    vim.api.nvim_create_autocmd("BufWritePre", {
      group = vim.api.nvim_create_augroup("oxfmt_" .. args.buf, { clear = true }),
      buffer = args.buf,
      callback = function()
        local file = vim.api.nvim_buf_get_name(args.buf)
        local dir = vim.fs.dirname(file)
        local local_bin = vim.fs.find("node_modules/.bin/oxfmt", { upward = true, path = dir })[1]
        local bin = local_bin or "oxfmt"
        if vim.fn.executable(bin) == 0 then
          vim.notify("oxfmt is not installed; file not formatted", vim.log.levels.WARN)
          return
        end
        local input = table.concat(vim.api.nvim_buf_get_lines(args.buf, 0, -1, false), "\n") .. "\n"
        local cmd = { bin, "--stdin-filepath", file }
        if not oxfmt_has_config(dir) then
          vim.list_extend(cmd, { "-c", vim.fn.expand("~/.config/oxfmt/oxfmtrc.json") })
        end
        local res = vim.system(cmd, { stdin = input, cwd = dir, text = true }):wait(5000)
        if res.code ~= 0 then
          vim.notify("oxfmt: " .. (res.stderr or "failed"), vim.log.levels.WARN)
          return
        end
        if res.stdout ~= input then
          local view = vim.fn.winsaveview()
          local out = vim.split(res.stdout, "\n", { plain = true })
          if out[#out] == "" then
            table.remove(out)
          end
          vim.api.nvim_buf_set_lines(args.buf, 0, -1, false, out)
          vim.fn.winrestview(view)
        end
      end,
    })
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
})
