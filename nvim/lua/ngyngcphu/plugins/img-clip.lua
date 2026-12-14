-- Paste an image from the clipboard (a screenshot, an image copied from a browser, ...) into the file
-- you are editing: <leader>ip saves it in an `assets/` folder next to the file and inserts a link,
-- e.g. `![](assets/image-20261213-101500.png)` in markdown. Dragging an image file into the terminal
-- in insert mode does the same. Uses pngpaste on macOS (Brewfile).
-- To save an image into any folder without a link, press `i` on that folder in the file tree.
return {
	"HakonHarnes/img-clip.nvim",
	keys = {
		{ "<leader>ip", "<cmd>PasteImage<CR>", desc = "Paste image from clipboard (saved to assets/)" },
	},
	event = "VeryLazy", -- for drag and drop
	opts = {
		default = {
			dir_path = "assets",
			relative_to_current_file = true, -- assets/ next to the file, not in the cwd, so the link works
			file_name = "image-%Y%m%d-%H%M%S",
			prompt_for_file_name = true,
		},
	},
}
