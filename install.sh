#!/usr/bin/env bash
# Instala la config de LazyVim de este repo en Debian 13 (Trixie).
#
#   ./install.sh           Neovim + dependencias + config
#   ./install.sh --latex   lo mismo, y además LaTeX (texlive, latexmk, zathura)
#
# Se puede ejecutar varias veces: lo que ya está instalado se actualiza o se salta.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
OPT="$HOME/.local/opt"
WITH_LATEX=false
[[ "${1:-}" == "--latex" ]] && WITH_LATEX=true

say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "Este script está pensado para x86_64." >&2
  exit 1
fi

mkdir -p "$BIN" "$OPT"
export PATH="$BIN:$PATH"

# --- Paquetes de Debian ------------------------------------------------------
say "Instalando paquetes con apt (pedirá la contraseña de sudo)"
PKGS=(
  git curl wget unzip tar gzip xz-utils build-essential
  ripgrep fd-find fzf
  nodejs npm
  python3 python3-venv python3-pip python3-pynvim
  golang-go
  wl-clipboard xclip
  fontconfig imagemagick
)
$WITH_LATEX && PKGS+=(texlive-xetex texlive-latex-extra latexmk zathura)

sudo apt-get update
sudo apt-get install -y "${PKGS[@]}"

# Debian llama "fdfind" a fd; LazyVim lo busca como "fd"
ln -sf "$(command -v fdfind)" "$BIN/fd"

# --- lazygit -----------------------------------------------------------------
say "lazygit"
if apt-cache show lazygit >/dev/null 2>&1; then
  sudo apt-get install -y lazygit
else
  version="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest | grep -Po '"tag_name": *"v\K[^"]*')"
  tmp="$(mktemp -d)"
  curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v${version}/lazygit_${version}_Linux_x86_64.tar.gz" | tar -xz -C "$tmp" lazygit
  install -m 755 "$tmp/lazygit" "$BIN/lazygit"
  rm -rf "$tmp"
fi

# --- Neovim (la de apt es la 0.10; LazyVim necesita 0.11 o más) ---------------
say "Neovim (última versión estable de GitHub)"
tmp="$(mktemp -d)"
curl -fsSL https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz | tar -xz -C "$tmp"
rm -rf "$OPT/nvim"
mv "$tmp/nvim-linux-x86_64" "$OPT/nvim"
rm -rf "$tmp"
ln -sf "$OPT/nvim/bin/nvim" "$BIN/nvim"
"$BIN/nvim" --version | head -1

# --- tree-sitter CLI (nvim-treesitter lo usa para compilar parsers) -----------
say "tree-sitter CLI"
curl -fsSL https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-x64.gz | gunzip > "$BIN/tree-sitter"
chmod +x "$BIN/tree-sitter"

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
"$BIN/nvim" --headless "+Lazy! restore" +qa

# --- PATH --------------------------------------------------------------------
if ! grep -qs 'HOME/.local/bin' "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.profile"; then
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
fi

say "Listo"
cat <<EOF
- Abre una terminal nueva (para cargar el PATH) y ejecuta: nvim
- La primera vez, Mason descargará los LSP y formateadores (tarda unos minutos).
- Pon "JetBrainsMono Nerd Font" como fuente de tu terminal para ver los iconos.
$($WITH_LATEX || echo "- LaTeX no se ha instalado. Si lo necesitas: ./install.sh --latex")
EOF
