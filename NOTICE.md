# Notice

## openstep-qemu, QEMU and OpenBIOS

The launcher and scripts here run the Windows build of openstep-qemu
(<https://github.com/ostrich/openstep-qemu>), which is QEMU 11.1.1 with
patches, under GPL-2.0. QEMU is Copyright (c) 2003-2026 Fabrice Bellard and the
QEMU Project developers. The bundled SPARC firmware is a patched OpenBIOS,
under GPL-2.0. This repository contains none of their files except the
GPL-2.0 text in `LICENSE`.

## NeXTSTEP

NeXTSTEP 3.3 is software of NeXT Computer, Inc. This repository does not
contain it, and the scripts do not download it.

## Windows packs

A pack made with `scripts/make-pack.ps1` carries `qemu-system-sparc.exe`, the
OpenBIOS and TCX firmware, and the DLLs from the openstep-qemu download (GLib,
pixman, SDL2, zlib, zstd and others, as built by MSYS2), each under its own
license; their licenses travel in the pack's `qemu\licenses\` folder and their
sources are available from the openstep-qemu and MSYS2 projects
(<https://packages.msys2.org>). It also carries a NeXTSTEP disk image, which
is not free software and must not be redistributed without the rights to do so.
