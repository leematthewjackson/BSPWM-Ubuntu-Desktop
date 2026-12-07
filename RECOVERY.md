# Recovery

Use Ctrl+Alt+F3 for a TTY and log in as your normal sudo user.

- After base.sh, reboot and check nmcli device status (and nvidia-smi for NVIDIA) before running build.sh.
- If a package operation fails, read its terminal output and /var/log/apt/term.log. Check sudo dpkg --audit. Do not reboot halfway through a failed build.
- If the display manager is wrong, run sudo dpkg-reconfigure lightdm directly and choose lightdm. Check journalctl -b -u lightdm.
- To boot to console: sudo systemctl set-default multi-user.target; reboot. Restore graphical.target after fixing.
- Previous desktop configuration files are backed up under ~/.config/bspwm-desktop-backup.*.
- Networking follows Dux: original 00-installer-config.yaml or 50-cloud-init.yaml is backed up in /root with a .bak suffix. For rollback from local console, remove /etc/netplan/01-network-manager-all.yaml, restore original YAML, remove /etc/NetworkManager/conf.d/10-no-assume.conf if created by base.sh, restore original network service enablement, run sudo netplan generate and reboot. Inspect the original configuration before doing this. Use --keep-network for custom networking.
- Snap purge may remove Ubuntu Server metapackages; never run apt autoremove blindly. Review the Snap pin and metapackages before a release upgrade.
- If suspend/resume does not require a password, do not use the desktop for sensitive work until fixed.

No full system rollback is provided. Test on a fresh disposable installation.

## Post-Base checks and thermald on desktops

After Base and the first reboot, run:

```bash
nmcli device status
nvidia-smi  # NVIDIA machines only
systemctl --failed
systemctl is-active systemd-networkd
```

For the default NetworkManager setup, confirm Ethernet is connected and systemd-networkd is inactive. For custom networking (--keep-network), check the expected network configuration instead.

Tested on 6 December 2026: Ubuntu Server 26.10 on the Fujitsu ESPRIMO P556 (RTX 2060 SUPER). Base completed without script changes; Ethernet and NetworkManager worked after reboot, NVIDIA driver 620.73.04 recognised the GPU and systemd-networkd was inactive. The only failed service was thermald. This records Base testing only, not full desktop acceptance.

If thermald is listed as failed, inspect the current boot log:

```bash
sudo journalctl -b -u thermald --no-pager
```

On this desktop the log reported "Non mobile platform, exiting.." followed by "THD engine init failed". This was a platform rejection, not evidence of overheating. If the same reason is confirmed on a desktop where thermald is not required, it can be disabled locally:

```bash
sudo systemctl disable --now thermald
sudo systemctl reset-failed thermald
systemctl --failed
```

The Fujitsu then reported zero failed units. Do not disable thermald automatically or apply this workaround to laptops or other failures without investigation. This is a machine-specific choice, not an installer change. Continue with Build from the local console once the checks are satisfactory.

## Nemo migration

Sync backs up changed managed files and existing MIME associations and records previous GSettings values in `nemo-gsettings-before.txt`. Decline legacy package removal until Nemo, archive handling and terminal integration are verified. If necessary reinstall the former file manager and archive packages using APT, restore the backed-up files and previous GSettings values, then log out and back in. Never run autoremove automatically.
