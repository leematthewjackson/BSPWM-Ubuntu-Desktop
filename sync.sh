#!/usr/bin/env bash
# Sync explicitly managed user files from the current repository checkout.
set -euo pipefail
cd -- "$(dirname -- "$0")"
[[ $EUID != 0 ]] || { echo "Run as your normal desktop user."; exit 1; }
dry=no
case "$#" in
 0) ;;
 1) [[ $1 == --dry-run ]] || { echo "Usage: ./sync.sh [--dry-run]"; exit 1; }; dry=yes ;;
 *) echo "Usage: ./sync.sh [--dry-run]"; exit 1 ;;
esac
sources=()
targets=()
modes=()
add() {
 local src=$1 dest=$2 mode=$3
 if [[ -L "$dest" || ( -e "$dest" && ! -f "$dest" ) ]]; then
  printf 'SKIP unusual destination: %s\n' "$dest"
  return
 fi
 local parent
 parent=$(dirname "$dest")
 while [[ $parent != "$HOME" && $parent != / ]]; do
  if [[ -L "$parent" ]]; then printf 'SKIP symlinked directory: %s\n' "$parent"; return; fi
  parent=$(dirname "$parent")
 done
 if [[ "$mode" == remove ]]; then
  [[ -f "$dest" ]] || return 0
 elif [[ -f "$dest" ]] && cmp -s "$src" "$dest" && [[ $(stat -c %a "$dest") == "$mode" ]]; then return; fi
 sources+=("$src"); targets+=("$dest"); modes+=("$mode")
}
while IFS= read -r -d '' src; do
 rel=${src#config/}
 mode=644
 case "$rel" in bspwm/bspwmrc|polybar/launch.sh) mode=755 ;; esac
 add "$src" "$HOME/.config/$rel" "$mode"
done < <(find config -type f -print0 | sort -z)
while IFS= read -r -d '' src; do
 add "$src" "$HOME/.local/bin/${src#bin/}" 755
done < <(find bin -maxdepth 1 -type f -print0 | sort -z)
add KEYBINDINGS.md "$HOME/.config/bspwm/KEYBINDINGS.md" 644
add packages/apt.txt "$HOME/.config/bspwm/apt.txt" 644
add packages/flatpak.txt "$HOME/.config/bspwm/flatpak.txt" 644
# Retired project files are handled after Nemo is installed and configured.
# Cumulative, explicit list of retired project-owned files. Never infer deletions.
# Keep entries for machines that skip releases.
if [[ -f "$HOME/.config/autostart/Nextcloud.desktop" ]]; then
 add /dev/null "$HOME/.config/autostart/bspwm-nextcloud.desktop" remove
elif [[ -f "$HOME/.config/autostart/bspwm-nextcloud.desktop" ]]; then
 echo "KEEP legacy Nextcloud launcher: enable Nextcloud's own launch-on-startup setting first."
fi
echo "Checkout: $(git rev-parse --short HEAD)"
echo "Scope: managed user files, desktop tools, required Ubuntu APT packages and system Flatpaks."
missing_apt=()
while IFS= read -r pkg; do
 [[ -n "$pkg" ]] || continue
 if [[ $(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null) != installed ]]; then
  missing_apt+=("$pkg")
  echo "INSTALL missing APT package: $pkg"
 fi
done < packages/apt.txt
missing_flatpaks=()
if command -v flatpak >/dev/null; then
 while IFS= read -r app; do
  [[ -n "$app" ]] || continue
  if ! flatpak info --system "$app" >/dev/null 2>&1; then
   missing_flatpaks+=("$app")
   echo "INSTALL missing Flatpak: $app"
  fi
 done < packages/flatpak.txt
else
 echo "Flatpak not available; run the normal base setup before installing required Flatpaks."
fi
migration=no
legacy_packages=()
for pkg in thunar thunar-archive-plugin thunar-volman xfce4-helpers xarchiver; do
 if [[ $(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null) == installed ]]; then legacy_packages+=("$pkg"); fi
