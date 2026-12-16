-- Menos ruido en LaTeX: Harper no entiende .tex y los Underfull son solo estéticos
return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      -- Con vim.lsp.config y no opts.servers, para que Mason no lo instale a la fuerza
      vim.lsp.config("harper_ls", {
        filetypes = vim.tbl_filter(function(ft)
          return ft ~= "tex"
        end, vim.lsp.config.harper_ls.filetypes),
      })
      opts.servers.texlab = vim.tbl_deep_extend("force", opts.servers.texlab or {}, {
        settings = { texlab = { diagnostics = { ignoredPatterns = { "^Underfull" } } } },
      })
    end,
  },
}
