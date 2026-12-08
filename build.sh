#!/usr/bin/env bash
# Stage 2: run after rebooting the Dux-based Ubuntu foundation.
set -euo pipefail
cd -- "$(dirname -- "$0")"
PROJECT="$PWD"
[[ $EUID != 0 ]] || { echo "Run as your normal sudo user"; exit 1; }
sudo -v

echo "==> Install desktop and utilities"
mapfile -t required_apt < "$PROJECT/packages/apt.txt"
sudo apt install -y "${required_apt[@]}"

echo "==> Install native Firefox from Mozilla"
# Official Ubuntu Resolute instructions: https://support.mozilla.org/kb/install-firefox-linux
# Verify the downloaded key before trusting it.
mozilla_key=$(mktemp)
wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O "$mozilla_key"
if ! gpg --batch --show-keys --with-colons "$mozilla_key" | awk -F: '$1=="pub"{n++; primary=1; next} $1=="fpr" && primary{if($10=="35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3") ok++; primary=0} END{exit !(n==1 && ok==1)}'; then
 rm -f "$mozilla_key"
 echo "Mozilla signing key fingerprint verification failed." >&2
 exit 1
fi
sudo install -d -m 0755 /etc/apt/keyrings
sudo install -m 644 "$mozilla_key" /etc/apt/keyrings/packages.mozilla.org.asc
rm -f "$mozilla_key"
sudo tee /etc/apt/sources.list.d/mozilla.sources >/dev/null <<'EOF'
Types: deb
URIs: https://packages.mozilla.org/apt
Suites: mozilla
Components: main
Signed-By: /etc/apt/keyrings/packages.mozilla.org.asc
EOF
sudo tee /etc/apt/preferences.d/mozilla >/dev/null <<'EOF'
Package: firefox*
Pin: origin packages.mozilla.org
Pin-Priority: 1000

Package: firefox
Pin: release o=Ubuntu
Pin-Priority: -1
EOF
sudo apt update
sudo apt install -y firefox

# Set an editable Firefox default on fresh installs. Preserve existing policies.
firefox_policy=/etc/firefox/policies/policies.json
if [[ ! -e "$firefox_policy" && ! -L "$firefox_policy" ]]; then
 sudo install -d -m 0755 /etc/firefox/policies
 sudo tee "$firefox_policy" >/dev/null <<'EOF'
{
  "policies": {
    "Preferences": {
      "browser.tabs.inTitlebar": {
        "Value": 0,
        "Type": "number",
        "Status": "default"
      }
    }
  }
}
EOF
fi

echo "==> Install native Brave from its official APT repository"
# https://brave.com/linux/ (Debian, Ubuntu, Mint; stable release)
sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
sudo curl -fsSLo /etc/apt/sources.list.d/brave-browser-release.sources https://brave-browser-apt-release.s3.brave.com/brave-browser.sources
sudo apt update
sudo apt install -y brave-browser

echo "==> Install native Sublime Text from its official APT repository"
# https://www.sublimetext.com/docs/linux_repositories.html
wget -qO - https://download.sublimetext.com/sublimehq-pub.gpg | sudo tee /etc/apt/keyrings/sublimehq-pub.asc >/dev/null
printf 'Types: deb\nURIs: https://download.sublimetext.com/\nSuites: apt/stable/\nSigned-By: /etc/apt/keyrings/sublimehq-pub.asc\n' | sudo tee /etc/apt/sources.list.d/sublime-text.sources >/dev/null
sudo apt update
sudo apt install -y sublime-text

echo "==> Install personal applications"
mapfile -t required_flatpaks < "$PROJECT/packages/flatpak.txt"
sudo flatpak install --system -y flathub "${required_flatpaks[@]}"

echo "==> Install desktop configuration"
# Fresh install: copy the desktop configuration and tools, no OS preferences.
mkdir -p "$HOME/.config" "$HOME/.local/bin"
backup=$(mktemp -d "$HOME/.config/bspwm-desktop-backup.XXXXXXXX")
while IFS= read -r -d '' source; do
 rel="${source#"$PROJECT/config/"}"
 dest="$HOME/.config/$rel"
 if [[ -e "$dest" || -L "$dest" ]]; then
  if cmp -s "$source" "$dest"; then continue; fi
  mkdir -p "$backup/$(dirname "$rel")"
  cp -a -- "$dest" "$backup/$rel"
 fi
 install -D -m 644 "$source" "$dest"
