#!/bin/bash
# Sets up a fresh Mac with the dev environment described in README.md.
# Safe to re-run: every step skips what is already installed.
# Run it from Terminal (it asks for your password a few times):
#   bash setup.sh
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

# 0. App Store sign-in, up front, so the rest can run without you.
#    macOS has no command-line App Store sign-in, so this opens the App Store app for you.
step "App Store sign-in (for Xcode, Flycut, Magnet, Bitwarden)"
if [ -t 0 ]; then
  open -a "App Store"
  echo "In the App Store window, sign in with the Apple ID that bought Magnet"
  echo "(menu: Store > Sign In). Skip this if you are already signed in."
  read -r -p "Press Enter when you're signed in... " _
fi

# 1. Homebrew (also installs Apple's Command Line Tools: git, compilers)
step "Homebrew"
if [ ! -x /opt/homebrew/bin/brew ]; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

# 2. Apps and CLIs from the Brewfile (iTerm2, Docker Desktop, Postman, .NET, gh, az, App Store apps)
#    An App Store app that can't install (not signed in, not bought) shouldn't stop the rest.
step "Brewfile"
if ! brew bundle --file="$HERE/Brewfile"; then
  echo "Some Brewfile entries failed (see above). Continuing; re-run this script to retry them."
  BUNDLE_FAILED=1
fi

# 3. Xcode: use it as the developer directory, accept the license, install first-launch parts
step "Xcode setup"
if [ -d /Applications/Xcode.app ]; then
  sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
  sudo xcodebuild -license accept
  xcodebuild -checkFirstLaunchStatus || sudo xcodebuild -runFirstLaunch
else
  echo "Xcode not found; skipped. Re-run this script after it installs."
fi

# 4. Oh My Zsh and plugins
step "Oh My Zsh"
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi
P="$HOME/.oh-my-zsh/custom/plugins"
clone() { [ -d "$P/$2" ] || git clone --depth 1 -q "$1" "$P/$2"; }
clone https://github.com/zsh-users/zsh-autosuggestions zsh-autosuggestions
clone https://github.com/marlonrichert/zsh-autocomplete zsh-autocomplete
clone https://github.com/zdharma-continuum/fast-syntax-highlighting fast-syntax-highlighting
# zsh-autocomplete downloads this on the first prompt otherwise (and prints git output once)
ZASYNC="$HOME/.cache/zsh/zasync"
[ -d "$ZASYNC/.git" ] || git clone --depth 1 -q https://github.com/marlonrichert/zasync.git "$ZASYNC"

# 5. nvm + Node 24 + pnpm/yarn via corepack
step "nvm and Node 24"
export NVM_DIR="$HOME/.nvm"
if [ ! -s "$NVM_DIR/nvm.sh" ]; then
  NVM_TAG="$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/nvm-sh/nvm/releases/latest)"
  NVM_TAG="${NVM_TAG##*/}"
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_TAG/install.sh" | PROFILE=/dev/null bash
fi
set +eu  # nvm's script is not written for strict mode
. "$NVM_DIR/nvm.sh"
nvm install 24 && nvm alias default 24 && corepack enable || { echo "nvm/Node setup failed"; exit 1; }
set -eu

# 6. Aspire CLI
step "Aspire CLI"
[ -x "$HOME/.aspire/bin/aspire" ] || curl -fsSL https://aspire.dev/install.sh | bash

# 7. Postman CLI
step "Postman CLI"
[ -x "$HOME/.local/bin/postman" ] || curl -fsSL https://dl-cli.pstmn.io/install/unix.sh | sh

# 8. Chrome extensions from chrome-extensions.txt
#    Chrome's "external extensions" mechanism: one small file per extension ID. Chrome fetches
#    each from the Web Store and asks you to enable it the next time it starts.
step "Chrome extensions"
EXT_DIR="$HOME/Library/Application Support/Google/Chrome/External Extensions"
mkdir -p "$EXT_DIR"
while read -r id _; do
  case "$id" in ''|\#*) continue ;; esac
  printf '{ "external_update_url": "https://clients2.google.com/service/update2/crx" }\n' > "$EXT_DIR/$id.json"
  echo "Registered $id"
done < "$HERE/chrome-extensions.txt"

# 9. Shell config, last, so it replaces anything the installers above appended
step "Shell config (~/.zshrc, ~/.zprofile)"
STAMP="$(date +%Y%m%d-%H%M%S)"
for f in zshrc zprofile; do
  if [ -f "$HOME/.$f" ] && ! cmp -s "$HERE/dotfiles/$f" "$HOME/.$f"; then
    cp "$HOME/.$f" "$HOME/.$f.backup-$STAMP"
    echo "Backed up ~/.$f to ~/.$f.backup-$STAMP"
  fi
  cp "$HERE/dotfiles/$f" "$HOME/.$f"
done

step "Done"
cat <<'EOF'
Still to do by hand:
  - Open Docker Desktop once and accept its terms (Aspire and Testcontainers need it running).
  - Restart Chrome and click "Enable" on each new extension it shows.
  - Sign in:  gh auth login   and   az login
  - Open a new terminal (or iTerm2) to load the new shell config.
EOF
if [ -n "${BUNDLE_FAILED:-}" ]; then
  echo
  echo "Note: some Brewfile entries failed. For App Store apps, check you're signed in"
  echo "with the Apple ID that owns them, then run this script again."
fi
