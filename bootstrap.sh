#!/bin/bash
# First command on a wiped Mac. Installs Homebrew (which brings git), signs you in to GitHub,
# clones this private repo and runs setup.sh. Start it with:
#   /bin/bash -c "$(curl -fsSL https://gist.githubusercontent.com/johadahl/69cb7648a3439764b2d1aa529f0fb2dc/raw/bootstrap.sh)"
# Any options are passed on to setup.sh, e.g. ... -- --stacks go,java
set -euo pipefail

REPO="johadahl/mac-devex-setup"
DEST="$HOME/Developer/mac-devex-setup"

echo "==> Your Mac password (asked once, kept valid for the whole setup)"
sudo -v
( while true; do sudo -n true; sleep 45; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &

echo "==> Homebrew (and Apple's Command Line Tools: git, compilers)"
if [ ! -x /opt/homebrew/bin/brew ]; then
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

echo "==> GitHub CLI and sign-in (opens your browser once)"
command -v gh >/dev/null || brew install gh
gh auth status --hostname github.com >/dev/null 2>&1 \
  || gh auth login --hostname github.com --git-protocol https --web
gh auth setup-git --hostname github.com   # lets plain `git` use the same sign-in

echo "==> Getting the setup repo into $DEST"
if [ -d "$DEST/.git" ]; then
  git -C "$DEST" pull --ff-only
else
  mkdir -p "$(dirname "$DEST")"
  gh repo clone "$REPO" "$DEST"
fi

exec /bin/bash "$DEST/setup.sh" "$@"
