# configs

Mis dotfiles.

## Neovim (LazyVim) en Debian 13

```sh
git clone https://github.com/iagopicos/configs ~/configs
cd ~/configs
./install.sh            # o ./install.sh --latex para instalar también LaTeX
```

El script:

- Instala las dependencias con `apt` (ripgrep, fd, fzf, node, python, go, lazygit...).
- Descarga Neovim estable de GitHub en `~/.local/opt/nvim`, porque la versión de apt (0.10) es demasiado antigua para LazyVim.
- Instala `tree-sitter` y JetBrainsMono Nerd Font.
- Enlaza `~/.config/nvim` con `~/configs/nvim` (si ya había una config, la guarda como `.bak`).
- Instala los plugins con las versiones fijadas en `lazy-lock.json`.

Como `~/.config/nvim` es un enlace al repo, para actualizar la config basta con `git pull`.

## Otros

- `yabai/`, `skhd/`, `.vimrc`, `.vim/`: configs antiguas de macOS.
