#!/bin/bash
# Sets up a Mac with the dev environment described in README.md.
# On a wiped Mac, start with bootstrap.sh instead; it installs Homebrew and git, then runs this.
#
# Usage: setup.sh [--stacks java,kotlin,dotnet,go|none] [--clouds aws,gcp,azure|none]
#                 [--xcode | --no-xcode] [--choose] [--check]
#   --stacks   which language stacks to install (Python and Node are always installed)
#   --clouds   which cloud CLIs to install
#   --xcode    also install Xcode (~12 GB, from the App Store)
#   --choose   ask again, instead of reusing the choices saved from the last run
#   --check    only print what is installed and working, change nothing
# Safe to re-run: each step skips what is already there.
# Written for macOS's built-in bash 3.2.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
CONF_DIR="$HOME/.config/mac-devex-setup"
CHOICES_FILE="$CONF_DIR/choices"
GIT_NAME="Johan Dahl"
GIT_EMAIL="38153809+johadahl@users.noreply.github.com"   # GitHub noreply address
NODE_DEFAULT=26        # current Node LTS
NODE_EXTRA="24"        # also installed: the previous LTS, which many repos still pin
XCODE_ID=497799835

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!   %s\033[0m\n' "$*"; }
has()   { case " $STACKS " in *" $1 "*) return 0 ;; esac; return 1; }
cloud() { case " $CLOUDS " in *" $1 "*) return 0 ;; esac; return 1; }
list()  { local v; v="$(echo "$1" | tr ',' ' ')"; [ "$v" = none ] && v=""; echo "$v"; }

# ---------------------------------------------------------------- choices
STACKS=""; CLOUDS=""; XCODE=""; CHOOSE=0; CHECK_ONLY=0; STACKS_GIVEN=0; CLOUDS_GIVEN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --stacks)   STACKS="$(list "${2:-}")"; STACKS_GIVEN=1; shift ;;
    --stacks=*) STACKS="$(list "${1#*=}")"; STACKS_GIVEN=1 ;;
    --clouds)   CLOUDS="$(list "${2:-}")"; CLOUDS_GIVEN=1; shift ;;
    --clouds=*) CLOUDS="$(list "${1#*=}")"; CLOUDS_GIVEN=1 ;;
    --xcode)    XCODE=1 ;;
    --no-xcode) XCODE=0 ;;
    --choose)   CHOOSE=1 ;;
    --check)    CHECK_ONLY=1 ;;
    -h|--help)  sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)"; exit 1 ;;
  esac
  shift
done

mkdir -p "$CONF_DIR"
SAVED_STACKS=""; SAVED_CLOUDS=""; SAVED_XCODE=""
# shellcheck disable=SC1090
[ -f "$CHOICES_FILE" ] && . "$CHOICES_FILE"

choose() {
  local ans n
  echo
  echo "Python and Node/TypeScript are always installed. What else will you work with?"
  echo "  1) Java    (Temurin JDK 25, Maven, Gradle, IntelliJ IDEA)"
  echo "  2) Kotlin  (Kotlin compiler; also installs the Java stack)"
  echo "  3) .NET    (SDKs 10 and 8, Aspire CLI)"
  echo "  4) Go      (Go, gopls, golangci-lint)"
  echo "  5) Xcode   (iOS/macOS apps; ~12 GB from the App Store)"
  read -r -p "Numbers separated by spaces, or Enter for none: " ans
  STACKS=""; XCODE=0
  for n in $ans; do
    case "$n" in
      1) STACKS="$STACKS java" ;; 2) STACKS="$STACKS kotlin" ;; 3) STACKS="$STACKS dotnet" ;;
      4) STACKS="$STACKS go" ;;   5) XCODE=1 ;; *) warn "Ignoring '$n'" ;;
    esac
  done
  echo
  echo "Which cloud CLIs do you want?"
  echo "  1) AWS     (aws)"
  echo "  2) Google  (gcloud, gsutil, bq)"
  echo "  3) Azure   (az)"
  read -r -p "Numbers separated by spaces, or Enter for none: " ans
  CLOUDS=""
  for n in $ans; do
    case "$n" in
      1) CLOUDS="$CLOUDS aws" ;; 2) CLOUDS="$CLOUDS gcp" ;; 3) CLOUDS="$CLOUDS azure" ;; *) warn "Ignoring '$n'" ;;
    esac
  done
}