done < <(find "$PROJECT/config" -type f -print0)
chmod +x "$HOME/.config/bspwm/bspwmrc" "$HOME/.config/polybar/launch.sh"
install -m 644 "$PROJECT/KEYBINDINGS.md" "$HOME/.config/bspwm/KEYBINDINGS.md"
install -m 644 "$PROJECT/packages/apt.txt" "$HOME/.config/bspwm/apt.txt"
install -m 644 "$PROJECT/packages/flatpak.txt" "$HOME/.config/bspwm/flatpak.txt"
install -m 755 "$PROJECT"/bin/* "$HOME/.local/bin/"

# Flameshot 14 uses a screenshot portal that minimal X11 window managers do not
# provide. Keep its other preferences and select the native X11 capture method.
flameshot_config="$HOME/.config/flameshot/flameshot.ini"
mkdir -p "$(dirname "$flameshot_config")"
if [[ -f "$flameshot_config" ]] && ! grep -q '^useX11LegacyScreenshot=true$' "$flameshot_config"; then
 mkdir -p "$backup/flameshot"
 cp -a -- "$flameshot_config" "$backup/flameshot/flameshot.ini"
fi
if grep -q '^useX11LegacyScreenshot=' "$flameshot_config" 2>/dev/null; then
 sed -i 's/^useX11LegacyScreenshot=.*/useX11LegacyScreenshot=true/' "$flameshot_config"
elif grep -q '^\[General\]$' "$flameshot_config" 2>/dev/null; then
 sed -i '/^\[General\]$/a useX11LegacyScreenshot=true' "$flameshot_config"
else
 printf '\n[General]\nuseX11LegacyScreenshot=true\n' >> "$flameshot_config"
fi

# Standard per-user application launchers, using the existing power confirmation menu.
mkdir -p "$HOME/.local/share/applications"
for action in Reboot Shutdown Logout; do
 cat > "$HOME/.local/share/applications/desktop-${action,,}.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$action
Exec="$HOME/.local/bin/desktop-power" $action
Icon=system-${action,,}
Terminal=false
Categories=System;
EOF
done
# Keep cursor size consistent across X11 and GTK, including on 4K displays.
# Preserve unrelated Xresources and shell profile settings.
echo "==> Configure cursor appearance and Xft DPI"
cursor_resources=$(mktemp)
if [[ -f "$HOME/.Xresources" ]]; then
 sed -E '/^[[:space:]]*(Xcursor\.(theme|size)|Xft\.dpi)[[:space:]]*:/d' "$HOME/.Xresources" > "$cursor_resources"
fi
printf 'Xcursor.theme: Adwaita\nXcursor.size: 24\nXft.dpi: 96\n' >> "$cursor_resources"
if ! cmp -s "$cursor_resources" "$HOME/.Xresources"; then
 if [[ -e "$HOME/.Xresources" ]]; then cp -a -- "$HOME/.Xresources" "$backup/.Xresources"; fi
 install -m 644 "$cursor_resources" "$HOME/.Xresources"
fi
rm -f "$cursor_resources"

# LightDM/session fallback for applications reading the inherited environment.
if ! grep -qx 'export XCURSOR_THEME=Adwaita' "$HOME/.profile" 2>/dev/null ||
 ! grep -qx 'export XCURSOR_SIZE=24' "$HOME/.profile" 2>/dev/null; then
 if [[ -e "$HOME/.profile" ]]; then cp -a -- "$HOME/.profile" "$backup/.profile"; fi
 printf '\n# BSPWM cursor defaults\nexport XCURSOR_THEME=Adwaita\nexport XCURSOR_SIZE=24\n' >> "$HOME/.profile"
fi

rmdir "$backup" 2>/dev/null || echo "Previous desktop configs: $backup"

