require("config.remote_clipboard").setup()
-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.opt.number = true
vim.opt.relativenumber = true
-- === CONFIGURACIÓN GLOBAL DE INDENTACIÓN (4 ESPACIOS) ===
vim.opt.tabstop = 4 -- Un tabulador tiene 4 espacios
vim.opt.shiftwidth = 4 -- Mover la indentación (<< o >>) usa 4 espacios
vim.opt.softtabstop = 4 -- Al presionar 'Tab', simulará 4 espacios
vim.opt.expandtab = true -- Convertir tabuladores en espacios

vim.api.nvim_create_autocmd("ColorScheme", {
	callback = function()
		-- midnight.nvim sets NonText fg = bg color (invisible) — fix it
		vim.api.nvim_set_hl(0, "NonText", { fg = "#4a5068" })
	end,
})
