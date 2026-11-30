# Runs a pack's start-nextstep.bat hidden: the SDL window is replaced by -display none and a
# monitor on TCP 4571 is added, then a screendump is saved every 5 s for $Secs seconds
# into $NEXTSTEP_WORK\captures\test-<seconds>.png. QEMU is left running for the shutdown test.
param([Parameter(Mandatory=$true)][string]$Pack, [int]$Secs = 200)
$mon = Join-Path $PSScriptRoot 'qemu-monitor.py'
$log = Join-Path (Split-Path -Parent $Pack) 'test-output.txt'
$cmd = '/c ""' + $Pack + '\start-nextstep.bat" -display none -monitor tcp:127.0.0.1:4571,server=on,wait=off > "' + $log + '" 2>&1 < nul"'
$p = Start-Process cmd.exe -ArgumentList $cmd -WindowStyle Hidden -PassThru
"cmd $($p.Id), output in $log"
$t0 = Get-Date
Start-Sleep 3
while (((Get-Date) - $t0).TotalSeconds -lt $Secs) {
  $t = [int]((Get-Date) - $t0).TotalSeconds
  python $mon shot ("test-{0:d3}" -f $t) | Out-Null
  Start-Sleep 4
}
