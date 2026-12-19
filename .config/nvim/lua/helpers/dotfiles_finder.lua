-- The dotfiles finder: a Telescope file picker over every file of the dotfiles, on this machine.
local M = {}

-- Every file of the dotfiles, as paths under $HOME: the files tracked in the bare repository at
-- ~/.dotfiles, this machine's own files next to them (`*.local` and `*.local.*`, which the
-- dotfiles ignore everywhere) and the repository's list of this machine's ignore exceptions.
local function dotfiles_files()
  local home = vim.env.HOME
  local listing = vim
    .system({ "git", "--git-dir=" .. home .. "/.dotfiles", "--work-tree=" .. home, "ls-files" }, { cwd = home, text = true })
    :wait()
  assert(listing.code == 0, "git ls-files failed for the dotfiles: " .. listing.stderr)
  local files = vim.split(listing.stdout, "\n", { trimempty = true })
  local seen, folders = {}, {}
  for _, file in ipairs(files) do
    seen[file] = true
    folders[vim.fs.dirname(file)] = true
  end
  local function add(file)
    if not seen[file] and vim.uv.fs_stat(home .. "/" .. file) then
      seen[file] = true
      files[#files + 1] = file
    end
  end
  for folder in pairs(folders) do
    for name, kind in vim.fs.dir(home .. "/" .. folder) do
      -- not a folder: ~/.local has the name of one too
      if kind ~= "directory" and (name:match("%.local$") or name:match("%.local%.")) then
        add(folder == "." and name or folder .. "/" .. name)
      end
    end
  end
  add(".dotfiles/info/exclude")
  table.sort(files)
  return files
end

-- Open the finder.
function M.open()
  local config = require("telescope.config").values
  local opts = { cwd = vim.env.HOME }
  require("telescope.pickers")
    .new(opts, {
      prompt_title = "Dotfiles",
      finder = require("telescope.finders").new_table({
        results = dotfiles_files(),
        entry_maker = require("telescope.make_entry").gen_from_file(opts),
      }),
      previewer = config.file_previewer(opts),
      -- Each word typed must appear in the path as it is, as in the keymap finder.
      sorter = require("telescope").extensions.fzf.native_fzf_sorter({ case_mode = "smart_case", fuzzy = false }),
    })
    :find()
end

return M