done
if [[ $(xdg-mime query default inode/directory) == thunar.desktop || -f "$HOME/.config/autostart/bspwm-thunar.desktop" || ${#legacy_packages[@]} -gt 0 ]]; then
 migration=yes
 echo "MIGRATE: Nemo defaults and retired Thunar/Xarchiver packages (separate consent after installation)."
 printf 'Legacy package: %s\n' "${legacy_packages[@]}"
fi
greeter_sources=(system/lightdm/91-reboot-appearance.conf system/lightdm/gtk.css)
greeter_targets=(/etc/lightdm/lightdm-gtk-greeter.conf.d/91-reboot-appearance.conf /var/lib/lightdm/.config/gtk-3.0/gtk.css)
greeter_pending=()
for i in "${!greeter_sources[@]}"; do
 greeter_target=${greeter_targets[i]}
 greeter_parent=${greeter_target%/*}
 if [[ -L $greeter_parent || -L ${greeter_parent%/*} || -L /var/lib/lightdm || -L $greeter_target || ( -e $greeter_target && ! -f $greeter_target ) ]]; then
  printf 'SKIP unusual LightDM destination: %s\n' "$greeter_target"
 elif [[ $i == 1 && ! -d /var/lib/lightdm ]]; then
  continue
 elif ! cmp -s "${greeter_sources[i]}" "$greeter_target"; then
  greeter_pending+=("$i")
  printf '\nLightDM appearance (system-wide): %s\n' "$greeter_target"
  greeter_current=/dev/null
  [[ ! -f $greeter_target ]] || greeter_current=$greeter_target
  diff -u -- "$greeter_current" "${greeter_sources[i]}" || [[ $? == 1 ]]
 fi
done
if (( ${#sources[@]} == 0 && ${#missing_apt[@]} == 0 && ${#missing_flatpaks[@]} == 0 )) && (( ${#greeter_pending[@]} == 0 )) && [[ $migration == no ]]; then echo "No pending managed file or package changes detected."; exit 0; fi
echo "${#sources[@]} file(s) differ:"
for i in "${!sources[@]}"; do
 if [[ "${modes[i]}" == remove ]]; then
  printf '\nREMOVE obsolete file: %s\n' "${targets[i]}"
 else
  printf '\n%s (mode %s)\n' "${targets[i]}" "${modes[i]}"
 fi
 if [[ -f "${targets[i]}" ]]; then
  diff -u -- "${targets[i]}" "${sources[i]}" || [[ $? == 1 ]]
 else
  diff -u -- /dev/null "${sources[i]}" || [[ $? == 1 ]]
 fi
done
[[ $dry == no ]] || { echo "Preview only; nothing changed."; exit 0; }
backup=
applied=0
for i in "${!sources[@]}"; do
 dest=${targets[i]}
 if [[ "${modes[i]}" == remove ]]; then
  printf 'Remove obsolete %s (back up first)? [y/N] ' "$dest"
 else
  printf 'Apply %s? [y/N] ' "$dest"
 fi
 read -r answer || break
 [[ $answer == y || $answer == Y || $answer == yes ]] || continue
 if [[ -z $backup ]]; then
  mkdir -p "$HOME/.config"
  backup=$(mktemp -d "$HOME/.config/bspwm-sync-backup.XXXXXXXX")
  chmod 700 "$backup"
 fi
 if [[ -f "$dest" ]]; then
  rel=${dest#"$HOME/"}
  mkdir -p "$backup/$(dirname "$rel")"
  cp -a -- "$dest" "$backup/$rel"
 else
  printf '%s\n' "$dest" >> "$backup/new-files.txt"
 fi
 if [[ "${modes[i]}" == remove ]]; then
  rm -- "$dest"
 else
  install -D -m "${modes[i]}" -- "${sources[i]}" "$dest"
 fi
 ((applied+=1))
done
echo "$applied file(s) updated."
if (( ${#missing_apt[@]} > 0 )); then
 printf 'Install %s missing APT package(s)? [y/N] ' "${#missing_apt[@]}"
 if read -r answer && [[ $answer == y || $answer == Y || $answer == yes ]]; then
  sudo apt update
  sudo apt install --no-remove --no-upgrade "${missing_apt[@]}"
  echo "APT installation command completed."
 else
  echo "APT installation skipped."
 fi
fi
if (( ${#greeter_pending[@]} > 0 )); then
 if [[ ! -r /usr/share/themes/Yaru-prussiangreen-dark/gtk-3.0/gtk.css ]]; then
  echo "LightDM appearance skipped: the Yaru dark GTK theme is missing."
 else
  printf 'Apply LightDM appearance (system-wide)? [y/N] '
  if read -r answer && [[ $answer == y || $answer == Y || $answer == yes ]]; then
   if [[ -z $backup ]]; then
    mkdir -p "$HOME/.config"
    backup=$(mktemp -d "$HOME/.config/bspwm-sync-backup.XXXXXXXX")
    chmod 700 "$backup"
   fi
   for i in "${greeter_pending[@]}"; do
    greeter_target=${greeter_targets[i]}
    if [[ -f $greeter_target ]]; then
     greeter_backup="$backup/system$greeter_target"
     mkdir -p -- "${greeter_backup%/*}"
     cp -p -- "$greeter_target" "$greeter_backup"
    else
     printf '%s\n' "$greeter_target" >> "$backup/new-files.txt"
    fi
    sudo install -D -m 644 -- "${greeter_sources[i]}" "$greeter_target"
   done
   echo "LightDM appearance updated. Reboot when ready to see the new login screen."
  fi
 fi
fi
installed=0
for app in "${missing_flatpaks[@]}"; do
 printf 'Install system Flatpak %s from Flathub? [y/N] ' "$app"
 read -r answer || break
 [[ $answer == y || $answer == Y || $answer == yes ]] || continue
 sudo flatpak install --system -y flathub "$app"
 ((installed+=1))
done
echo "$installed Flatpak application(s) installed."
if [[ $migration == yes ]]; then
 if (( applied != ${#sources[@]} )); then
  echo "Nemo migration deferred: not all managed changes were accepted."
 elif ! command -v nemo >/dev/null || ! command -v file-roller >/dev/null || [[ ! -r /usr/share/icons/Yaru-prussiangreen/index.theme ]]; then
  echo "Nemo migration deferred: required packages not installed."
 else
  printf 'Apply Nemo, File Roller and Yaru desktop defaults? [y/N] '
  if read -r answer && [[ $answer == y || $answer == Y || $answer == yes ]]; then
   if [[ -z $backup ]]; then
    mkdir -p "$HOME/.config"
    backup=$(mktemp -d "$HOME/.config/bspwm-sync-backup.XXXXXXXX")
    chmod 700 "$backup"
   fi
   for rel in .config/mimeapps.list .local/share/applications/mimeapps.list; do
    if [[ -f "$HOME/$rel" ]]; then
     mkdir -p "$backup/$(dirname "$rel")"
     cp -an -- "$HOME/$rel" "$backup/$rel"
    fi
   done
   for setting in 'org.nemo.desktop show-desktop-icons' 'org.cinnamon.desktop.default-applications.terminal exec' 'org.gnome.desktop.interface icon-theme'; do
    read -r schema key <<< "$setting"
    printf '%s %s %s\n' "$schema" "$key" "$(gsettings get "$schema" "$key")"
   done > "$backup/nemo-gsettings-before.txt"
   bash bin/desktop-file-manager-setup
   if [[ $(xdg-mime query default inode/directory) != nemo.desktop ]]; then
    echo "Nemo default not confirmed; legacy packages retained."
   else
    for rel in .config/autostart/bspwm-thunar.desktop .config/xfce4/helpers.rc; do
     dest="$HOME/$rel"
     [[ -f "$dest" && ! -L "$dest" ]] || continue
     # Only retire known, unchanged project files; preserve personal edits.
     case "$rel" in
      */bspwm-thunar.desktop) expected=$'[Desktop Entry]\nType=Application\nName=Thunar Daemon\nExec=thunar --daemon\nTerminal=false' ;;
      *) expected='TerminalEmulator=alacritty' ;;
     esac
     if [[ $(cat "$dest") != "$expected" ]]; then echo "KEEP modified legacy file: $dest"; continue; fi
     printf 'Back up and remove obsolete %s? [y/N] ' "$dest"
     if read -r answer && [[ $answer == y || $answer == Y || $answer == yes ]]; then
      mkdir -p "$backup/$(dirname "$rel")"
      cp -a -- "$dest" "$backup/$rel"
      rm -- "$dest"
     fi
    done
    if (( ${#legacy_packages[@]} > 0 )); then
     echo "Test Nemo and File Roller before removing legacy packages."
     printf 'Preview removal of only the listed legacy packages? [y/N] '
     if read -r answer && [[ $answer == y || $answer == Y || $answer == yes ]]; then
      sudo apt remove --simulate "${legacy_packages[@]}"
      echo "Review the preview; do not proceed if unrelated packages would be removed."
      printf 'Remove legacy packages now? [y/N] '
      if read -r answer && [[ $answer == y || $answer == Y || $answer == yes ]]; then
       sudo apt remove "${legacy_packages[@]}"
      fi
     fi
    fi
   fi
  fi
 fi
fi
if [[ -n $backup ]]; then echo "Backup: $backup"; echo "Log out and back in to apply desktop changes."; fi
