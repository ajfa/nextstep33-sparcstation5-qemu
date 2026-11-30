# Makes the self-contained Windows pack "NeXTSTEP 3.3 SPARCstation 5" and its .7z.
#   OPENSTEP_QEMU_DIR  extracted openstep-qemu Windows download (required)
#   NEXTSTEP_DISK      installed and configured raw disk, shut down cleanly (required)
#   NEXTSTEP_WORK      output directory (default: work)
#   SEVENZIP           7z.exe (default: 7-Zip in Program Files, else 7z on PATH)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$q = $env:OPENSTEP_QEMU_DIR
$disk = $env:NEXTSTEP_DISK
if (-not $q -or -not $disk) { throw 'Set OPENSTEP_QEMU_DIR and NEXTSTEP_DISK.' }
$work = if ($env:NEXTSTEP_WORK) { $env:NEXTSTEP_WORK } else { "$repo\work" }
$7z = $env:SEVENZIP
if (-not $7z) { $7z = "$env:ProgramFiles\7-Zip\7z.exe"; if (-not (Test-Path $7z)) { $7z = '7z' } }

$name = 'NeXTSTEP 3.3 SPARCstation 5'
$p = Join-Path $work $name
if (Test-Path $p) { throw "$p already exists; move it away first." }
New-Item -ItemType Directory -Force "$p\qemu\share","$p\qemu\licenses","$p\disk" | Out-Null

Copy-Item "$q\bin\qemu-system-sparc.exe","$q\bin\*.dll" "$p\qemu\"
Copy-Item "$q\share\qemu\openbios-sparc32","$q\share\qemu\QEMU,tcx.bin" "$p\qemu\share\"
Copy-Item "$q\licenses\qemu-COPYING","$q\licenses\qemu-COPYING.LIB","$q\licenses\openbios-COPYING" "$p\qemu\licenses\"
Copy-Item "$q\BUILD.json" "$p\qemu\"
Copy-Item "$repo\pack\start-nextstep.bat","$repo\pack\instructions.txt" "$p\"
Copy-Item $disk "$p\disk\nextstep.raw"

Push-Location "$p\disk"
& $7z a -t7z -mx=5 nextstep.7z nextstep.raw | Out-Null
& $7z t nextstep.7z | Out-Null
if ($LASTEXITCODE) { Pop-Location; throw 'disk backup failed the 7z test' }
Pop-Location

Push-Location $work
& $7z a -t7z -mx=5 "$name.7z" $name | Out-Null
& $7z t "$name.7z" | Out-Null
if ($LASTEXITCODE) { Pop-Location; throw 'pack failed the 7z test' }
Pop-Location
Get-Item (Join-Path $work "$name.7z") | Select-Object FullName, Length
