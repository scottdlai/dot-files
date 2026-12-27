#!/bin/bash
# Set up a new Mac from this repo. Safe to re-run: finished work is skipped, and
# files in the way of a symlink are moved to <file>.backup-<timestamp>.
#
#   ./setup.sh               run every step
#   ./setup.sh links nvim    run only these steps
#   ./setup.sh --help        list the steps
#
# Runs on the bash 3.2 that ships with macOS.

STEPS="homebrew packages links shell node languages nvim agents"

NODE_VERSION="${NODE_VERSION:-24}" # pi needs 22.19 or newer
PYTHON_VERSION="${PYTHON_VERSION:-3.11}"
RUBY_VERSION="${RUBY_VERSION:-3.3.6}"
NVM_VERSION="${NVM_VERSION:-v0.42.0}"

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

# Same locations as config/zsh/.zshenv and .zprofile
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"
export NVM_DIR="$XDG_DATA_HOME/nvm"
export PYENV_ROOT="$XDG_STATE_HOME/.pyenv"
export RBENV_ROOT="$XDG_DATA_HOME/rbenv"
# ~/.local/bin is here so the installers below see it and leave the zsh files alone
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"

info() { printf '    %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

# link <path in repo> <destination>
link() {
  local src="$DOTFILES/$1" dest="$2"
  [ -e "$src" ] || die "$src does not exist"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    return 0
  fi
  mkdir -p "$(dirname "$dest")"
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    mv "$dest" "$dest.backup-$TIMESTAMP"
    info "moved $dest to $dest.backup-$TIMESTAMP"
  fi
  ln -s "$src" "$dest"
  info "linked $dest"
}

# clone <url> <destination> [git clone options]
clone() {
  local url="$1" dest="$2"
  shift 2
  [ -d "$dest" ] || git clone --quiet "$@" "$url" "$dest"
}

# run_installer <url> <shell>: download fully first, so a dropped connection can't run half a script
run_installer() {
  local file
  file="$(mktemp)"
  curl -fsSL "$1" -o "$file"
  "$2" "$file"
  rm -f "$file"
}

use_node() {
  [ -s "$NVM_DIR/nvm.sh" ] || die "nvm is missing, run: ./setup.sh node"
  # nvm is not written for set -e
  set +e
  . "$NVM_DIR/nvm.sh" --no-use
  nvm use --silent default
  local status=$?
  set -e
  [ "$status" -eq 0 ] || die "no default node version, run: ./setup.sh node"
}

step_homebrew() {
  # Also installs the Xcode command line tools. Asks for your password.
  command -v brew >/dev/null || run_installer https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh /bin/bash
}

step_packages() {
  brew bundle install --no-upgrade --file="$DOTFILES/Brewfile"
}

step_links() {
  local dir file
  for dir in aerospace fd ghostty nvim tmux zsh; do
    link "config/$dir" "$XDG_CONFIG_HOME/$dir"
  done
  link config/zsh/.zshenv "$HOME/.zshenv"
  link .gitconfig "$XDG_CONFIG_HOME/git/config"
  if [ -e "$HOME/.gitconfig" ]; then
    info "note: ~/.gitconfig exists and overrides the linked git config"
  fi

  for file in settings.json keybindings.json; do
    link "vscode/$file" "$HOME/Library/Application Support/Code/User/$file"
  done

  for file in AGENTS.md btw.json keybindings.json pi-prefix.json settings.json; do
    link "config/pi/$file" "$HOME/.pi/agent/$file"
  done
  for file in "$DOTFILES"/config/pi/extensions/*.ts; do
    file="$(basename "$file")"
    link "config/pi/extensions/$file" "$HOME/.pi/agent/extensions/$file"
  done
  link config/pi/automode.json "$HOME/.pi/agent/extensions/pi-automode/config.json"

  # Retire only the old links installed by this repo, not user-managed files.
  local extensions="$HOME/.pi/agent/extensions"
  if [ -L "$extensions/permissions.ts" ] &&
     [ "$(readlink "$extensions/permissions.ts")" = "$DOTFILES/config/pi/extensions/permissions.ts" ]; then
    rm "$extensions/permissions.ts"
  fi
  if [ -L "$extensions/pi-permission-system/config.json" ] &&
     [ "$(readlink "$extensions/pi-permission-system/config.json")" = "$DOTFILES/config/pi/permissions.json" ]; then
    rm "$extensions/pi-permission-system/config.json"
  fi
  link config/pi/pi-lens.json "$HOME/.pi-lens/config.json"
  link config/pi/pi-editor "$HOME/.local/bin/pi-editor"
}

step_shell() {
  # History files are not written if their directory is missing
  mkdir -p "$XDG_STATE_HOME/zsh" "$XDG_STATE_HOME/node" "$XDG_STATE_HOME/python" "$XDG_STATE_HOME/vim-undodir"
  clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$XDG_DATA_HOME/zsh/plugins/zsh-syntax-highlighting"
  clone https://github.com/tmux-plugins/tmux-resurrect.git "$XDG_DATA_HOME/tmux/plugins/tmux-resurrect" --recurse-submodules
}

step_node() {
  # Cloned rather than installed, because nvm's installer edits .zshrc
  clone https://github.com/nvm-sh/nvm.git "$NVM_DIR" --branch "$NVM_VERSION" -c advice.detachedHead=false
  set +e
  . "$NVM_DIR/nvm.sh" --no-use
  if [ "$(nvm version default)" = "N/A" ]; then
    nvm install "$NODE_VERSION" && nvm alias default "$NODE_VERSION"
  fi
  set -e
  use_node
  # tree-sitter-cli builds the nvim-treesitter parsers
  npm install --global neovim tree-sitter-cli
}

step_languages() {
  pyenv install --skip-existing "$PYTHON_VERSION"
  [ -f "$PYENV_ROOT/version" ] || pyenv global "$PYTHON_VERSION"
  rbenv install --skip-existing "$RUBY_VERSION"
  [ -f "$RBENV_ROOT/version" ] || rbenv global "$RUBY_VERSION"
}

step_nvim() {
  use_node
  local plug="$XDG_DATA_HOME/nvim/site/autoload/plug.vim"
  [ -f "$plug" ] || curl -fsSL --create-dirs -o "$plug" https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim

  # The config requires its plugins, so load only the plugin list to install them
  local list
  list="$(mktemp)"
  sed "/vim.call('plug#end')/q" "$DOTFILES/config/nvim/init.lua" > "$list"
  nvim --headless -u "$list" +'PlugInstall --sync' +qa
  rm -f "$list"
  printf '\n'

  nvim --headless +"lua
    local ok = require('nvim-treesitter').install({
      'c', 'cpp', 'css', 'csv', 'html', 'javascript', 'json', 'python', 'svelte', 'tsv', 'typescript',
    }):wait(600000)
    vim.cmd(ok and 'qa' or 'cquit')"
  printf '\n'

  local tool missing=""
  for tool in lua-language-server typescript-language-server basedpyright prettierd black; do
    [ -e "$XDG_DATA_HOME/nvim/mason/bin/$tool" ] || missing="$missing $tool"
  done
  if [ -n "$missing" ]; then
    nvim --headless +"MasonInstall$missing" +qa
    printf '\n'
  fi
}

step_agents() {
  use_node
  command -v claude >/dev/null || run_installer https://claude.ai/install.sh /bin/bash
  command -v codex >/dev/null || CODEX_NON_INTERACTIVE=1 run_installer https://chatgpt.com/codex/install.sh /bin/sh
  if ! command -v pi >/dev/null; then
    info "pi asks before installing: press enter"
    # The pipe stops the installer from offering to start pi
    run_installer https://pi.dev/install.sh /bin/sh | cat
  fi
  pi update --extensions
}

main() {
  local step status failed="" selected="$*"

  case "${1:-}" in
    -h | --help)
      sed -n '2,/^$/s/^# \{0,1\}//p' "$0"
      printf 'Steps: %s\n' "$STEPS"
      exit 0
      ;;
  esac
  for step in $selected; do
    case " $STEPS " in
      *" $step "*) ;;
      *) die "unknown step '$step' (steps: $STEPS)" ;;
    esac
  done

  [ "$(uname -sm)" = "Darwin arm64" ] || die "this setup is for Apple silicon Macs"
  [ "$(id -u)" -ne 0 ] || die "run this as yourself, not with sudo"

  for step in ${selected:-$STEPS}; do
    printf '\n==> %s\n' "$step"
    # A subshell per step, so one failure doesn't stop the rest
    (set -eo pipefail; "step_$step")
    status=$?
    if [ "$status" -ne 0 ]; then
      printf 'step %s failed (exit %s)\n' "$step" "$status" >&2
      failed="$failed $step"
    fi
  done

  if [ -n "$failed" ]; then
    printf '\nThese steps failed. Fix the errors above, then run: ./setup.sh%s\n' "$failed" >&2
    exit 1
  fi
  printf '\nDone. Open a new terminal to load the zsh config.\n'
}

main "$@"
