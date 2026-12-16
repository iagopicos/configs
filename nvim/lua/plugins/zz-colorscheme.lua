-- Colorscheme de nvim, independiente del tema de Omarchy.
-- El nombre "zz-" hace que se cargue después de theme.lua (symlink de Omarchy).
-- Para cambiar de tema, cambia solo `colorscheme` abajo.
return {
  -- Oxocarbon queda instalado (lazy) por si quieres volver: colorscheme = "oxocarbon"
  {
    "nyoom-engineering/oxocarbon.nvim",
    lazy = true,
    build = false, -- su rockspec pide Fennel vía luarocks y falla; el tema no lo necesita
  },
  {
    "webhooked/kanso.nvim",
    lazy = false,
    priority = 1000,
  },
  {
    "vague2k/vague.nvim",
    lazy = false,
    priority = 1000,
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        vim.o.background = "dark"
        vim.cmd.colorscheme("vague")
      end,
    },
  },
}
