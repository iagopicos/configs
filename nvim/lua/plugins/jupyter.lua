-- Jupyter-style notebooks in Neovim
--   molten-nvim  : run code against a Jupyter kernel (e.g. "cvi"), output inline
--   image.nvim   : show plots/images inline (kitty graphics protocol)
--   jupytext.nvim: open .ipynb as `# %%` Python scripts (only if `jupytext` is on PATH)
--
-- Workflow: open a .py file, split it into cells with `# %%`,
-- <leader>ji to pick a kernel, <leader>jc to run the cell under the cursor.
--
-- ISOLATED: everything here is OFF unless Neovim is started from inside a
-- virtualenv that has jupytext installed (e.g. `workon CVI && nvim`).
-- Started normally, none of these plugins, keymaps or settings are loaded.
-- (`cond` instead of returning {} so `:Lazy clean` does not uninstall them.)
local enabled = vim.env.VIRTUAL_ENV ~= nil and vim.fn.executable("jupytext") == 1

if enabled then
  -- Use system Python for Neovim's remote plugins (it has pynvim + jupyter_client),
  -- not the active virtualenv's Python.
  vim.g.python3_host_prog = "/usr/bin/python3"
end

-- Find the `# %%` cell around the cursor and return its first and last line
local function cell_range()
  local marker = "^# %%"
  local start = vim.fn.search(marker, "bcnW")
  start = start == 0 and 1 or start + 1
  local stop = vim.fn.search(marker, "nW")
  stop = stop == 0 and vim.fn.line("$") or stop - 1
  return start, stop
end

-- Hide/show every output (text and plots). Results stay in memory, nothing is re-run.
local hidden = {} -- buffer -> saved text outputs
local function show_outputs(buf)
  if not hidden[buf] then
    return
  end
  local ns = vim.api.nvim_create_namespace("molten-extmarks")
  local images = hidden[buf].images
  for id, details in pairs(hidden[buf].texts) do
    local pos = vim.api.nvim_buf_get_extmark_by_id(buf, ns, id, {})
    if pos[1] then
      vim.api.nvim_buf_set_extmark(buf, ns, pos[1], 0, { id = id, virt_lines = details.virt_lines })
    end
  end
  hidden[buf] = nil
  local image = require("image")
  image.enable()
  for _, img in ipairs(images) do
    img:render()
  end
end

local function toggle_outputs()
  local buf = vim.api.nvim_get_current_buf()
  if hidden[buf] then
    return show_outputs(buf)
  end
  local ns = vim.api.nvim_create_namespace("molten-extmarks")
  local saved = {}
  for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, { details = true })) do
    if m[4].virt_lines then
      saved[m[1]] = m[4]
      vim.api.nvim_buf_set_extmark(buf, ns, m[2], 0, { id = m[1] })
    end
  end
  if next(saved) == nil then
    return
  end
  local image = require("image")
  local images = image.get_images({ buffer = buf })
  hidden[buf] = { texts = saved, images = images }
  for _, img in ipairs(images) do
    img:clear()
  end
  image.disable()
end

local function run_cell(move_next)
  show_outputs(vim.api.nvim_get_current_buf())
  local start, stop = cell_range()
  if stop >= start then
    vim.fn.MoltenEvaluateRange(start, stop)
  end
  if move_next then
    vim.api.nvim_win_set_cursor(0, { math.min(stop + 2, vim.fn.line("$")), 0 })
  end
end

-- Run fn now, or start the virtualenv's kernel first (CVI -> "cvi") and run it once ready
local function with_kernel(fn)
  if #vim.fn.MoltenRunningKernels(true) > 0 then
    return fn()
  end
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_create_autocmd("User", {
    pattern = "MoltenKernelReady",
    group = vim.api.nvim_create_augroup("jupyter-run-all", { clear = true }),
    once = true,
    callback = function()
      vim.schedule(function()
        if vim.api.nvim_get_current_buf() == buf then
          fn()
        end
      end)
    end,
  })
  vim.cmd("MoltenInit " .. vim.fs.basename(vim.env.VIRTUAL_ENV):lower())
end

