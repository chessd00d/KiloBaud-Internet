# Backup and recovery

Save a private backup before installing. The installer operates on a fresh configuration. It cannot migrate r3 installations. Use a separate rollback plan for any existing setup.

## Files to protect

The installer registers configuration, startup script, PPP peer, modem settings, generated profiles, PAP rule, proxy rollback state, the local APK and a self-contained recovery installer with the OpenWrt backup list. The base system normally saves the firewall and network configuration. Verify that these are present in your actual archive. Keep backup files off the router and out of Git. A full OpenWrt archive can contain sensitive system files.

```sh
sysupgrade -l | grep -E 'tcpser|kilobaud|config/firewall|config/network'
sysupgrade -b /tmp/private-backup.tar.gz
tar -tzf /tmp/private-backup.tar.gz
```

Use the standard backup facilities only on an appropriate system. A RAM-only root can refuse `sysupgrade -b`. The offline lab separately checks the listed files and builds a test tar archive. The APK database, normal package dependencies and boot symlinks are distinct from the user configuration. Verify them after any recovery.

## Reinstall the modem after restoring configuration

For the same board and compatible 25.12.7 installation, restore only from your trusted backup. Keep the line idle, stop any running service, then use the recovery copy. Do not copy a kernel module between targets. Standard dependencies require corresponding package feeds.

```sh
cd /etc/tcpser/recovery
sh install.sh restore
sh install.sh check
/etc/init.d/tcpser enabled
```

Check the selected upstream and reserved address again. Re-enable and start the service only if desired. The restore action expects the saved files to exist. Rebuilding an entire system from a damaged archive is outside its scope.

## Removal

Hang up first. Save a private backup. Run from the **extracted kit directory** and stop the service. Remove the Proxy ARP profile first if it was applied.

```sh
/etc/init.d/tcpser stop
sh install.sh proxyarp remove
KILOBAUD_REMOVE=yes sh install.sh uninstall
```

The removal command is explicit. It disables the service, saves a private copy under `/etc/kilobaud-saved-<pid>`, removes the modem package and detaches the ISP files. It leaves standard packages and the saved copy in place. Move that copy to secure storage if required. It may contain network settings and credentials. If a rollback refuses changed files, compare the originals in `/etc/tcpser/proxy/` with the current files. Never overwrite later firewall work blindly.
