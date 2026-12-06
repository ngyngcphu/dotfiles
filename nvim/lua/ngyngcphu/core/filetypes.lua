vim.filetype.add({
	extension = {
		-- Neovim guesses `tf` (TinyFugue) for *.tf files it can't sniff, e.g. new empty files
		tf = "terraform",
		tfstate = "json",
	},
	filename = {
		[".terraformrc"] = "hcl",
		["terraform.rc"] = "hcl",
	},
	pattern = {
		[".*%.tfstate%.backup"] = "json",
	},
})

-- Prose files wrap long lines to the window width (code keeps `wrap = false` from options.lua):
-- break at word boundaries, indent continuation lines like the line they belong to, and make j/k
-- move by screen line inside a wrapped line (with a count, e.g. 5j, they still move by real lines).
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("UserProseWrap", { clear = true }),
	pattern = { "markdown", "text", "gitcommit" },
	callback = function(args)
		vim.opt_local.wrap = true
		vim.opt_local.linebreak = true
		vim.opt_local.breakindent = true
		if args.match == "markdown" then
			-- indent wrapped lines past a quote, bullet or number marker ("> ", "- ", "1. ") so they line
			-- up with the text instead of starting under the marker
			vim.opt_local.formatlistpat = [[^\s*\(>\s*\)*\(\d\+[.)]\|[-*+]\)\?\s*]]
			vim.opt_local.breakindentopt = "list:-1"
		end
		for _, key in ipairs({ "j", "k" }) do
			vim.keymap.set({ "n", "x" }, key, function()
				return vim.v.count == 0 and "g" .. key or key
			end, { buffer = args.buf, expr = true, desc = "Move by screen line" })
		end
	end,
})
