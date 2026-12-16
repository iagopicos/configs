return {
  {
    "folke/snacks.nvim",
    keys = {
      -- LazyVim define <leader>e como alias de <leader>fe; aquí lo separamos
      {
        "<leader>e",
        function()
          Snacks.explorer({ cwd = LazyVim.root() })
        end,
        desc = "Explorer Snacks (sidebar)",
      },
      {
        "<leader>fe",
        function()
          Snacks.explorer({
            cwd = LazyVim.root(),
            layout = { preset = "default", preview = false },
            -- Cerrar el flotante al abrir un archivo o al perder el foco
            jump = { close = true },
            auto_close = true,
          })
        end,
        desc = "Explorer Snacks (float)",
      },
    },
    opts = {
      picker = {
        sources = {
          explorer = {
            -- Mostrar archivos ocultos (dotfiles) como hacía Neo-tree
            hidden = true,
          },
        },
      },
    },
  },
}
