-- Autocompletado de variables CSS (--foo) definidas en cualquier archivo del proyecto
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        css_variables = {
          filetypes = { "css", "scss", "sass", "less", "astro" },
        },
      },
    },
  },
}
