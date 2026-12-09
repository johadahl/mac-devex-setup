# Make your own Mac setup script with Claude

Paste everything below the line into Claude Code, run from an empty folder
(for example `~/Developer/mac-setup`). Claude interviews you about what you like, then builds
and tests a repo like this one, tailored to you. You need Claude Code with terminal access on a
Mac; nothing else has to be installed first.

---

I want a reproducible setup for my Mac: a small personal Git repo that takes a freshly wiped Mac to my
ready-to-work developer environment with one command and as little babysitting as possible.
Help me build it, tailored to my preferences. Work in this folder.

A working example to borrow structure from (not its choices):
https://github.com/johadahl/mac-devex-setup

## 1. Interview me first

Before writing anything, ask me, a few questions at a time (use multiple-choice questions where
it helps, and suggest sensible defaults I can just accept):

- **Terminal and shell:** which terminal app; zsh with Oh My Zsh or something else; which plugins
  (for example zsh-autosuggestions, zsh-autocomplete, fast-syntax-highlighting); theme.
- **Always-installed languages:** which ones I use on every machine (for example Python, Node).
  Version managers I prefer (for example nvm or fnm for Node, uv or pyenv for Python).
- **Optional stacks:** languages and frameworks I use only sometimes (for example Java, Kotlin,
  .NET, Go, Rust, Xcode). These become a menu the script asks at the start.
- **Cloud CLIs:** which ones, if any (AWS, Google Cloud, Azure). A separate menu.
- **Apps:** editor, browser, containers (Docker Desktop, OrbStack, Colima), API tools,
  password manager, clipboard and window tools, anything else. Which ones I bought in the Mac App Store.
- **AI coding agents:** which agent harness(es) I use, as a multiple-choice question (pick any):
  Claude Code, OpenAI Codex, Gemini CLI, GitHub Copilot CLI, Cursor, others, or none. For each,
  whether I want the CLI, the desktop app, or both (for example the Claude desktop app plus
  Claude Code).
