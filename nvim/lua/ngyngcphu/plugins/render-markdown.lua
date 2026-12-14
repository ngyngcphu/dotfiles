-- Markdown preview inside the editor: headings, tables, code blocks, lists, checkboxes, links and quotes
-- are drawn as formatted text (images come from image.nvim). The line under the cursor shows the raw
-- markdown so you can edit it, and insert mode shows everything raw. <leader>mr toggles the preview.
return {
	"MeanderingProgrammer/render-markdown.nvim",
	dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
	ft = { "markdown" },
	keys = {
		{ "<leader>mr", "<cmd>RenderMarkdown toggle<CR>", ft = "markdown", desc = "Toggle markdown preview" },
	},
	opts = {
		render_modes = { "n", "c", "t" }, -- formatted in normal mode, raw while typing
		-- No hidden lines (`conceal_lines`): Neovim 0.12 sometimes stops repainting part of the window
		-- while scrolling past them, showing the same rows over and over until <C-l>. render-markdown
		-- hides lines for code fences (border = "hide") and for table rows wider than the window
		-- (pipe_table.wrap redraws them as wrapped virtual lines).
		code = { width = "block", left_pad = 1, right_pad = 1, border = "thin" }, -- code blocks only as wide as their code
		pipe_table = { wrap = false }, -- tables wider than the window wrap like plain text
		heading = { width = "block", left_pad = 1, right_pad = 1 }, -- heading backgrounds hug the text
		quote = { repeat_linebreak = true }, -- keep the quote bar on wrapped lines (prose wraps, see core/filetypes.lua)
	},
}
