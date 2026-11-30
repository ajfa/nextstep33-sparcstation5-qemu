# Starts openstep-qemu's SPARCstation 5 hidden, with no display and the monitor on TCP 4571,
# for driving the install and the tests with qemu-monitor.py.
#   OPENSTEP_QEMU_DIR  extracted openstep-qemu Windows download (required)
#   NEXTSTEP_DISK      raw disk image            (default: work\nextstep.raw)
#   NEXTSTEP_ISO       NEXTSTEP 3.3 RISC CD image (needed with -Cd)
#   NEXTSTEP_WORK      logs and captures         (default: work)
# -Cd attaches the CD read-only at SCSI target 2; -FromCd also boots from it.
# Extra arguments go to QEMU, e.g. -icount 'shift=0,sleep=off' (quote it: PowerShell splits on commas).
param([switch]$Cd, [switch]$FromCd, [Parameter(ValueFromRemainingArguments=$true)][string[]]$Extra)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$q = $env:OPENSTEP_QEMU_DIR
if (-not $q) { throw 'Set OPENSTEP_QEMU_DIR to the extracted openstep-qemu Windows download.' }
$work = if ($env:NEXTSTEP_WORK) { $env:NEXTSTEP_WORK } else { "$repo\work" }
$disk = if ($env:NEXTSTEP_DISK) { $env:NEXTSTEP_DISK } else { "$work\nextstep.raw" }
New-Item -ItemType Directory -Force $work | Out-Null
$a = @('-L',"$q\share\qemu",'-bios',"$q\share\qemu\openbios-sparc32",
 '-machine','SS-5','-accel','tcg','-m','64','-smp','1',
 '-drive',"file=$disk,format=raw,cache=writethrough,if=scsi,bus=0,unit=0",
 '-nic','none','-serial','none','-display','none','-audio','none',
 '-monitor','tcp:127.0.0.1:4571,server=on,wait=off')
if ($Cd -or $FromCd) {
  if (-not $env:NEXTSTEP_ISO) { throw 'Set NEXTSTEP_ISO to the NEXTSTEP 3.3 RISC CD image.' }
  $a += @('-drive',"file=$($env:NEXTSTEP_ISO),format=raw,if=scsi,bus=0,unit=2,media=cdrom,readonly=on")
}
if ($FromCd) { $a += @('-boot','order=d') } else { $a += @('-boot','order=c') }
if ($Extra) { $a += $Extra }
# Start-Process joins the arguments without quoting them: quote those with spaces
$line = ($a | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
$p = Start-Process "$q\bin\qemu-system-sparc.exe" -WorkingDirectory $work -WindowStyle Hidden -PassThru `
  -ArgumentList $line -RedirectStandardError "$work\qemu.err" -RedirectStandardOutput "$work\qemu.out"
$p.Id | Set-Content -Encoding ascii "$work\qemu.pid"
"qemu $($p.Id)"
