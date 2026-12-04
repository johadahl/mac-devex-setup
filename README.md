# Mac dev setup

A fresh-Mac setup for reviewing and running work repos locally: the .NET backends
(Aspire, Testcontainers) and the TypeScript frontends (Node 24, pnpm, yarn), plus a
quiet, fast zsh. First set up on 1–2 December 2026.

## Set up a new Mac

1. Copy this folder to the new Mac and run, in Terminal:

   ```bash
   bash setup.sh
   ```

2. First it opens the App Store and waits: sign in with the Apple ID that bought Magnet
   (Store > Sign In), then press Enter. macOS has no command-line App Store sign-in, so
   this is the one step done in the App Store window. After that it runs on its own,
   apart from your Mac password a few times. It takes a while (Xcode is several GB).
   It is safe to re-run: each step skips what's already there, and an App Store app
   that fails to install doesn't stop the rest.
3. Afterwards, by hand:
   - Open **Docker Desktop** once and accept its terms. Aspire and Testcontainers need it running.
   - Restart **Chrome** and click **Enable** on each new extension it shows (once per extension;
     Chrome requires this so nothing installs silently).
   - Sign in: `gh auth login` and `az login`.
   - Open a new terminal (or iTerm2).

## What's in this folder

| File | What it does |
|---|---|
| `setup.sh` | Runs everything below in order. |
| `Brewfile` | Homebrew apps and CLIs, installed with `brew bundle`. |
| `chrome-extensions.txt` | Chrome extension IDs to install. Add one by pasting the last part of its Web Store URL. |
| `dotfiles/zshrc` | Becomes `~/.zshrc`. |
| `dotfiles/zprofile` | Becomes `~/.zprofile` (puts Homebrew on the PATH). |

## What gets installed

| Tool | Version set up | How | Why |
|---|---|---|---|
| Xcode | 27.2 | App Store via `mas` | iOS/macOS builds; also the developer tools. License accepted and first-launch components installed by the script. |
| Command Line Tools | with Xcode 27.2 | Homebrew's installer | git, compilers. |
| Homebrew | 7.0 | official script | Package manager for everything else. |
| iTerm2 | 3.7.9 | Brewfile | Terminal. |
| Oh My Zsh | latest | official script | zsh framework, `robbyrussell` theme, `git` plugin. |
| zsh-autosuggestions | latest | git clone | Grey suggestions from history. |
| zsh-autocomplete | latest | git clone | Live completion menu while typing. |
| fast-syntax-highlighting | latest | git clone | Colours commands as you type. |
| Docker Desktop | 29.10 | Brewfile | Containers for Aspire and Testcontainers (Postgres, Redis, Cosmos DB emulator, Azurite, RabbitMQ). |
| .NET SDKs | 8.0, 10.0, 11.0 | Brewfile | All backends. authenticationserver is on .NET 8, Aspire setups on .NET 10; 11 comes along as a dependency. Each repo's `global.json` picks one. |
| Aspire CLI | 17.0 | official script | Runs a service and its dependencies locally (binders, agents, eTendering). |
| nvm | 0.41 | official script | Node version manager. |
| Node.js | 24 (default) | nvm | Frontends and translation-pipeline. |
| pnpm, yarn | whatever each repo pins | corepack (ships with Node) | pnpm for common-frontend and translation-pipeline, yarn for admins-ui. |
| GitHub CLI (`gh`) | 2.106 | Brewfile | PRs and checkouts; also signs git into GitHub. |
| Azure CLI (`az`) | 2.94 | Brewfile | Azure sign-in for local access to Service Bus, Blob Storage, Cosmos DB, AI Foundry. |
| Postman | 12.39 | Brewfile | API client (desktop app). |
| Postman CLI | 1.96 | official script | API tests from the terminal; installs to `~/.local/bin`. |
| VS Code | 1.148 | Brewfile | Editor. Homebrew links the `code` command, so `code .` opens the current folder. |
| Google Chrome | 158 | Brewfile, only if missing | Browser. Often pre-installed by company device management, so the Brewfile leaves an existing copy alone. |
| Flycut | 1.9.6 | App Store via `mas` | Clipboard history. |
| Magnet | 3.0.7 | App Store via `mas` | Window snapping. Paid: installs only if your Apple ID has bought it. |
| Bitwarden | 2026.11 | App Store via `mas` | Password manager. |

**Chrome extensions** (from `chrome-extensions.txt`): Bitwarden, Grammarly, AdBlock and
New Tab Redirect. The script drops one small file per extension into Chrome's "External
Extensions" folder; Chrome then fetches each one from the Web Store. If your company
manages Chrome, it may block extensions it hasn't approved.

Deliberately **not** installed: native PostgreSQL, Redis, RabbitMQ or the Cosmos DB
emulator (Aspire and Testcontainers run them in containers), Playwright browsers and
Azurite (each repo installs these itself), and MkDocs/Python (only eTendering's docs).

## Shell setup, and why it looks the way it does

The goal is a terminal that opens straight to the prompt with no plugin messages.

- **zsh-autocomplete loads before Oh My Zsh**, not in `plugins=(...)`. It has to run before
  completion is initialised (`compinit`), which Oh My Zsh does.
- **fast-syntax-highlighting is last** in `plugins`, which it requires.
- **Two placeholder widgets** (`menu-search`, `recent-paths`): zsh-autocomplete creates
  these only at the first prompt, and fast-syntax-highlighting would otherwise print
  `unhandled ZLE widget` warnings at startup. zsh-autocomplete replaces them before you
  can press a key. Neither plugin is patched, so updating them doesn't undo the fix.
- **zasync is pre-downloaded.** zsh-autocomplete otherwise clones it into `~/.cache/zsh`
  on the very first prompt and prints the git output once.
- **nvm loads lazily** via Oh My Zsh's `nvm` plugin: only when you first run `node`, `npm`,
  `npx`, `nvm`, `pnpm`, `yarn` or `corepack`. nvm otherwise slows every shell start.
- **corepack's download prompt is off** (`COREPACK_ENABLE_DOWNLOAD_PROMPT=0`), so a repo's
  pinned pnpm/yarn version downloads without asking.
- **The script writes the dotfiles last.** The nvm, Aspire, Postman and Oh My Zsh
  installers all edit `~/.zshrc`; copying the known-good file at the end replaces those
  edits. Any existing file is backed up first as `~/.zshrc.backup-<timestamp>`.

## Known one-time prompts

- Homebrew and `mas` ask for your password; `mas` may also ask you to sign in to the App Store.
- Xcode's license and first-launch steps ask for your password.
- Docker Desktop's first launch asks you to accept its terms and approve its helper.
- After updating zsh-autocomplete, the next terminal may print one `git pull` line for zasync.

## Keeping it current

```bash
brew update && brew upgrade
```

```bash
omz update
```

To add an app, add a line to `Brewfile` and run `brew bundle --file=Brewfile`.
