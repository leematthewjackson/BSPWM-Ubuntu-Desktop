# BSPWM Ubuntu Desktop

Personal keyboard-first X11 desktop on Ubuntu Server 26.04 LTS and 26.10 (both targeted; Nemo migration awaiting acceptance testing). No Dux, Omarchy, Hyprland, Snap or AI runtime. The main installer uses Ubuntu repositories, Mozilla’s official Firefox APT repository, Brave’s and Sublime Text’s official APT repositories and Flathub. Other vendor repositories and installers are separate, optional extras.

**Status: two-stage installation successfully tested on a ThinkPad P53 (27 November 2026). Desktop login, core autostart, NVIDIA, Ethernet and audio detection confirmed. Brightness group membership, Polybar spacing and Rofi theme verified manually. Border styling, GLX rounded corners and searchable Rofi power launchers verified manually. Other hardware and peripheral functions still need acceptance testing.**

## Install

Fresh Ubuntu Server 26.04 LTS or 26.10, normal sudo user, local console, DHCP Ethernet. Keep your Ubuntu installation choices. Back up data before testing. For custom networking use --keep-network.

### 1. Prepare Ubuntu

    sudo apt update
    sudo apt install -y git
    git clone https://github.com/leematthewjackson/BSPWM-Ubuntu-Desktop.git
    cd BSPWM-Ubuntu-Desktop
    ./base.sh --nvidia && sudo reboot

Omit --nvidia for Intel/AMD. This stage follows Dux's working base setup: updates, Snap purge/pin, desktop plumbing, Flathub, optional NVIDIA and NetworkManager last. Complete MOK enrolment if prompted. The user is added to the video group for standard Ubuntu backlight permissions.

### 2. Build the desktop after reboot

    nmcli device status
    nvidia-smi
    cd ~/BSPWM-Ubuntu-Desktop
    ./build.sh && sudo reboot

The NVIDIA check is only for NVIDIA installations. Confirm networking works before proceeding. Select lightdm if Ubuntu prompts for a display manager. After the second reboot choose bspwm at LightDM and log in. Super+Enter opens Alacritty; run desktop-doctor.

There are two installation scripts; the optional sync.sh maintains existing installations. Both run directly in the terminal with normal sudo and package prompts. No external desktop framework is installed. Optional vendor apps remain independent.

## Design

- Ubuntu's packages, LightDM/PAM, MATE Polkit, GNOME Keyring, XDG desktop autostart via dex.
- bspwm longest-side tiling, sxhkd, Polybar, Rofi, Picom, Nemo and independent utilities.
- Existing Ubuntu keyboard layout, language and regional preferences are untouched; Num Lock is enabled at desktop login; light application defaults and independent dark desktop utilities, one bar per monitor. Ten numbered workspaces are distributed across connected monitors at first login. A single primary system tray; hotplug and mixed DPI need hardware testing.
- Existing desktop configuration files are backed up under ~/.config/bspwm-desktop-backup.*. Scripts run directly in the terminal without output redirection.
- Prefer native commands and ordinary configuration over custom runtime helpers. No automatic AI or optional vendor installers in the main installation. Mozilla, Brave and Sublime Text are the only additional APT repositories.
- Preserve familiar keyboard shortcuts where native bspwm supports them. Do not add compatibility hacks solely to emulate Omarchy.

