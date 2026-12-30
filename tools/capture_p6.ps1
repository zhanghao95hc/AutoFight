# Optional. Render a silent gameplay clip in the private release build.
param([string]$Engine=$env:GODOT_471)
$ErrorActionPreference='Stop'
$encoder=(Get-Command ffmpeg).Source
$dir=& "$PSScriptRoot\build_p6.ps1" -Engine $Engine -Probe
Write-Output $dir
$log=Join-Path $dir 'material.log'
$job=Start-Process -FilePath "$dir\AutoFight\AutoFight.exe" -WorkingDirectory "$dir\AutoFight" -WindowStyle Hidden -PassThru -Wait -ArgumentList ('--resolution 1920x1080 --fixed-fps 30 --quit-after 9000 --log-file "'+$log+'" -- material')
$lines=Get-Content -LiteralPath $log -Encoding UTF8
if($job.ExitCode -or !($lines -match '^PASS material') -or $lines -match '^(ERROR:|SCRIPT ERROR:|FAIL )'){throw "Material failed: $log"}
$lines|Select-Object -Last 1
& $encoder -hide_banner -loglevel error -nostdin -framerate 30 -i "$dir\frames\%04d.jpg" -an -c:v libx264 -preset fast -pix_fmt yuv420p -crf 16 -movflags +faststart "$dir\AutoFight-0.7.0.mp4"
if($LASTEXITCODE){throw 'Encoding failed'}
Write-Output 'P6 MATERIAL DONE'
