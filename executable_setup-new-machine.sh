#!/bin/bash
set -euo pipefail

# Homebrew, then put it on PATH for the rest of this script
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"

# Dotfiles first: they bring ~/.Brewfile (prompts once for name + git email)
brew install chezmoi
chezmoi init --apply https://github.com/cjlm/dotfiles.git

# Everything declared in ~/.Brewfile: formulae, casks, App Store apps, uv tools
# (Mac App Store entries need you signed in to the App Store first)
brew bundle --global

# Rust toolchain via Homebrew's rustup (keg-only; .zshrc puts it on PATH)
export PATH="/opt/homebrew/opt/rustup/bin:$PATH"
rustup default stable
rustup component add rust-analyzer rust-src
rustup target add wasm32-unknown-unknown

# Bootstrap Sublime Text Package Control. The Package Control.sublime-settings
# tracked in dotfiles lists "ayu" under installed_packages, so it auto-installs
# on first Sublime launch.
SUBLIME_INSTALLED_DIR="$HOME/Library/Application Support/Sublime Text/Installed Packages"
mkdir -p "$SUBLIME_INSTALLED_DIR"
curl -fsSL -o "$SUBLIME_INSTALLED_DIR/Package Control.sublime-package" \
  https://download.sublimetext.com/Package%20Control.sublime-package

# macOS System Preferences
echo "Configuring macOS settings..."

# Finder: show hidden files
defaults write com.apple.finder AppleShowAllFiles TRUE
killall Finder || true

# Downloads: stop tagging downloaded files with quarantine (skip "open from internet" prompt)
defaults write com.apple.LaunchServices LSQuarantine -bool false

# Trackpad: enable tap to click for this user and for the login screen
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# Trackpad: enable right-click
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadCornerSecondaryClick -int 0
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadRightClick -bool true
defaults -currentHost write NSGlobalDomain com.apple.trackpad.enableSecondaryClick -bool true

# Trackpad: disable swipe between pages
defaults write com.apple.trackpad.scroll SwipeBetweenPages -bool false

# Accessibility: enable scroll gesture with modifier keys to zoom
# Note: writes to com.apple.universalaccess require Full Disk Access for the
# terminal running this script (System Settings > Privacy & Security > Full Disk
# Access). If skipped, configure manually in System Settings > Accessibility > Zoom.
if ! {
  defaults write com.apple.universalaccess closeViewScrollWheelToggle -bool true &&
    defaults write com.apple.universalaccess HIDScrollZoomModifierMask -int 262144 &&
    defaults write com.apple.universalaccess closeViewZoomFollowsFocus -bool true
}; then
  echo "Skipped zoom settings: grant this terminal Full Disk Access, or set them in" \
    "System Settings > Accessibility > Zoom." >&2
fi

# Keyboard: disable press-and-hold for keys in favor of key repeat
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

# Keyboard: set fast key repeat rate + short delay before repeat starts
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Dock: clear all persistent apps from the dock
defaults write com.apple.dock persistent-apps -array
killall Dock || true

# Menu bar: hide Siri icon
defaults write com.apple.Siri StatusMenuVisible -bool false
killall SystemUIServer || true

echo "macOS settings configured. Some changes may require a logout/restart."

# App permissions (must be granted manually in System Settings > Privacy & Security):
#   - Karabiner-Elements: Input Monitoring + Driver Extension
#   - AeroSpace:          Accessibility
#   - Hammerspoon:        Accessibility
#   - Espanso:            Accessibility + Input Monitoring
echo ""
echo "Grant required Privacy & Security permissions to:"
echo "  Karabiner-Elements (Input Monitoring + Driver Extension)"
echo "  AeroSpace, Hammerspoon (Accessibility)"
echo "  Espanso (Accessibility + Input Monitoring)"

# Espanso: register as login service (run AFTER granting permissions above)
echo ""
echo "After granting Espanso permissions, run:"
echo "  espanso service register && espanso start"

# Configure OpenAI API key for llm
echo "Remember to set your OpenAI API key:"
echo "llm keys set openai"
