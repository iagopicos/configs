#!/usr/bin/env bash
# Instala la config de LazyVim de este repo en Fedora.
#
#   ./install.sh           Neovim + dependencias + config
#   ./install.sh --latex   lo mismo, y además LaTeX (texlive, latexmk, zathura)
#
# Se puede ejecutar varias veces: lo que ya está instalado se actualiza o se salta.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
WITH_LATEX=false
[[ "${1:-}" == "--latex" ]] && WITH_LATEX=true

say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

if ! command -v dnf >/dev/null; then
  echo "Este script es para Fedora (no encuentro dnf)." >&2
  exit 1
fi

mkdir -p "$BIN"
export PATH="$BIN:$PATH"

# --- Paquetes de Fedora ------------------------------------------------------
say "Instalando paquetes con dnf (pedirá la contraseña de sudo)"
PKGS=(
  neovim
  git curl wget unzip tar gzip xz
  gcc gcc-c++ make
  ripgrep fd-find fzf
  nodejs npm
  python3 python3-pip python3-neovim
  golang
  wl-clipboard xclip
  fontconfig ImageMagick
)
$WITH_LATEX && PKGS+=(texlive-scheme-medium texlive-xetex latexmk zathura zathura-pdf-mupdf)

sudo dnf install -y "${PKGS[@]}"

# LazyVim necesita Neovim 0.11 o más (Fedora suele traer una versión reciente)
nvim_minor="$(nvim --version | head -1 | sed -E 's/NVIM v0\.([0-9]+).*/\1/')"
if (( nvim_minor < 11 )); then
  echo "La versión de Neovim de dnf es demasiado antigua: $(nvim --version | head -1)" >&2
  echo "LazyVim necesita 0.11 o más." >&2
  exit 1
fi
nvim --version | head -1

# --- lazygit y tree-sitter: de dnf si están, si no de GitHub -----------------
say "lazygit"
if ! sudo dnf install -y lazygit 2>/dev/null; then
  version="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest | grep -Po '"tag_name": *"v\K[^"]*')"
  tmp="$(mktemp -d)"
  curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v${version}/lazygit_${version}_Linux_x86_64.tar.gz" | tar -xz -C "$tmp" lazygit
  install -m 755 "$tmp/lazygit" "$BIN/lazygit"
  rm -rf "$tmp"
fi

say "tree-sitter CLI"
if ! sudo dnf install -y tree-sitter-cli 2>/dev/null; then
  curl -fsSL https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-x64.gz | gunzip > "$BIN/tree-sitter"
  chmod +x "$BIN/tree-sitter"
fi

# --- Nerd Font ---------------------------------------------------------------
say "JetBrainsMono Nerd Font"
FONT_DIR="$HOME/.local/share/fonts/JetBrainsMonoNerd"
if [[ ! -d "$FONT_DIR" ]]; then
  mkdir -p "$FONT_DIR"
  curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C "$FONT_DIR"
  fc-cache -f >/dev/null
fi

# --- Enlazar la config -------------------------------------------------------
say "Enlazando ~/.config/nvim -> $REPO_DIR/nvim"
mkdir -p "$HOME/.config"
target="$HOME/.config/nvim"
if [[ -L "$target" ]]; then
  rm "$target"
elif [[ -e "$target" ]]; then
  backup="$target.bak.$(date +%Y%m%d-%H%M%S)"
  mv "$target" "$backup"
  echo "Config anterior guardada en $backup"
fi
ln -s "$REPO_DIR/nvim" "$target"

# --- Plugins -----------------------------------------------------------------
say "Instalando plugins (versiones de lazy-lock.json)"
nvim --headless "+Lazy! restore" +qa

say "Listo"
cat <<EOF
- Ejecuta: nvim
- La primera vez, Mason descargará los LSP y formateadores (tarda unos minutos).
- Pon "JetBrainsMono Nerd Font" como fuente de tu terminal para ver los iconos.
$($WITH_LATEX || echo "- LaTeX no se ha instalado. Si lo necesitas: ./install.sh --latex")
EOF
