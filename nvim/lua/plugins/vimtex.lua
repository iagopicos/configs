return {
  "lervag/vimtex",
  lazy = false,
  init = function()
    vim.g.maplocalleader = "\\"
    vim.g.vimtex_view_method = "zathura"
    vim.g.vimtex_compiler_method = "latexmk"
    vim.g.vimtex_quickfix_mode = 0
    vim.g.vimtex_compiler_latexmk_engines = {
      _ = "-xelatex",
    }
    vim.g.vimtex_compiler_latexmk = {
      options = {
        "-synctex=1",
        "-interaction=nonstopmode",
      },
    }
  end,
}