if [ "$CHECK_ONLY" = 0 ] && [ "$CHOOSE" = 0 ] && [ "$STACKS_GIVEN$CLOUDS_GIVEN" = 00 ] && [ -z "$XCODE" ] && [ -f "$CHOICES_FILE" ]; then
  echo "Using your saved choices (--choose to change them)."
elif [ "$CHECK_ONLY" = 0 ] && [ "$STACKS_GIVEN$CLOUDS_GIVEN" = 00 ] && [ -z "$XCODE" ] && [ -t 0 ]; then
  choose; STACKS_GIVEN=1; CLOUDS_GIVEN=1
fi
# Anything not given on the command line or in the menu comes from the saved choices.
[ "$STACKS_GIVEN" = 1 ] || STACKS="$SAVED_STACKS"
[ "$CLOUDS_GIVEN" = 1 ] || CLOUDS="$SAVED_CLOUDS"
[ -n "$XCODE" ] || XCODE="${SAVED_XCODE:-0}"
has kotlin && ! has java && STACKS="java $STACKS"   # Kotlin needs a JDK
for s in $STACKS; do [ -d "$HERE/stacks/$s" ] || { echo "Unknown stack: $s"; exit 1; }; done
for c in $CLOUDS; do [ -d "$HERE/clouds/$c" ] || { echo "Unknown cloud: $c"; exit 1; }; done
STACKS="$(echo $STACKS)"; CLOUDS="$(echo $CLOUDS)"   # normalise spaces
echo "Stacks: python node ${STACKS:-} | Clouds: ${CLOUDS:-none} | Xcode: $([ "$XCODE" = 1 ] && echo yes || echo no)"
[ "$CHECK_ONLY" = 1 ] || printf 'SAVED_STACKS="%s"\nSAVED_CLOUDS="%s"\nSAVED_XCODE="%s"\n' "$STACKS" "$CLOUDS" "$XCODE" > "$CHOICES_FILE"

