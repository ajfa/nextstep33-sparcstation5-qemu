# nextstep33-sparcstation5-qemu

NeXTSTEP 3.3 (February 1995) for SPARC, installed from the original CD on an
emulated Sun SPARCstation 5, on Windows. It uses the Windows build of
[openstep-qemu](https://github.com/ostrich/openstep-qemu), the QEMU 11.1.1
by GitHub user ostrich with fixes for NeXTSTEP and OPENSTEP. This repository adds what was
needed on top of it: a QEMU option the SPARC launcher lacks, two changes inside
the guest so it boots without stopping, the scripts that drove the install
headless, and the scripts that make a self-contained Windows pack.

Plain QEMU hangs while installing NeXTSTEP on a SPARCstation 5
([QEMU issue 2620](https://gitlab.com/qemu-project/qemu/-/issues/2620)).
openstep-qemu fixes the ESP SCSI timing, TCX blits, the microSPARC-II PTE width
and OpenBIOS; see its [patch notes](https://github.com/ostrich/openstep-qemu/blob/master/docs/patches.md).

## What this adds

| | |
|---|---|
| `-icount shift=0,sleep=off` | Without it the installed system sometimes hangs at boot while the kernel probes `sd0`: after `sd0: QEMU QEMU HARDDISK 2.5+` nothing more is printed and the CPU spins at `f00c944c` on a word holding `ff000000`. With it, every boot got past the probe. openstep-qemu documents the option for OPENSTEP 4.2 on SPARC; NEXTSTEP 3.3 needs it too. |
| `guest/configure-guest.txt` | `/etc/hostconfig` with a fixed name and address, and the `serves` property removed from `/machines/broadcasthost` in NetInfo. Without them every boot waits for a BOOTP server (Ctrl-C) and then for a parent NetInfo server (`c`). |
| `pack/` | The Windows launcher, with the SDL display, and the pack's `instructions.txt`. |
| `scripts/make-pack.ps1` | Builds the pack: QEMU with its DLLs and firmware, the disk, a `.7z` backup of the disk, and the whole pack as `.7z`. |
| `scripts/start-rig.ps1`, `scripts/qemu-monitor.py` | Run QEMU hidden with the monitor on TCP 4571 and drive it: screendumps to PNG, keys, and exact mouse clicks. The whole install below was done with them, without a window. |
| `scripts/test-pack.ps1` | Starts a pack's launcher hidden (`-display none` and a TCP monitor appended) and saves a screendump every 5 seconds. |

## Not included

- NeXTSTEP 3.3 is NeXT software. You need the CD image of NEXTSTEP 3.3 for HP
  PA-RISC and Sun SPARC (volume label `NEXTSTEP_3.3risc`, 369,569,792 bytes).
- openstep-qemu's binaries: download
  `openstep-qemu-11.1.1-44cbe18-windows-x86_64.zip` from its
  [master-build release](https://github.com/ostrich/openstep-qemu/releases/tag/master-build)
  (SHA-256 `92fa572d458ddf4c7c8e8f85409ad1f7f840786146cfeb7e4aa22eb070e4fbbe`) and
  extract it. The release is rolling; other builds were not tried.

## Installing, as it was done

Set the environment, then create a 2 GB disk:

```powershell
$env:OPENSTEP_QEMU_DIR = "<extracted openstep-qemu download>"
$env:NEXTSTEP_ISO = "<NEXTSTEP 3.3 RISC CD image>"
New-Item -ItemType Directory work | Out-Null
& "$env:OPENSTEP_QEMU_DIR\bin\qemu-img.exe" create -f raw work\nextstep.raw 2G
```

1. `scripts\start-rig.ps1 -FromCd`. At the language menu type `1` (English,
   USA keyboard), then `1` to prepare the install, `1` to install on the SCSI
   disk at target 0, `1` to start. The base copy took 2.5 minutes. Press
   Return to restart.
2. The machine boots the CD again. At its `boot:` prompt stop QEMU
   (`python scripts\qemu-monitor.py cmd quit`; the disk is not in use yet) and
   start from the disk with the CD still attached:
   `scripts\start-rig.ps1 -Cd -icount 'shift=0,sleep=off'`.
3. It stops at `No response from network configuration server`: send
   `python scripts\qemu-monitor.py key ctrl-c`.
4. "Summary of Devices": Save. "Install NEXTSTEP": everything was left
   selected (403 MB) and installed in about 7 minutes. Restart.
5. Ctrl-C again at "Configuring network", then English and USA on the welcome
   screen. It logs in as `me` and shows Workspace.
6. Apply `guest/configure-guest.txt` in Terminal. Shut down with Workspace,
   Log Out, Power Off; wait for `System shutdown. It's safe to turn off the
   computer.`, then `quit` in the monitor.

`python scripts\qemu-monitor.py bootv` types `-v` at the `boot:` prompt for
the verbose console, which is how the `sd0` hang and the network waits were
told apart.

## Making the pack

```powershell
$env:OPENSTEP_QEMU_DIR = "<extracted openstep-qemu download>"
$env:NEXTSTEP_DISK = "work\nextstep.raw"
scripts\make-pack.ps1
```

It writes `work\NeXTSTEP 3.3 SPARCstation 5\` and its `.7z` (about 120 MB;
the 2 GB disk compresses to 57 MB). The pack runs on a Windows without MSYS2.
Its `instructions.txt` explains how to use it.

## Tested

On Windows 11, headless (`-display none` and screendumps):

- install from the CD as above, then boot from the disk without the CD;
- from an extracted pack, Workspace in about 1 minute 45 seconds with no key
  presses, Chess from Demos drawn in color, Terminal, `su`;
- Power Off from the Workspace menu reaches `System shutdown` in 15 to 19
  seconds, and the next boot reports `/dev/rsd0a: file system clean`.

Not tested: the SDL window itself, releasing the mouse with Ctrl+Alt+G, a
physical keyboard, and the Command-key shortcuts.

## Known limits

- The kernel prints `WARNING: preposterous time in Real Time Clock` and keeps
  the last saved date (February 1995). Starting QEMU with
  `-rtc base=1998-...` did not change that.
- Power Off does not stop QEMU; close its window afterwards.
- The machine has no network: `-nic none` leaves the built-in Lance without a
  peer, and QEMU prints `warning: nic lance.0 has no peer`.

## Where to look

- [openstep-qemu](https://github.com/ostrich/openstep-qemu): its
  [RISC guide](https://github.com/ostrich/openstep-qemu/blob/master/docs/risc.md)
  explains the SPARC and HP 715 fixes and how they were validated.
- [Installing NeXTSTEP 3.3 SPARC in QEMU on Linux](https://www.hifialex.com/post/installing-nextstep-3-3-sparc-in-qemu-on-linux)
  by hifialex: the route on QEMU 7.2, and the NetInfo `serves` fix used here.

## License

GPL-2.0, the license of QEMU. See `LICENSE` and `NOTICE.md`.

## AI assistance

Written with the help of Claude (Anthropic).
