@echo off
title NeXTSTEP 3.3 - SPARCstation 5 (do not close this window)
cd /d "%~dp0"
"%~dp0qemu\qemu-system-sparc.exe" -name "NeXTSTEP 3.3 - SPARCstation 5" ^
 -L qemu\share -bios qemu\share\openbios-sparc32 ^
 -machine SS-5 -accel tcg -m 64 -smp 1 -icount shift=0,sleep=off ^
 -boot order=c ^
 -drive file=disk\nextstep.raw,format=raw,cache=writethrough,if=scsi,bus=0,unit=0 ^
 -nic none -serial none -monitor none -audio none ^
 -display sdl ^
 %*
if errorlevel 1 (
  echo.
  echo QEMU ended with an error. The message is above.
  pause
)