The underlying package selection and networking approach are adapted from [Dux Desktop on Ubuntu LTS](https://github.com/leematthewjackson/Dux-Desktop-on-Ubuntu-LTS), without installing Dux.

## Touchpads

Tap-to-click and tap-and-drag are enabled during build.sh using the standard Xorg libinput InputClass configuration, tested on the ThinkPad P53. This applies only to touchpads.

## Power controls

Super+Escape opens the system menu. Reboot, Shutdown and Logout are also searchable from Super+Space and use the same confirmation prompts.

## Application appearance

Regular applications default to light GTK appearance. The session does not force a colour scheme at login. Rofi, Polybar and Alacritty retain their independent dark themes. Use LXAppearance (Customise Look and Feel) to select a GTK theme. For applications following the GNOME colour preference, run `gsettings set org.gnome.desktop.interface color-scheme prefer-dark` for dark or `gsettings set org.gnome.desktop.interface color-scheme default` to restore the default. Some applications have their own appearance settings.

## Cursor appearance

Adwaita cursors default to 24px across native X11 and GTK applications, avoiding oversized cursors on 4K screens. build.sh preserves unrelated ~/.Xresources and ~/.profile settings and backs up changed files with the other desktop configuration. bspwm loads Xresources and exports the cursor environment before launching session applications. GTK has matching cursor settings. The GNOME cursor-size setting normally defaults to 24px; if previously changed, use `gsettings set org.gnome.desktop.interface cursor-size 24` to align portal-aware applications. Log out and back in after changing cursor settings. To customise the size, update Xresources, bspwmrc, GTK settings, profile exports and the GNOME cursor-size preference consistently.

## Notifications

Focused windows and notification frames use Neon Mint (`#00FFAA`); inactive borders retain their muted colours. Polybar uses the same accent for the focused workspace, status separators, volume bar and bottom edge, with a dark charcoal background. Existing status modules and tray behaviour are retained. Rofi uses the same charcoal background and Neon Mint border and selection, retaining its existing font, icons, dimensions and 10px window radius.

Dunst draws its own 10px rounded notification corners, with 14px vertical and 18px horizontal padding. Picom excludes notification windows from compositor rounding so the border follows the curve. The font remains DejaVu Sans 10. The installer sets `Xft.dpi: 96` in `~/.Xresources` and bspwm sets `xrandr --dpi 96` at session startup, providing a 100% logical DPI baseline without changing display resolution. Dunst uses `scale = 1` rather than automatic HiDPI scaling. Application-specific zoom settings remain independent. The combined 96 DPI configuration still needs runtime validation on HD and high-resolution displays.

## Wallpaper

Launch Azote from Rofi to browse images and set wallpapers graphically. Azote uses Feh on X11; bspwm restores the saved ~/.fehbg at login. The build downloads the selected [Daniel Leone photograph from Unsplash](https://unsplash.com/photos/g30P1zcOzXo) to `/usr/share/backgrounds/bspwm-default.jpg`. The desktop uses it until you choose your own wallpaper in Azote. LightDM uses the same default photograph through `/etc/lightdm/lightdm-gtk-greeter.conf.d/90-bspwm-wallpaper.conf`; the build applies the Ubuntu-packaged Yaru Prussian Green dark theme, matching icon family, Ubuntu font, Adwaita cursor and Polybar-style clock to LightDM through `91-reboot-appearance.conf` in the same directory. A greeter-only GTK stylesheet gives the header square edges and uses the desktop’s mint accent for the clock and login controls. If the download fails, installation continues with the existing login background and a solid desktop background. Both wallpaper tools come from Ubuntu Universe.

## Everyday applications

Alacritty is the default terminal, selected after testing faster launches. Kitty may remain installed as an optional backup on existing machines; fresh builds do not explicitly install it. Nemo opens with `--no-desktop`; desktop icons are disabled through GSettings. Alacritty is configured for Nemo's Open in Terminal action. File Roller handles archives. Yaru Prussian Green is the initial GTK and GNOME icon theme; Adwaita light and cursor remain unchanged.

APT: VLC, Flameshot, CopyQ, Nemo, Alacritty, GNOME Text Editor, Calculator and FileZilla. Native `zip` support is included for ZIP archive creation through Nemo and File Roller. `build-essential` provides standard C/C++ compilation tools for optional software builds. `numlockx` enables Num Lock at initial bspwm login, not at the LightDM greeter or on a bspwm restart. The shared `packages/apt.txt` manifest lists the Ubuntu packages from the desktop build, including GStreamer Good, Bad, Ugly and LibAV plugins for native multimedia playback. The base stage and approved vendor repository setup remain separate.
Mozilla APT: native Firefox (default browser and PDF viewer), installed using the [official Ubuntu instructions](https://support.mozilla.org/kb/install-firefox-linux), with signing-key verification and APT pinning to avoid Snap. Fresh builds enable the Firefox title bar, install the 1Password extension from Mozilla Add-ons, and set Ecosia as the default search engine through `/etc/firefox/policies/policies.json` if no policy file exists. The title bar and search engine can be changed in Firefox, and the extension can be disabled. Verify the policy at `about:policies`.
Flathub: Emote, [LocalSend](https://localsend.org/download) (local network file transfers), [LibreOffice](https://www.libreoffice.org/) (office suite) and [Gear Lever](https://flathub.org/apps/it.mijorus.gearlever) (AppImage management). The shared `packages/flatpak.txt` manifest defines required system Flatpaks for fresh builds, sync and Desktop Doctor.
Ubuntu APT: gThumb (default image viewer, with browsing and basic editing).
Nextcloud Desktop is installed natively from Ubuntu APT (`nextcloud-desktop`).

Sign in to Nextcloud manually and enable its own launch-on-system-startup setting. The desktop does not install a second Nextcloud autostart entry. Sync offers to back up and remove the old project launcher when Nextcloud.desktop exists; otherwise it keeps the old launcher until the replacement is present. CopyQ starts automatically; review its history limits and password/sensitive clipboard handling before use. Super+E opens Emote, Print opens Flameshot, Shift+Print starts a five-second delayed capture, Super+Ctrl+V opens CopyQ. Ctrl+Alt+T and Ctrl+Alt+L are additional Mint-style shortcuts.

Brave APT: native Chromium-based secondary browser, installed using the [official stable release instructions](https://brave.com/linux/). Firefox remains the default.

Sublime Text APT: native stable code editor, installed using the [official instructions](https://www.sublimetext.com/docs/linux_repositories.html). GNOME Text Editor remains the plain-text default.

Optional: see [extras/README.md](extras/README.md) for independent ArtCraft and Claude Code installers, plus standalone Brave and Sublime Text installers for manual use. Desktop+ is not included. The main installer never calls any extra.

## Optional application notes

See [Application Notes](docs/applications/README.md) for tested fixes and installation tips for optional applications. These are not applied automatically.

## Maintenance

### Synchronise an existing desktop

From the existing repository checkout:

    git pull --ff-only
    ./sync.sh --dry-run
    ./sync.sh

The optional sync tool compares only the repository's managed user configuration, desktop tools and keyboard reference against their installed copies. It shows unified diffs and asks separately before replacing each differing file, including local customisations. Existing files are backed up under ~/.config/bspwm-sync-backup.* with their home-relative paths; newly created files are listed in new-files.txt. Identical files are skipped. A cumulative explicit list of obsolete project-owned files is also supported: each removal is previewed, individually confirmed and backed up. No arbitrary files are deleted. Log out and back in after applying changes. Sync also previews missing required system Flatpaks from the shared manifest, and asks separately before installing each from Flathub using sudo. It skips installed system Flatpaks, does not upgrade or remove applications, and does not edit personal data or automatically pull Git changes. Sync also previews missing Ubuntu APT packages from the shared manifest. After separate consent it refreshes package indexes and requests installation of missing packages only, with APT's normal confirmation, `--no-remove` and `--no-upgrade`. APT may still upgrade dependencies needed for installation; review its transaction before accepting. Sync does not configure repositories, run a general upgrade or autoremove, or manage vendor APT packages. The explicit Nemo migration additionally offers to set file manager, archive and icon defaults, back up and retire unchanged project-owned Thunar files, and preview removal of named legacy packages after Nemo installation. Decline removal until testing is complete. No autoremove. Sync also previews the managed LightDM appearance files and asks separately before installing it with sudo once the Yaru theme is available. It backs up existing copies under `system/` inside the sync backup. The greeter picks up the update when restarted. Other system changes still require explicit migration instructions. Desktop Doctor checks both local manifests.


As in the Dux setup, Snap is purged and pinned out. Ubuntu Server metapackages may be removed because they depend on snapd; no automatic autoremove is performed. Never run autoremove blindly. Review metapackage requirements before a future Ubuntu release upgrade.

    sudo apt update && sudo apt upgrade
    flatpak update

Ubuntu Pro is optional: run pro status, attach your own token interactively if desired. Never commit it. Use the normal release upgrade process; verify the desktop on a new LTS before upgrading.

See KEYBINDINGS.md, RECOVERY.md and REVIEW.md. No guarantees until acceptance tests pass. Redshift, autorandr and display scaling tools are installed for manual setup; no location or hardware assumptions.

## Typography and bar appearance

Ubuntu typography is used in GTK3, Rofi, Polybar and Dunst; terminal fonts and DPI are unchanged. Polybar has fixed 10px screen margins, wider workspace and indicator spacing, native monochrome Font Awesome indicators, centred clock, volume percentage and power menu. Network and Bluetooth icons open the existing settings tools; the Bluetooth icon is a launcher, not a connection status indicator. NetworkManager and Blueman tray autostart entries are disabled in BSPWM, while their services and settings tools remain available. CopyQ and Flameshot start normally and their tray visibility follows their own preferences. Nextcloud and other applications may still supply their own coloured tray icons. Log out and back in after sync. Test Wi-Fi authentication, Bluetooth, tray and shortcuts on both Ubuntu releases.
