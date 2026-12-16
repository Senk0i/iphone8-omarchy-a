<!-- Title: scp/SFTP don't work: dropbear's /usr/libexec/sftp-server doesn't exist and scp isn't installed -->

## Summary

`scp` and `sftp` from a host computer fail against the device:

- SSH is served by **dropbear** (`orchard-ssh.service`, "keys only"). Its SFTP subsystem path is compiled in as **`/usr/libexec/sftp-server`**, which doesn't exist on the image.
- `scp` isn't installed. The `openssh` package isn't installed at all.

Modern `scp` uses the SFTP protocol by default, so both copy tools are broken out of the box.

## Environment

- iPhone 8 (GSM, D201, `iPhone10,4`), Omarchy A `0.6.2` (`/usr/share/omarchy/version`: `4.6.0-rc1`)
- Kernel `7.3.0-rc1-orchard-apple-16k`
- Hardware report: OrchardLinux/orchard#`<N>`

## Evidence

```
$ strings /usr/bin/dropbear | grep libexec
/usr/libexec/sftp-server
$ ls /usr/libexec/sftp-server
ls: cannot access '/usr/libexec/sftp-server': No such file or directory
$ pacman -Q openssh
error: package 'openssh' was not found
```

There's no `sshd_config` to edit: the subsystem path is built into dropbear.

## Workaround

```
sudo pacman -Sy --needed openssh          # provides scp, sftp and /usr/lib/ssh/sftp-server
sudo ln -sf /usr/lib/ssh/sftp-server /usr/libexec/sftp-server
```

No restart is needed, because dropbear starts the subsystem fresh for each session. After the workaround, `/usr/libexec/sftp-server` answers an `SSH_FXP_INIT` with `SSH_FXP_VERSION 3` on the device. Installing `openssh` leaves `sshd.service` disabled, so it doesn't conflict with dropbear on port 22.

**Confirmed from the host:** after the workaround, `scp` from the NixOS laptop to the device completes (100 %) and the file arrives intact.

## Suggested fix

Ship `openssh`'s `sftp-server` (and preferably `scp`) in the image and link it at dropbear's compiled-in path, or build dropbear with `SFTPSERVER_PATH="/usr/lib/ssh/sftp-server"`.
