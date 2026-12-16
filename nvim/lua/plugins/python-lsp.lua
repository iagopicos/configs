return {
  -- Only one Python LSP: pyright (LazyVim's python extra) + ruff (lint).
  -- pylsp was installed by hand in Mason, so mason-lspconfig auto-started it and duplicated both.
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        pylsp = { enabled = false },
      },
    },
  },
  -- Hide LSP progress popups for the Python servers only (pyright re-analyzes on every edit).
  -- Other languages (gopls, etc.) keep showing them.
  {
    "folke/noice.nvim",
    opts = function(_, opts)
      opts.routes = opts.routes or {}
      table.insert(opts.routes, 1, {
        filter = {
          event = "lsp",
          kind = "progress",
          cond = function(message)
            local client = vim.tbl_get(message.opts, "progress", "client")
            return client == "pyright" or client == "ruff"
          end,
        },
        opts = { skip = true },
      })
    end,
  },
}
