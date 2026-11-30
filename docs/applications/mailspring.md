# Mailspring (optional)

Tested on Reboot Desktop, iMac, 30 November 2026, with Mailspring Flatpak 1.26.2. This application is not part of the standard build or sync package manifest.

## Install

```bash
sudo flatpak install --system flathub com.getmailspring.Mailspring
```

## Password Management Error

On the tested installation, GNOME Keyring was running and could store and retrieve a test secret, but Mailspring could not access it. Forcing the Libsecret backend alone did not resolve the error. Flatpak's reported session bus policy did not include direct access to org.freedesktop.secrets.

Quit Mailspring completely, including its tray icon, and test:

```bash
flatpak run --talk-name=org.freedesktop.secrets com.getmailspring.Mailspring --password-store=gnome-libsecret
```

This combined command resolved the error on the tested machine. It makes no persistent permission change.

## Persistent permission (if needed)

```bash
flatpak override --user --talk-name=org.freedesktop.secrets com.getmailspring.Mailspring
```

Launch normally from Rofi. If the backend still needs forcing, quit Mailspring and use:

```bash
flatpak run com.getmailspring.Mailspring --password-store=gnome-libsecret
```

The combined temporary command was confirmed working; normal launching with the persistent override alone has not yet been confirmed.

The override grants this application direct access to the session keyring, broader than portal-mediated access. Only grant it if you trust the application. To remove this specific permission override:

```bash
flatpak override --user --no-talk-name=org.freedesktop.secrets com.getmailspring.Mailspring
```

This explicitly denies the direct bus permission without resetting unrelated overrides.

## References

- [Mailspring password management troubleshooting](https://www.getmailspring.com/docs/password-management-error)
- [Flatpak command reference](https://docs.flatpak.org/en/latest/flatpak-command-reference.html)

No changes to the Reboot Desktop keyring, system packages or other applications are needed for the tested fix.
