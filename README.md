# Mac dev setup

One command takes a wiped Mac to a ready dev environment: Python and Node/TypeScript always,
plus the stacks and cloud CLIs you pick (Java, Kotlin, .NET, Go, Xcode; AWS, Google Cloud, Azure), apps, a fast and quiet zsh, and a
final check that shows what's working.

## New Mac: start here

1. **Install any pending macOS updates** first (System Settings > General > Software Update),
   so a restart doesn't interrupt the setup.
2. **Run the bootstrap** in Terminal:

   ```bash
   /bin/bash -c "$(curl -fsSL https://gist.githubusercontent.com/johadahl/69cb7648a3439764b2d1aa529f0fb2dc/raw/bootstrap.sh)"
   ```

   The URL is a secret gist holding a copy of `bootstrap.sh`, readable without signing in
   (the repo is private). After changing `bootstrap.sh`, update the gist too:
   `gh gist edit 69cb7648a3439764b2d1aa529f0fb2dc bootstrap.sh`.

   No URL handy? Copy this repo over (USB, AirDrop, or GitHub's "Download ZIP") and run
   `bash bootstrap.sh` from it.

3. **Answer the questions at the start**, then leave it running:

| You're asked for | When | Why |
|---|---|---|
| Your Mac password | once, at the start | kept valid for the whole run, so the rest needs no typing |
| GitHub sign-in | once, in the browser | the repo is private |
| Which stacks | a numbered menu | Java, Kotlin, .NET, Go, Xcode; remembered for re-runs |
| Which cloud CLIs | a second menu | AWS, Google Cloud, Azure; remembered for re-runs |
| App Store sign-in | only if Magnet or Xcode is missing | macOS has no command-line App Store sign-in |
| Google Cloud / Azure sign-in | at the end, in the browser | only for the clouds you picked; AWS needs your org's SSO URL, so run `aws configure sso` yourself |
| Chrome "Enable" clicks | after restarting Chrome | Chrome requires one click per new extension |

Expect roughly 15–20 minutes without Xcode; Xcode alone adds its ~12 GB download.

## What it does, in order

1. Asks everything above that it can ask up front.
2. Installs Rosetta, then Homebrew with Apple's Command Line Tools (git, compilers).
3. Starts the long downloads **in the background**: Xcode (if chosen) and all Homebrew apps
   and CLIs (Homebrew downloads in parallel by default).
4. **Meanwhile** installs everything that only needs git: Oh My Zsh and plugins, nvm with
   Node, Postman CLI, Aspire CLI (.NET only), Chrome extensions, git identity, shell config.
5. Waits for the apps, then installs VS Code extensions and starts Docker (accepting its
   license from the command line, then waiting until the engine responds).
6. Waits for Xcode (if chosen), then selects it, accepts its license, installs its first-launch parts.
7. Opens the GitHub sign-in, and Google Cloud / Azure sign-ins for the clouds you picked, if they're still missing.
8. **Checks everything** and prints ✓/✗ per tool, including that zsh starts without messages.

Everything it prints goes to a log in `~/.config/mac-devex-setup/` (with separate logs for the
background Homebrew and Xcode installs).

## Running it again

```bash
./setup.sh             # re-run with your saved choices; skips what's installed
```

```bash
./setup.sh --choose    # pick stacks again (e.g. to add Go)
```

```bash
./setup.sh --check     # only check what's installed and working; changes nothing
```

Non-interactive: `./setup.sh --stacks go,java --clouds aws,azure --no-xcode` (`none` for neither).

## What gets installed

**Always**

| Tool | How | Notes |
|---|---|---|
| Homebrew, Command Line Tools | official script | git, compilers |
| Rosetta | `softwareupdate` | for occasional Intel-only tools |
| Python 3, uv | Brewfile | `uv` handles venvs, tools and other Python versions |
| nvm, Node 26 (default) and 24 | official script | 26 is the current LTS; 24 is the previous LTS, which many repos still pin |
| pnpm, yarn | corepack | the version each repo pins; Node 25+ needs corepack installed separately, which the script does |
| GitHub CLI | Brewfile | |
| iTerm2, VS Code (`code`), Docker Desktop, Postman, Chrome | Brewfile | skipped if the app is already there |
| Flycut, Bitwarden | Brewfile | skipped if already there (e.g. from the App Store) |
| Claude (desktop app), Claude Code (`claude`) | Brewfile | the app is skipped if already there; Claude Code comes from Homebrew, not npm, so it works with any Node version |
| Magnet | App Store via `mas` | paid: installs only if your Apple ID bought it |
| Postman CLI | official script | in `~/.local/bin` |
| Oh My Zsh + zsh-autosuggestions, zsh-autocomplete, fast-syntax-highlighting | official script, git | |
| VS Code extensions | `vscode-extensions.txt` | Python, ESLint, Prettier |
| Chrome extensions | `chrome-extensions.txt` | Bitwarden, Grammarly, AdBlock, New Tab Redirect |

**Per stack** (`stacks/<name>/`)

| Stack | Installs |
|---|---|
| Java | Temurin JDK 25 (LTS), Maven, Gradle, IntelliJ IDEA, VS Code Java pack |
| Kotlin | Kotlin compiler, plus the Java stack |
| .NET | SDKs 10 and 8 (the newest comes along as a dependency), Aspire CLI, VS Code C# Dev Kit |
| Go | Go, gopls, golangci-lint, VS Code Go extension |
| Xcode | Xcode from the App Store, selected, license accepted, first-launch parts installed |

**Cloud CLIs** (`clouds/<name>/`)

| Cloud | Installs | Sign-in |
|---|---|---|
| AWS | `aws` | `aws configure sso` (yourself: needs your org's SSO start URL) |
| Google Cloud | `gcloud`, `gsutil`, `bq` | `gcloud auth login`, opened by the script |
| Azure | `az` | `az login`, opened by the script |

To add a tool, add a line to the base `Brewfile`, a stack's or a cloud's `Brewfile`. To add a stack, create
`stacks/<name>/Brewfile` (and optionally `vscode-extensions.txt`) and add it to the menu in `setup.sh`.

## Make your own

[MAKE-YOUR-OWN.md](MAKE-YOUR-OWN.md) is a prompt to paste into Claude Code. It interviews you about
your preferences and builds a setup repo like this one, including the lessons learned here.

## Files

| File | What it is |
|---|---|
| `bootstrap.sh` | First command on a wiped Mac: Homebrew, GitHub sign-in, clone, then `setup.sh` |
| `setup.sh` | Everything else (see above) |
| `Brewfile` | Base apps and CLIs |
| `stacks/*/` | Per-stack Brewfile and VS Code extensions |
| `clouds/*/` | Per-cloud Brewfile |
| `vscode-extensions.txt`, `chrome-extensions.txt` | Extensions for every Mac |
| `dotfiles/zshrc`, `dotfiles/zprofile` | Become `~/.zshrc` and `~/.zprofile` (old ones are backed up) |

## Shell setup, and why it looks the way it does

The goal is a terminal that opens straight to the prompt with no plugin messages.

- **zsh-autocomplete loads before Oh My Zsh**, not in `plugins=(...)`: it must run before
  completion is initialised (`compinit`), which Oh My Zsh does.
- **fast-syntax-highlighting is last** in `plugins`, which it requires.
- **Two placeholder widgets** (`menu-search`, `recent-paths`): zsh-autocomplete creates these
  only at the first prompt, and fast-syntax-highlighting would otherwise print `unhandled ZLE
  widget` warnings. Neither plugin is patched, so updates don't undo the fix.
- **zasync is pre-downloaded**, or zsh-autocomplete clones it on the first prompt and prints git output.
- **nvm loads lazily** (Oh My Zsh's `nvm` plugin): only on first use of `node`, `npm`, `npx`,
  `nvm`, `pnpm`, `yarn` or `corepack`. nvm otherwise slows every shell start.
- **corepack's download prompt is off**, so a repo's pinned pnpm/yarn downloads without asking.
- **Tool folders join the PATH only if they exist** (Postman CLI, Aspire, .NET tools, Go), so
  stacks you didn't pick leave no trace.
- **Shell config is written after the installers**, since nvm, Aspire, Postman and Oh My Zsh
  all edit `~/.zshrc`; the known-good file replaces those edits.

## Keeping it current

```bash
brew update && brew upgrade
```

```bash
omz update
```
