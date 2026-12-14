return {
  "nvim-tree/nvim-tree.lua",
  dependencies = "nvim-tree/nvim-web-devicons",
  init = function()
    -- recommended settings from nvim-tree documentation: disable netrw as early as possible
    vim.g.loaded_netrw = 1
    vim.g.loaded_netrwPlugin = 1
  end,
  config = function()
    local nvimtree = require("nvim-tree")
    local api = require("nvim-tree.api")

    -- `i` in the tree: save the image in the clipboard (a screenshot taken with Cmd+Ctrl+Shift+4,
    -- an image copied from a browser, ...) into the folder under the cursor, or the folder of the
    -- file under the cursor. Needs pngpaste (Brewfile). The extension picks the format: .png, .jpg, .gif.
    local function paste_image()
      if vim.fn.executable("pngpaste") == 0 then
        vim.notify("pngpaste is not installed (brew install pngpaste)", vim.log.levels.ERROR)
        return
      end
      local node = api.tree.get_node_under_cursor()
      local dir = node and node.absolute_path or vim.uv.cwd()
      if node and node.type ~= "directory" then
        dir = vim.fn.fnamemodify(dir, ":h")
      end
      vim.ui.input({
        prompt = "Save clipboard image in " .. vim.fn.fnamemodify(dir, ":~:.") .. "/ as: ",
        default = os.date("image-%Y%m%d-%H%M%S") .. ".png",
      }, function(name)
        if not name or vim.trim(name) == "" then
          return
        end
        name = vim.trim(name)
        if not name:match("%.%w+$") then
          name = name .. ".png"
        end
        local path = dir .. "/" .. name
        if vim.uv.fs_stat(path) then
          vim.notify(name .. " already exists", vim.log.levels.WARN)
          return
        end
        vim.system({ "pngpaste", path }, {}, vim.schedule_wrap(function(result)
          if result.code ~= 0 then
            vim.notify("No image in the clipboard", vim.log.levels.WARN)
            return
          end
          api.tree.reload()
          api.tree.find_file({ buf = path, open = false, focus = false })
          vim.notify("Saved " .. vim.fn.fnamemodify(path, ":~:."))
        end))
      end)
    end

    nvimtree.setup({
      -- default tree keys, plus `i` to paste an image from the clipboard
      on_attach = function(bufnr)
        api.config.mappings.default_on_attach(bufnr)
        vim.keymap.set("n", "i", paste_image, {
          buffer = bufnr, noremap = true, silent = true, nowait = true,
          desc = "nvim-tree: Paste image from clipboard",
        })
      end,
      view = {
        width = 35,
        relativenumber = true,
      },
      -- change folder arrow icons
      renderer = {
        indent_markers = {
          enable = true,
        },
        icons = {
          glyphs = {
            folder = {
              arrow_closed = "", -- arrow when folder is closed
              arrow_open = "", -- arrow when folder is open
            },
          },
        },
      },
      -- disable window_picker for
      -- explorer to work well with
      -- window splits
      actions = {
        open_file = {
          window_picker = {
            enable = false,
          },
        },
      },
      filters = {
        custom = { ".DS_Store" },
      },
      git = {
        ignore = false,
      },
    })

    -- set keymaps
    local keymap = vim.keymap -- for conciseness

    keymap.set("n", "<leader>ee", "<cmd>NvimTreeToggle<CR>", { desc = "Toggle file explorer" }) -- toggle file explorer
    keymap.set("n", "<leader>ef", "<cmd>NvimTreeFindFileToggle<CR>", { desc = "Toggle file explorer on current file" }) -- toggle file explorer on current file
    keymap.set("n", "<leader>ec", "<cmd>NvimTreeCollapse<CR>", { desc = "Collapse file explorer" }) -- collapse file explorer
    keymap.set("n", "<leader>er", "<cmd>NvimTreeRefresh<CR>", { desc = "Refresh file explorer" }) -- refresh file explorer
  end
}
