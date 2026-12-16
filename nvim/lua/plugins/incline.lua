-- Nombre del archivo flotante en cada split (solo cuando hay más de una ventana)
return {
  "b0o/incline.nvim",
  event = "VeryLazy",
  opts = {
    window = {
      padding = 1,
      margin = { horizontal = 1, vertical = 0 },
    },
    hide = {
      cursorline = false, -- visible siempre, aunque el cursor esté en la primera línea
      only_win = true, -- con una sola ventana no aparece (ya está lualine)
    },
    render = function(props)
      local path = vim.api.nvim_buf_get_name(props.buf)
      local name = path ~= "" and vim.fn.fnamemodify(path, ":t") or "[Sin nombre]"
      local icon, icon_hl = require("mini.icons").get("file", name)
      local modified = vim.bo[props.buf].modified

      -- Contexto para nombres repetidos en hexagonal: "users · port/" + "service.go"
      local prefix = ""
      if path ~= "" then
        local rel = vim.fs.relpath(LazyVim.root.get({ buf = props.buf }), path) or vim.fn.fnamemodify(path, ":~:.")
        local dirs = vim.split(rel, "/")
        table.remove(dirs) -- el nombre del archivo
        if #dirs == 1 then
          prefix = dirs[1] .. "/"
        elseif #dirs > 1 then
          local layer = table.concat(dirs, "/", 2) .. "/"
          prefix = dirs[1] .. " · " .. layer
          -- En splits estrechos, primero sobra la capa y después todo el contexto
          local max = math.floor(vim.api.nvim_win_get_width(props.win) * 0.6)
          if vim.fn.strdisplaywidth(prefix .. name) > max then
            prefix = dirs[1] .. " · "
          end
          if vim.fn.strdisplaywidth(prefix .. name) > max then
            prefix = ""
          end
        end
      end

      return {
        { icon .. " ", group = props.focused and icon_hl or "Comment" },
        { prefix, group = "Comment" },
        { name, gui = props.focused and "bold" or "none", group = not props.focused and "Comment" or nil },
        modified and { " ●", group = "DiagnosticWarn" } or "",
      }
    end,
  },
}
