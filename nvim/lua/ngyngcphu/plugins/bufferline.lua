-- Tabs at the top, one per open file (like VS Code). Click a tab to switch, click its x to close.
-- ]b / [b (built into Neovim) or <S-l> / <S-h> go to the next / previous tab.
-- Vim's own tab pages (<leader>to, <leader>tn, ...) still work and show as numbers on the right.
return {
	"akinsho/bufferline.nvim",
	dependencies = { "nvim-tree/nvim-web-devicons" },
	version = "*",
	event = "VeryLazy",
	keys = {
		{ "<S-l>", "<cmd>BufferLineCycleNext<CR>", desc = "Next tab (buffer)" },
		{ "<S-h>", "<cmd>BufferLineCyclePrev<CR>", desc = "Previous tab (buffer)" },
		{ "<leader>bx", function() Snacks.bufdelete() end, desc = "Close tab (buffer), keep the window" },
		{ "<leader>bo", function() Snacks.bufdelete.other() end, desc = "Close other tabs (buffers)" },
		{ "<leader>bp", "<cmd>BufferLinePick<CR>", desc = "Pick a tab (buffer) by letter" },
		{ "<leader>b>", "<cmd>BufferLineMoveNext<CR>", desc = "Move tab (buffer) right" },
		{ "<leader>b<", "<cmd>BufferLineMovePrev<CR>", desc = "Move tab (buffer) left" },
	},
	opts = {
		options = {
			mode = "buffers", -- every open file is a tab ("tabs" only shows Vim tab pages)
			separator_style = "slant",
			diagnostics = "nvim_lsp", -- error/warning count on each tab
			-- closing a tab with the mouse keeps the window layout (nvim-tree stays put)
			close_command = function(buf)
				Snacks.bufdelete(buf)
			end,
			right_mouse_command = function(buf)
				Snacks.bufdelete(buf)
			end,
			-- start the tabs after the file tree instead of above it
			offsets = {
				{ filetype = "NvimTree", text = "File Explorer", highlight = "Directory", text_align = "left" },
			},
		},
	},
}
