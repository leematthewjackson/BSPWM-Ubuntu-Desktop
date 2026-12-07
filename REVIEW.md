# Hardware acceptance

Use a fresh disposable Ubuntu Server 26.04 installation, with the user's existing installer choices. The base follows the working Dux setup. No custom output logging or OS regional configuration. Select LightDM if prompted. Test base.sh from a local console, reboot, networking and NVIDIA (nvidia-smi), then build.sh, reboot and login. Test keyboard layout, window shortcuts, wallpaper, clipboard, screenshot, sound, Bluetooth, printing, Polkit, keyring, Flatpak dialogs and suspend/resume locking. Run desktop-doctor. Record real failures; do not add speculative changes or new features. Optional vendor installers remain separate. Never run apt autoremove automatically. No production readiness claimed before successful testing.

## Ubuntu 26.10 installation test (6 December 2026)

Hardware: Fujitsu ESPRIMO P556, Intel Core i7-6700, NVIDIA RTX 2060 SUPER 8 GB. Fresh Ubuntu Server 26.10 installation. Base and Build completed without installer changes; both reboots and BSPWM login succeeded.

- Ethernet and NetworkManager working, systemd-networkd inactive, NVIDIA driver 620.73.04 recognised GPU.
- All required APT and Flatpak manifest entries and checked executables present. Native Mozilla Firefox installed with Ubuntu Snap transitional package pinned out.
- LightDM, CUPS, core desktop processes, keyring and desktop portal present. Audio devices and network printer detected; actual playback and printing not confirmed. Bluetooth service inactive; hardware/functionality not verified.
- One HDMI display and ten workspaces detected. XFCE Power Manager running (PID 2604); the original Doctor check was a false negative due to the 15-character process-name limit. Doctor corrected to match its command line.
- After the machine-specific thermald workaround in RECOVERY.md, systemctl --failed reported zero failed units. dpkg --audit and the user error journal produced no output.
- System journal: SGX/TDX unsupported notices; ACPI firmware thermal-zone method errors (monitor thermal and power behaviour); Malcontent D-Bus service username errors (cause not independently verified); transient autorandr start-limit-hit followed by successful execution; LightDM gkr-pam warning followed by running keyring; Bluetooth OBEX address-book warnings. No further workaround applied.
- Firefox default browser points to a generated Firefox desktop entry. Firefox launch and sign-in confirmed by user.

Post-install diagnostics:

```bash
desktop-doctor
systemctl --failed
sudo dpkg --audit
sudo journalctl -b -p err --no-pager
journalctl --user -b -p err --no-pager
pgrep -af xfce4-power-manager
sudo journalctl -b -u autorandr --no-pager
```

Result: successful installation and initial diagnostics on this hardware, not full hardware acceptance or release-upgrade validation. Manual tests above remain outstanding unless separately recorded, especially authentication, keyring unlock, screen locking on resume, audio playback, printing, Bluetooth, screen sharing and display hotplug. No installer changes justified by this test.

## Nemo and Yaru acceptance tests (pending)

On Ubuntu 26.04 LTS and 26.10: preview sync, install required packages, apply Nemo defaults, log out/in, check Super+Shift+F, folder opening, Open in Terminal (Alacritty in correct directory), ZIP creation/extraction, Yaru Prussian Green, unchanged wallpaper and absence of a desktop icon window. Test network shares separately; Nemo is not expected to fix SMB transport failures. Verify repeat sync and Desktop Doctor. Only remove old packages after successful tests; review APT removal preview.

## Panel and typography acceptance (pending)

On 26.04 LTS and 26.10, verify bar reservation, tray, monitor placement, workspace navigation, calendar and Controls, Escape/focus dismissal, mute and volume, laptop brightness (absent on desktops without backlight), media controls, settings launch and existing power confirmations. Confirm Inter is selected and terminal font and DPI unchanged. Repeat sync. No runtime test claimed yet.