# Make tools from earlier runs (or earlier steps) findable in this script.
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
export PATH="$HOME/.local/bin:$HOME/.aspire/bin:$HOME/.dotnet/tools:$HOME/go/bin:$PATH"
export NVM_DIR="$HOME/.nvm"
load_nvm() { set +eu; [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"; set -eu; }

# ---------------------------------------------------------------- final check
check() {
  local fails=0
  ok()  { printf '  \033[32m✓\033[0m %-24s %s\n' "$1" "$2"; }
  bad() { printf '  \033[31m✗\033[0m %-24s %s\n' "$1" "$2"; fails=$((fails + 1)); }
  cmd() { # label, command to print a version
    # Capture everything first: cutting the pipe short (| head) would make the command "fail".
    local out; if out="$(eval "$2" 2>/dev/null)" && [ -n "$out" ]; then ok "$1" "$(printf '%s\n' "$out" | sed -n 1p)"; else bad "$1" "not working"; fi; }
  app() { if [ -d "/Applications/$1.app" ]; then ok "$1" "installed"; else bad "$1" "missing"; fi; }

  load_nvm
  echo; echo "Base"
  cmd Homebrew "brew --version"; cmd git "git --version"; cmd "GitHub CLI" "gh --version"
  cmd Python "python3 --version"; cmd uv "uv --version"
  cmd Node "node --version"; cmd pnpm "pnpm --version"; cmd yarn "yarn --version"
  cmd Docker "docker --version"; cmd "Docker engine" "docker info --format 'running {{.ServerVersion}}'"
  cmd "VS Code (code)" "code --version"; cmd "Postman CLI" "postman --version"; cmd "Claude Code" "claude --version"
  for a in iTerm Docker Postman "Visual Studio Code" "Google Chrome" Flycut Bitwarden Claude Magnet; do app "$a"; done
  if [ -d "$HOME/.oh-my-zsh/custom/plugins/zsh-autocomplete" ]; then ok "Oh My Zsh + plugins" "installed"; else bad "Oh My Zsh + plugins" "missing"; fi
  local startup; startup="$(cd "$HOME" && TERM=xterm-256color script -q /dev/null zsh -il -c exit 2>&1 | tr -d '\r\004\010' | sed 's/\^D//g' || true)"   # `script` echoes ^D on exit
  if [ -z "$startup" ]; then ok "zsh startup" "no messages"; else bad "zsh startup" "prints: $(echo "$startup" | head -1)"; fi
  if gh auth status >/dev/null 2>&1; then ok "GitHub login" "signed in"; else bad "GitHub login" "run: gh auth login"; fi

  if [ -n "$CLOUDS" ]; then echo; echo "Cloud CLIs"; fi
  if cloud aws; then
    cmd "AWS CLI" "aws --version"
    if aws sts get-caller-identity >/dev/null 2>&1; then ok "AWS login" "signed in"
    else printf '  · %-24s %s\n' "AWS login" "not set up yet: aws configure sso (needs your org's SSO URL)"; fi
  fi
  if cloud gcp; then
    cmd "Google Cloud CLI" "gcloud --version"
    if [ -n "$(gcloud auth list --filter=status:ACTIVE --format='value(account)' 2>/dev/null)" ]; then ok "Google Cloud login" "signed in"
    else bad "Google Cloud login" "run: gcloud auth login"; fi
  fi
  if cloud azure; then
    cmd "Azure CLI" "az version -o tsv --query '\"azure-cli\"'"
    if az account show >/dev/null 2>&1; then ok "Azure login" "signed in"; else bad "Azure login" "run: az login"; fi
  fi

  if has java; then echo; echo "Java"
    cmd JDK "java -version 2>&1"; cmd Maven "mvn -v"; cmd Gradle "gradle --version | grep Gradle"; app "IntelliJ IDEA"; fi
  if has kotlin; then echo; echo "Kotlin"; cmd Kotlin "kotlin -version 2>&1"; fi
  if has dotnet; then echo; echo ".NET"
    cmd ".NET SDKs" "dotnet --list-sdks | cut -d' ' -f1 | tr '\n' ' '"; cmd "Aspire CLI" "aspire --version"; fi
  if has go; then echo; echo "Go"
    cmd Go "go version"; cmd gopls "gopls version"; cmd golangci-lint "golangci-lint --version"; fi
  if [ "$XCODE" = 1 ]; then echo; echo "Xcode"
    cmd Xcode "xcodebuild -version"
    if xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1; then ok "Xcode first launch" "done"; else bad "Xcode first launch" "not done"; fi; fi

  echo
  if [ "$fails" = 0 ]; then echo "Everything is ready."; else echo "$fails item(s) need attention (✗ above)."; fi
  return 0
}

if [ "$CHECK_ONLY" = 1 ]; then check; exit 0; fi

# ---------------------------------------------------------------- 1. everything that needs you, up front
step "Your Mac password (asked once, kept valid for the whole setup)"
sudo -v
( while true; do sudo -n true; sleep 45; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &

if [ -t 0 ] && { [ "$XCODE" = 1 ] || [ ! -d /Applications/Magnet.app ]; }; then
  step "App Store sign-in (for Magnet$([ "$XCODE" = 1 ] && echo ' and Xcode'))"
  open -a "App Store"
  echo "macOS has no command-line App Store sign-in. In the App Store window, sign in with"
  echo "the Apple ID that bought Magnet (Store > Sign In); skip if you're already signed in."
  read -r -p "Press Enter to continue... " _
fi

# From here on, no more questions until the browser sign-ins at the end. Log everything.
LOG="$CONF_DIR/setup-$(date +%Y%m%d-%H%M%S).log"
exec 3>&1 4>&2                          # the real terminal, for interactive sign-ins later
exec > >(tee -a "$LOG") 2>&1
echo "Log: $LOG"

# ---------------------------------------------------------------- 2. foundations
step "Rosetta (for the occasional Intel-only tool)"
if /usr/bin/pgrep -q oahd; then echo "already installed"; else sudo softwareupdate --install-rosetta --agree-to-license; fi

step "Homebrew (and Apple's Command Line Tools: git, compilers)"
if [ ! -x /opt/homebrew/bin/brew ]; then
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
export HOMEBREW_NO_ENV_HINTS=1
command -v mas >/dev/null || brew install mas

# ---------------------------------------------------------------- 3. long downloads, in the background
XCODE_PID=""
if [ "$XCODE" = 1 ] && [ ! -d /Applications/Xcode.app ]; then
  step "Xcode: downloading in the background (log: $CONF_DIR/xcode.log)"
  mas install "$XCODE_ID" > "$CONF_DIR/xcode.log" 2>&1 & XCODE_PID=$!
fi

step "Apps and CLIs: installing in the background (log: $CONF_DIR/brew-bundle.log)"
BUNDLE="$CONF_DIR/Brewfile.combined"
{ cat "$HERE/Brewfile"
  for s in $STACKS; do echo; cat "$HERE/stacks/$s/Brewfile"; done
  for c in $CLOUDS; do echo; cat "$HERE/clouds/$c/Brewfile"; done; } > "$BUNDLE"
brew bundle --file="$BUNDLE" > "$CONF_DIR/brew-bundle.log" 2>&1 & BUNDLE_PID=$!

# ---------------------------------------------------------------- 4. meanwhile: everything that only needs git
step "Oh My Zsh and plugins"
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi
P="$HOME/.oh-my-zsh/custom/plugins"
clone() { [ -d "$2/.git" ] || git clone --depth 1 -q "$1" "$2"; }
clone https://github.com/zsh-users/zsh-autosuggestions "$P/zsh-autosuggestions"
clone https://github.com/marlonrichert/zsh-autocomplete "$P/zsh-autocomplete"
clone https://github.com/zdharma-continuum/fast-syntax-highlighting "$P/fast-syntax-highlighting"
# zsh-autocomplete otherwise downloads this on the first prompt (and prints git output once)
clone https://github.com/marlonrichert/zasync.git "$HOME/.cache/zsh/zasync"

step "nvm, Node $NODE_DEFAULT (default) and $NODE_EXTRA, pnpm/yarn via corepack"
if [ ! -s "$NVM_DIR/nvm.sh" ]; then
  NVM_TAG="$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/nvm-sh/nvm/releases/latest)"
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_TAG##*/}/install.sh" | PROFILE=/dev/null bash
fi
load_nvm
set +eu   # nvm is not written for strict mode
for v in $NODE_EXTRA $NODE_DEFAULT; do
  nvm install "$v" >/dev/null || { warn "Node $v failed"; continue; }
  # Node 25+ no longer ships corepack; install it where it's missing.
  command -v corepack >/dev/null || npm install -g corepack >/dev/null
  corepack enable
  echo "Node $(node --version): pnpm/yarn via corepack ready"
done
nvm alias default "$NODE_DEFAULT" >/dev/null
nvm use default >/dev/null
set -eu

step "Postman CLI"
[ -x "$HOME/.local/bin/postman" ] || curl -fsSL https://dl-cli.pstmn.io/install/unix.sh | sh

if has dotnet; then
  step "Aspire CLI"
  [ -x "$HOME/.aspire/bin/aspire" ] || curl -fsSL https://aspire.dev/install.sh | bash
fi

step "Chrome extensions (from chrome-extensions.txt)"
EXT_DIR="$HOME/Library/Application Support/Google/Chrome/External Extensions"
mkdir -p "$EXT_DIR"
while read -r id _; do
  case "$id" in ''|\#*) continue ;; esac
  printf '{ "external_update_url": "https://clients2.google.com/service/update2/crx" }\n' > "$EXT_DIR/$id.json"
  echo "registered $id"
done < "$HERE/chrome-extensions.txt"

step "Git identity"
[ -n "$(git config --global user.name || true)" ]  || git config --global user.name "$GIT_NAME"
[ -n "$(git config --global user.email || true)" ] || git config --global user.email "$GIT_EMAIL"
[ -n "$(git config --global init.defaultBranch || true)" ] || git config --global init.defaultBranch main
echo "$(git config --global user.name) <$(git config --global user.email)>"

step "Shell config (~/.zshrc, ~/.zprofile)"
STAMP="$(date +%Y%m%d-%H%M%S)"
for f in zshrc zprofile; do
  if [ -f "$HOME/.$f" ] && ! cmp -s "$HERE/dotfiles/$f" "$HOME/.$f"; then
    cp "$HOME/.$f" "$HOME/.$f.backup-$STAMP"; echo "backed up ~/.$f to ~/.$f.backup-$STAMP"
  fi
  cp "$HERE/dotfiles/$f" "$HOME/.$f"
done

# ---------------------------------------------------------------- 5. wait for the apps, then what needs them
step "Waiting for apps and CLIs to finish installing"
BUNDLE_FAILED=0
if wait "$BUNDLE_PID"; then echo "done"; else
  BUNDLE_FAILED=1; warn "Some Brewfile entries failed; last lines of $CONF_DIR/brew-bundle.log:"
  tail -15 "$CONF_DIR/brew-bundle.log"
fi
# Homebrew may have just installed the installer scripts' targets onto a new PATH.
eval "$(/opt/homebrew/bin/brew shellenv)"; hash -r

install_vscode_exts() { # file with one extension id per line
  [ -f "$1" ] || return 0
  while read -r id _; do
    case "$id" in ''|\#*) continue ;; esac
    if code --install-extension "$id" >/dev/null 2>&1; then echo "$id"; else warn "$id failed"; fi
  done < "$1"
}
if command -v code >/dev/null; then
  step "VS Code extensions"
  install_vscode_exts "$HERE/vscode-extensions.txt"
  for s in $STACKS; do install_vscode_exts "$HERE/stacks/$s/vscode-extensions.txt"; done
fi

if [ -d /Applications/Docker.app ] && ! docker info >/dev/null 2>&1; then
  step "Docker: accepting its license and starting it"
  sudo /Applications/Docker.app/Contents/MacOS/install --accept-license --user "$USER" >/dev/null 2>&1 \
    || warn "Couldn't accept Docker's license automatically; accept it in the Docker window."
  open -a Docker
  for _ in $(seq 1 60); do docker info >/dev/null 2>&1 && break; sleep 3; done
  docker info >/dev/null 2>&1 && echo "Docker engine is running" || warn "Docker isn't up yet; check its window."
fi

# ---------------------------------------------------------------- 6. Xcode, once downloaded
if [ "$XCODE" = 1 ]; then
  if [ -n "$XCODE_PID" ]; then
    step "Waiting for the Xcode download to finish (this is usually the slowest part)"
    wait "$XCODE_PID" || warn "Xcode install failed; see $CONF_DIR/xcode.log (signed in to the App Store?)"
  fi
  if [ -d /Applications/Xcode.app ]; then
    step "Xcode: select it, accept its license, install first-launch components"
    sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
    sudo xcodebuild -license accept
    xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1 || sudo xcodebuild -runFirstLaunch
  fi
fi

# ---------------------------------------------------------------- 7. browser sign-ins (back on the real terminal)
if [ -t 0 ]; then
  if ! gh auth status >/dev/null 2>&1; then
    step "GitHub sign-in (opens your browser)"
    gh auth login --hostname github.com --git-protocol https --web >&3 2>&4 || warn "GitHub sign-in skipped"
  fi
  if cloud gcp && command -v gcloud >/dev/null && [ -z "$(gcloud auth list --filter=status:ACTIVE --format='value(account)' 2>/dev/null)" ]; then
    step "Google Cloud sign-in (opens your browser)"
    gcloud auth login >&3 2>&4 || warn "Google Cloud sign-in skipped"
  fi
  if cloud azure && command -v az >/dev/null && ! az account show >/dev/null 2>&1; then
    step "Azure sign-in (opens your browser)"
    az login >&3 2>&4 || warn "Azure sign-in skipped"
  fi
  # AWS sign-in needs your organisation's SSO start URL, so it's left to you: aws configure sso
fi

# ---------------------------------------------------------------- 8. report
step "Check"
check
cat <<'EOF'

Left for you:
  - Restart Chrome and click "Enable" on each new extension it shows.
  - Open a new terminal (or iTerm2) to load the new shell config.
Re-run any time: ./setup.sh   (only check: ./setup.sh --check, change stacks: ./setup.sh --choose)
EOF
[ "$BUNDLE_FAILED" = 0 ] || echo "Some apps failed to install (see above); for App Store apps, check the Apple ID, then re-run."
