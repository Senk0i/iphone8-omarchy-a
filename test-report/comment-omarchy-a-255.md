Still present on an **iPhone 8 (GSM, D201)** with Omarchy A 0.6.2 (`omarchy-a` 0.6.2-1, kernel package `linux-orchard-apple-16k` 0.4.5-1). Hardware report: OrchardLinux/orchard#928

The cause on this image:

- SSH is served by **dropbear** (`orchard-ssh.service`). Its SFTP subsystem path is compiled in as `/usr/libexec/sftp-server`, so there's no `sshd_config` to change:
  ```
  $ strings /usr/bin/dropbear | grep libexec
  /usr/libexec/sftp-server
  $ ls /usr/libexec/sftp-server
  ls: cannot access '/usr/libexec/sftp-server': No such file or directory
  ```
- `openssh` isn't installed, so there's no `sftp-server` anywhere and no `scp` on the device. Modern `scp` uses SFTP by default, so `scp` and `sftp` from a host both fail.

**Workaround, confirmed** with `scp` from a NixOS host (100 %, file intact):

```
sudo pacman -S --needed openssh
sudo ln -sf /usr/lib/ssh/sftp-server /usr/libexec/sftp-server
```

No restart is needed, because dropbear starts the subsystem per session. Installing `openssh` leaves `sshd.service` disabled, so it doesn't conflict with dropbear on port 22.

Possible fix: ship `openssh`'s `sftp-server` in the image (e.g. depend on `openssh`) and link it at dropbear's path, or build dropbear with `SFTPSERVER_PATH="/usr/lib/ssh/sftp-server"`.
