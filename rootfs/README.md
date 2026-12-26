# Rootfs overlay notes (fogo)

`etc/conf.d/tqftpserv` enables verbose logging (`tqftpserv -d`) under OpenRC.
The upstream `tqftpserv` source already supports `-d`; no patch to the binary
is required if your package build includes the current source.

Install on the phone as root:

```sh
install -Dm644 rootfs/etc/conf.d/tqftpserv /etc/conf.d/tqftpserv
rc-service tqftpserv restart
```

Keep verbose `tqftpserv` enabled while the modem is in use: the r11 kernel
firmware bring-up depends on it serving `/readwrite/mcfg.tmp` and the other
TFTP requests reliably.
