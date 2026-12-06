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
		code = { width = "block", left_pad = 1, right_pad = 1 }, -- code blocks only as wide as their code
		heading = { width = "block", left_pad = 1, right_pad = 1 }, -- heading backgrounds hug the text
		quote = { repeat_linebreak = true }, -- keep the quote bar on wrapped lines (prose wraps, see core/filetypes.lua)
	},
}