echo "==> Set application defaults"
# Ubuntu terminal alternative used by file managers and other desktop tools.
sudo update-alternatives --set x-terminal-emulator /usr/bin/alacritty
# Run as the desktop user; xdg-mime writes per-user defaults.
"$HOME/.local/bin/desktop-file-manager-setup"
xdg-mime default org.gnome.TextEditor.desktop text/plain
xdg-mime default firefox.desktop text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https application/pdf
xdg-settings set default-web-browser firefox.desktop
xdg-mime default org.gnome.gThumb.desktop image/jpeg image/png image/gif image/webp image/bmp image/tiff
xdg-mime default vlc.desktop video/mp4 video/mpeg video/webm video/x-matroska video/quicktime audio/mpeg audio/ogg audio/wav audio/flac audio/aac

echo "==> Enable touchpad tapping"
sudo mkdir -p /etc/X11/xorg.conf.d
sudo tee /etc/X11/xorg.conf.d/40-touchpad.conf >/dev/null <<'EOF'
Section "InputClass"
    Identifier "Touchpad settings"
    MatchIsTouchpad "on"
    MatchDriver "libinput"
    Option "Tapping" "on"
    Option "TappingDrag" "on"
EndSection
EOF

# Shared desktop and login wallpaper, readable by the LightDM greeter.
echo "==> Install default wallpaper"
wallpaper=/usr/share/backgrounds/bspwm-default.jpg
wallpaper_source="$PROJECT/assets/wallpapers/reboot-desktop.jpg"
[[ -r "$wallpaper_source" ]] || { echo "Bundled wallpaper missing: $wallpaper_source" >&2; exit 1; }
[[ $(file -b --mime-type "$wallpaper_source") == image/jpeg ]] || { echo "Bundled wallpaper is not a JPEG: $wallpaper_source" >&2; exit 1; }
if [[ ! -s "$wallpaper" ]]; then
 sudo install -D -m 644 "$wallpaper_source" "$wallpaper"
fi
sudo install -d -m 755 /etc/lightdm/lightdm-gtk-greeter.conf.d
printf '[greeter]\nbackground=%s\nuser-background=false\n' "$wallpaper" | sudo tee /etc/lightdm/lightdm-gtk-greeter.conf.d/90-bspwm-wallpaper.conf >/dev/null

echo "==> Configure graphical login"
sudo install -D -m 644 "$PROJECT/system/lightdm/91-reboot-appearance.conf" /etc/lightdm/lightdm-gtk-greeter.conf.d/91-reboot-appearance.conf
# GTK reads this stylesheet only in the greeter account.
greeter_css=/var/lib/lightdm/.config/gtk-3.0/gtk.css
if [[ -d /var/lib/lightdm && ! -L /var/lib/lightdm && ! -L /var/lib/lightdm/.config && ! -L ${greeter_css%/*} && ! -L $greeter_css && ! -e $greeter_css ]]; then
 sudo install -D -m 644 "$PROJECT/system/lightdm/gtk.css" "$greeter_css"
fi
# Use the normal Ubuntu package configuration interface if GDM was selected.
if [[ $(cat /etc/X11/default-display-manager 2>/dev/null || true) != /usr/sbin/lightdm ]] ||
 [[ $(readlink -f /etc/systemd/system/display-manager.service) != /usr/lib/systemd/system/lightdm.service ]]; then
 echo "Select lightdm in the following Ubuntu configuration dialogue."
 sudo dpkg-reconfigure lightdm
fi
[[ $(cat /etc/X11/default-display-manager) == /usr/sbin/lightdm ]] || { echo "LightDM not selected; select it using sudo dpkg-reconfigure lightdm."; exit 1; }
sudo systemctl enable lightdm.service
sudo systemctl set-default graphical.target
sudo install -d /etc/lightdm/lightdm.conf.d
printf '[Seat:*]\nuser-session=bspwm\ngreeter-session=lightdm-gtk-greeter\n' | sudo tee /etc/lightdm/lightdm.conf.d/60-bspwm.conf >/dev/null

echo "Build complete. Reboot and select bspwm at LightDM."