-- Run every code cell, in order, that starts at or above line `upto`
local function run_cells(upto)
  show_outputs(vim.api.nvim_get_current_buf())
  with_kernel(function()
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local marks = {}
    for i, l in ipairs(lines) do
      if l:match("^# %%%%") then
        marks[#marks + 1] = i
      end
    end
    for n, m in ipairs(marks) do
      local first, last = m + 1, (marks[n + 1] or #lines + 1) - 1
      local has_code = false
      for i = first, last do
        has_code = has_code or (lines[i]:match("%S") and not lines[i]:match("^%s*#"))
      end
      if m <= upto and has_code and not lines[m]:match("%[markdown%]") then
        vim.fn.MoltenEvaluateRange(first, last)
      end
    end
  end)
end

local function goto_cell(flags)
  vim.fn.search("^# %%", flags .. "W")
end

-- neopyter: `name.ju.py` in Neovim <-> `name.ipynb` open in JupyterLab (results shown there).
-- In .ju.py buffers the same <leader>j keys run cells in JupyterLab instead of molten.
local function lab(method, after)
  return function()
    local nb = require("neopyter.jupyter").notebook
    require("neopyter.async").run(function()
      if not (nb and nb:is_connecting()) then
        return vim.notify("JupyterLab no está conectado (¿está abierto? `:Neopyter status`)", vim.log.levels.WARN)
      end
      method(nb)
      if after then
        vim.schedule(after)
      end
    end)
  end
end

local function neopyter_keys(buf)
  local function map(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc })
  end
  map("<leader>jc", lab(function(nb) nb:run_selected_cell() end), "Run cell (JupyterLab)")
  map("<leader>jn", lab(function(nb) nb:run_selected_cell() end, function() goto_cell("") end), "Run cell and go to next (JupyterLab)")
  map("<leader>ja", lab(function(nb) nb:run_all_above(); nb:run_selected_cell() end), "Run all up to this cell (JupyterLab)")
  map("<leader>jA", lab(function(nb) nb:run_all() end), "Run all cells (JupyterLab)")
  map("<leader>jR", lab(function(nb) nb:restart_kernel() end), "Restart kernel (JupyterLab)")
  -- (`:w` already saves the .ipynb with its outputs: neopyter does it on write)
end

-- :JupyterPair  pairs `name.ipynb` with `name.ju.py`, creating whichever is missing.
--   From an .ipynb (or :JupyterPair path.ipynb): creates/opens name.ju.py
--   From a .ju.py: creates name.ipynb so JupyterLab can open it (kernel "python3" =
--   the virtualenv JupyterLab was started from, e.g. CVI)
local function pair(opts)
  local path = vim.fn.fnamemodify(opts.args ~= "" and opts.args or vim.api.nvim_buf_get_name(0), ":p")
  local ipynb, ju
  if path:match("%.ipynb$") then
    ipynb, ju = path, (path:gsub("%.ipynb$", ".ju.py"))
  elseif path:match("%.ju%.py$") then
    ipynb, ju = (path:gsub("%.ju%.py$", ".ipynb")), path
  else
    return vim.notify("Usa :JupyterPair desde un .ipynb o un .ju.py", vim.log.levels.WARN)
  end
  local function jupytext(args)
    local out = vim.fn.system(vim.list_extend({ "jupytext" }, args))
    if vim.v.shell_error ~= 0 then
      vim.notify(out, vim.log.levels.ERROR)
      return false
    end
    return true
  end
  -- neopyter's format: no jupytext header (it would become a cell) and markdown in """ """
  local fmt = { "--opt", 'cell_markers="""' }
  local to_ju = { "--to", "py:percent", "--opt", "notebook_metadata_filter=-all", "--opt", "cell_metadata_filter=-all" }
  if vim.fn.filereadable(ju) == 0 and not jupytext(vim.list_extend(vim.list_extend(to_ju, fmt), { "-o", ju, ipynb })) then
    return
  end
  if vim.fn.filereadable(ipynb) == 0 then
    if vim.bo.modified then
      vim.cmd.write()
    end
    if not jupytext(vim.list_extend({ "--to", "ipynb", "--set-kernel", "python3" }, vim.list_extend(fmt, { "-o", ipynb, ju }))) then
      return
    end
  end
  if vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p") == ju then
    vim.cmd.edit() -- reload so neopyter finds the new .ipynb
  else
    vim.cmd.edit(vim.fn.fnameescape(ju))
  end
end

return {
  -- Less noise, only in Jupyter mode (these change nothing when `enabled` is false).
  -- No `cond` here: it would switch off the whole plugin in normal Neovim.
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      if enabled then
        opts.servers = opts.servers or {}
        opts.servers.pylsp = { enabled = false } -- duplicates pyright + ruff
        opts.servers.harper_ls = { enabled = false } -- English checker, flags Spanish comments
        -- No type errors (cv2 stubs are noisy); completion and unresolved imports stay
        opts.servers.pyright = vim.tbl_deep_extend("force", opts.servers.pyright or {}, {
          settings = { python = { analysis = { typeCheckingMode = "off" } } },
        })
        -- PLC0206: "use .items()" style hint
        opts.servers.ruff = vim.tbl_deep_extend("force", opts.servers.ruff or {}, {
          init_options = { settings = { lint = { ignore = { "PLC0206" } } } },
        })
      end
    end,
  },
  {
    "folke/noice.nvim",
    opts = function(_, opts)
      if enabled then
        opts.lsp = opts.lsp or {}
        opts.lsp.progress = { enabled = false } -- no popup on every edit
      end
    end,
  },

  {
    "3rd/image.nvim",
    cond = enabled,
    build = false, -- use the ImageMagick CLI, no luarocks build needed
    opts = {
      backend = "kitty",
      processor = "magick_cli",
      integrations = {
        markdown = { enabled = false },
        neorg = { enabled = false },
      },
      max_width = 100,
      max_height = 20,
      max_height_window_percentage = math.huge,
      max_width_window_percentage = math.huge,
      window_overlap_clear_enabled = true,
    },
  },

  {
    "benlubas/molten-nvim",
    cond = enabled,
    version = "^1.0.0",
    dependencies = { "3rd/image.nvim" },
    lazy = false, -- remote plugin: keep it loaded so its commands are always registered
    build = ":UpdateRemotePlugins",
    init = function()
      vim.g.molten_image_provider = "image.nvim"
      vim.g.molten_output_win_max_height = 20
      vim.g.molten_auto_open_output = false -- show output as virtual text below the cell instead
      vim.g.molten_virt_text_output = true
      vim.g.molten_image_location = "float" -- no plots between code lines: see them with <leader>jo
      vim.g.molten_virt_lines_off_by_1 = true
      vim.g.molten_wrap_output = true
    end,
    keys = {
      { "<leader>j", "", desc = "+jupyter" },
      { "<leader>ji", "<cmd>MoltenInit<cr>", desc = "Init kernel (pick cvi)" },
      { "<leader>jc", function() run_cell(false) end, desc = "Run cell" },
      { "<leader>jn", function() run_cell(true) end, desc = "Run cell and go to next" },
      { "<leader>ja", function() run_cells(vim.fn.line(".")) end, desc = "Run all up to this cell (included)" },
      { "<leader>jA", function() run_cells(math.huge) end, desc = "Run all cells" },
      { "<leader>jl", "<cmd>MoltenEvaluateLine<cr>", desc = "Run line" },
      { "<leader>jv", ":<C-u>MoltenEvaluateVisual<cr>gv<esc>", mode = "v", desc = "Run selection" },
      { "<leader>jr", "<cmd>MoltenReevaluateCell<cr>", desc = "Re-run last cell" },
      { "<leader>jo", "<cmd>noautocmd MoltenEnterOutput<cr>", desc = "Open output (plot + text); again to enter" },
      { "<leader>jh", toggle_outputs, desc = "Hide/show all outputs" },
      { "<leader>jd", "<cmd>MoltenDelete<cr>", desc = "Delete cell output" },
      { "<leader>jR", "<cmd>MoltenRestart!<cr>", desc = "Restart kernel" },
      { "<leader>jI", "<cmd>MoltenInterrupt<cr>", desc = "Interrupt kernel" },
      { "<leader>jq", "<cmd>MoltenDeinit<cr>", desc = "Stop kernel" },
      { "]j", function() goto_cell("") end, desc = "Next cell" },
      { "[j", function() goto_cell("b") end, desc = "Previous cell" },
    },
  },

  {
    "SUSTech-data/neopyter",
    cond = enabled,
    version = "0.4.0", -- must match the JupyterLab extension: `pip install neopyter==0.4.0` in CVI
    dependencies = { "AbaoFromCUG/websocket.nvim" },
    lazy = false, -- attaches when a *.ju.py file is opened
    opts = {
      mode = "direct",
      remote_address = "127.0.0.1:9871", -- not 9001: kernels (e.g. VS Code) use 9000+; set the same port in JupyterLab's Neopyter panel
      file_pattern = { "*.ju.*" },
      on_attach = neopyter_keys,
    },
    config = function(_, opts)
      require("neopyter").setup(opts)
      vim.api.nvim_create_user_command("JupyterPair", pair, { nargs = "?", complete = "file" })
    end,
  },

  {
    "GCBallesteros/jupytext.nvim",
    cond = enabled,
    lazy = false, -- must be loaded before an .ipynb is opened
    opts = {
      style = "percent", -- .ipynb opens as `# %%` cells
      output_extension = "auto",
      force_ft = nil,
    },
    config = function(_, opts)
      require("jupytext").setup(opts)
      -- jupytext reads .ipynb via BufReadCmd, so BufReadPost never fires and LazyVim
      -- never loads the LSP / completion plugins for that buffer. Fire it ourselves
      -- (this autocmd runs after jupytext's, once the buffer is already python).
      vim.api.nvim_create_autocmd("BufReadCmd", {
        pattern = "*.ipynb",
        group = vim.api.nvim_create_augroup("jupytext-lsp", { clear = true }),
        callback = function(ev)
          vim.schedule(function()
            if vim.api.nvim_buf_is_valid(ev.buf) then
              local ft = vim.bo[ev.buf].filetype -- "python", set by jupytext
              -- nvim-lspconfig loads on BufReadPre, other LazyVim plugins on "LazyFile".
              -- (Not BufReadPost: that re-runs filetype detection, which sees the raw
              -- .ipynb with embedded images and flags it as a "big file".)
              vim.api.nvim_exec_autocmds("BufReadPre", { buffer = ev.buf, modeline = false })
              vim.api.nvim_exec_autocmds("User", { pattern = "LazyFile", modeline = false })
              -- Re-set the filetype so FileType fires again and the LSP attaches
              vim.bo[ev.buf].filetype = ft
              pcall(vim.treesitter.start, ev.buf) -- same highlighting as a normal .py
            end
          end)
        end,
      })
    end,
  },
}