- **Browser extensions** and **editor extensions** I always want.
- **Git:** my name and the email for commits (suggest GitHub's noreply address), and whether I
  push code from this Mac or mostly review and run things locally.
- **Where the repo lives:** private GitHub repo, public repo, or local only.
- **Anything my work requires**, for example Node versions my team's repos pin.

Keep the list lean: ask me before adding anything I didn't mention, and say why it's worth it.

## 2. What to build

A repo with this shape (adapt names to my choices):

| File | Purpose |
|---|---|
| `bootstrap.sh` | First command on a wiped Mac: Homebrew, GitHub CLI sign-in, clone the repo, run `setup.sh` |
| `setup.sh` | Everything else, safe to re-run; flags for re-choosing, non-interactive use and `--check` |
| `Brewfile` | Base CLIs and apps for every Mac |
| `stacks/<name>/Brewfile` (+ editor extensions list) | One folder per optional stack |
| `clouds/<name>/Brewfile` | One folder per cloud CLI |
| `dotfiles/` | My `~/.zshrc`, `~/.zprofile` and similar, copied in with a backup of the old ones |
| `README.md` | One-command start, what I'll be asked for, what gets installed, how to re-run |

### Order things for speed and little intervention

1. **Ask everything up front:** my Mac password once (keep sudo alive with a background
   `sudo -n true` loop), the stack and cloud menus (save the answers so re-runs don't ask), and any
   sign-ins that can't be automated. Then I can walk away.
2. Rosetta, Homebrew (`NONINTERACTIVE=1`), which brings Apple's Command Line Tools and git.
3. **Start the slow downloads in the background:** `brew bundle` on one combined Brewfile
   (base + chosen stacks + chosen clouds) and, if chosen, Xcode via `mas`. Log each to a file.
4. **Meanwhile** do everything that needs only git and curl: Oh My Zsh and plugins, version
   managers and language versions, browser extensions, git identity, dotfiles.
5. Wait for the background jobs, then the steps that need the apps (editor extensions, starting
   Docker, Xcode license and first launch).
6. Browser sign-ins last (GitHub, cloud CLIs), only for what's still signed out.
7. **Finish with a check** that prints ✓/✗ per tool, including "the shell starts with no messages",
   and a short list of anything left for me to do by hand.

### Rules for the scripts

- Run on macOS's built-in **bash 3.2** (no associative arrays, no `${var,,}`, no `mapfile`).
  Use `set -euo pipefail`. Lint with ShellCheck if available (ask before installing it).
- **Idempotent:** every step skips what's already there; re-running is the way to repair.
- Log everything to `~/.config/<name>/`; keep the terminal output short and readable.
- Never put secrets in the repo. Git identity only if not already set.

## 3. Lessons learned (save me the debugging)

These came from building and testing a setup like this on a real Mac. Check each against the
current versions, since tools change:

- **Verify every package name** with `brew info` / `brew search` before using it. Homebrew
  renames and moves things (for example `azure-cli` moved from a formula to a cask; IntelliJ's
  cask is now `intellij-idea`). Verify editor and browser extension IDs in their marketplaces.
- **Apps already in `/Applications`** (from device management or the App Store) make `brew
  bundle` fail. Guard casks in the Brewfile with a Ruby helper:
  `def missing?(app) !File.exist?("/Applications/#{app}.app") end` and
  `cask "iterm2" if missing?("iTerm")`.
- **Install AI coding agent CLIs with Homebrew** (or their official native installer) rather
  than `npm -g`: a global npm package lives inside one nvm Node version and disappears from
  PATH when another version is active. Check current names with `brew search` (for example
  the `claude` and `claude-code` casks; Codex has a `codex` formula and a `codex-app` cask).
  Sign-in happens on first run, so leave it to me and list it in the leftovers.
- **Homebrew downloads in parallel by default** now; no need to tune it.
- **`mas` cannot sign in to the App Store** from the command line. Ask me to sign in to the App
  Store app at the start, only if an App Store app is missing. `mas` installs only apps that
  Apple ID owns.
- **Xcode:** after install, `sudo xcode-select --switch /Applications/Xcode.app`,
  `sudo xcodebuild -license accept`, `sudo xcodebuild -runFirstLaunch`.
- **Docker Desktop** can accept its license unattended:
  `sudo /Applications/Docker.app/Contents/MacOS/install --accept-license --user "$USER"`, then
  `open -a Docker` and wait until `docker info` succeeds (give up after a few minutes).
- **Chrome extensions** install without the Web Store by writing one file per extension to
  `~/Library/Application Support/Google/Chrome/External Extensions/<id>.json` containing
  `{"external_update_url": "https://clients2.google.com/service/update2/crx"}`. Chrome then
  asks me once per extension to enable it.
- **VS Code's `code` command** comes with the Homebrew cask; install extensions with
  `code --install-extension <id>`.
- **Oh My Zsh with zsh-autocomplete and fast-syntax-highlighting, without startup noise:**
  - Source zsh-autocomplete *before* `oh-my-zsh.sh` (it must run before `compinit`), not in `plugins=(...)`.
  - fast-syntax-highlighting must be *last* in `plugins`.
  - fast-syntax-highlighting prints "unhandled ZLE widget" warnings for widgets
    zsh-autocomplete creates later. Fix by pre-declaring them after sourcing zsh-autocomplete:
    `_zac_placeholder() { : }; zle -N menu-search _zac_placeholder; zle -N recent-paths _zac_placeholder`.
  - zsh-autocomplete clones its zasync dependency on the first prompt and prints git output;
    pre-clone it in the script (check its current location in the plugin's source).
  - Test startup noise with a real terminal and TERM set, e.g.
    `script -q /dev/null zsh -il -c exit`; an empty TERM gives false warnings.
- **Installers edit `~/.zshrc`** (nvm, Oh My Zsh, Postman, Aspire and others). Write my known-good
  dotfiles *after* the installers, and add tool folders to PATH only if they exist.
- **nvm slows every shell start.** Use Oh My Zsh's `nvm` plugin with
  `zstyle ':omz:plugins:nvm' lazy yes` (and `lazy-cmd` for pnpm, yarn, corepack).
- **Node 25+ no longer bundles corepack:** `npm i -g corepack`, then `corepack enable`, and set
  `COREPACK_ENABLE_DOWNLOAD_PROMPT=0` or a repo's pinned pnpm/yarn hangs on a prompt.
- **`--check` false failures:** `cmd | head -1` under `pipefail` can fail with SIGPIPE; capture
  the output first, then take the first line.
- **Interactive sign-ins inside a logged script:** if output goes through `exec > >(tee log)`,
  save the real terminal's output first (`exec 3>&1 4>&2`, before the `tee`) and run
  `gh auth login`, `gcloud auth login`, `az login` with `>&3 2>&4`, so their prompts and
  codes show up immediately.
- **A private repo can't be fetched by `curl`** on a wiped Mac. For the one-liner
  `/bin/bash -c "$(curl -fsSL <url>)"`, either put `bootstrap.sh` (no secrets in it) in a secret
  GitHub gist (`gh gist create bootstrap.sh`; the `.../raw/bootstrap.sh` URL without a revision
  always serves the latest) or copy the repo over by hand. `bootstrap.sh` then signs in with
  `gh auth login --web` and `gh auth setup-git`, and clones with `gh repo clone`.
- **AWS SSO** needs the organisation's start URL, so leave `aws configure sso` to me and have
  the check show it as "not configured" rather than failed.

## 4. How to work with me

- Show me the plan (what gets installed, in what order) before building, and wait for my OK.
- It's fine to install and test on this Mac, but ask before anything that changes system settings,
  uses my password, or removes or overwrites files I didn't mention (back them up).
- **Test for real:** run `setup.sh` end to end here, then `setup.sh --check`, and fix what fails.
  Tell me plainly what you verified and what is untested (usually `bootstrap.sh` on a truly
  wiped Mac).
- Ask before creating a GitHub repo or gist, and before every push.
- Write the README for future me on a wiped Mac: the one command first, then a table of
  everything I'll be asked for and when.
