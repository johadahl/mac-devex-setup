# Base packages, installed on every Mac. Per-stack packages live in stacks/<name>/Brewfile.
# Used by setup.sh (`brew bundle`).

# Skip apps that are already there (pre-installed by company device management, or from the
# App Store), since Homebrew refuses to install over an app it didn't install itself.
def missing?(app)
  !File.exist?("/Applications/#{app}.app")
end

# Command-line tools
brew "gh"          # GitHub CLI
brew "mas"         # Mac App Store CLI (Magnet below, and Xcode if chosen)
brew "python"      # python3
brew "uv"          # fast Python package/project manager (venvs, tools, Python versions)

# Apps
cask "iterm2"                                             if missing?("iTerm")
cask "visual-studio-code"                                 if missing?("Visual Studio Code") # links the `code` command
cask "docker-desktop"                                     if missing?("Docker")
cask "postman"                                            if missing?("Postman")
cask "google-chrome"                                      if missing?("Google Chrome")
cask "flycut"                                             if missing?("Flycut")             # clipboard history
cask "bitwarden"                                          if missing?("Bitwarden")          # password manager
cask "claude"                                             if missing?("Claude")             # Claude desktop app
cask "claude-code"                                                                          # Claude Code CLI (`claude`), independent of Node/nvm

# Mac App Store (needs you signed in; installs only apps this Apple ID owns)
mas "Magnet", id: 441258766  # window snapping (paid)
