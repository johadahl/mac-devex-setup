# Homebrew packages for the Mac dev setup. Used by setup.sh (`brew bundle`).

# Command-line tools
brew "gh"          # GitHub CLI
brew "azure-cli"   # az: Azure sign-in and resources
brew "mas"         # Mac App Store CLI (installs Xcode below)

# Apps
cask "iterm2"
cask "docker-desktop"
cask "postman"
cask "visual-studio-code"   # also links the `code` command into /opt/homebrew/bin
# Chrome is often pre-installed by company device management; only install it if missing.
cask "google-chrome" unless File.exist?("/Applications/Google Chrome.app")

# .NET SDKs (the newest SDK comes along as a dependency; each repo's global.json picks one)
cask "dotnet-sdk@10"
cask "dotnet-sdk@8"

# Mac App Store apps (needs you signed in to the App Store; already-installed apps are skipped)
mas "Xcode", id: 497799835
mas "Flycut", id: 442160987      # clipboard history
mas "Magnet", id: 441258766      # window snapping (paid: installs only if this Apple ID bought it)
mas "Bitwarden", id: 1352778147  # password manager
