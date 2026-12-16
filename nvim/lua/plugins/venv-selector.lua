-- La búsqueda "virtualenvs" por defecto ('python$' sin --full-path) encuentra
-- ipython, carpetas .../python/ de site-packages, etc. Solo queremos bin/python.
return {
  "linux-cultist/venv-selector.nvim",
  opts = {
    search = {
      virtualenvs = {
        command = "$FD '/bin/python$' ~/.virtualenvs --no-ignore-vcs --full-path --color never",
      },
    },
  },
}
