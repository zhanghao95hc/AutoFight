param([string]$Engine=$env:GODOT_471)
$ErrorActionPreference='Stop'
if(!$Engine){$Engine='E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe'}
$root=Split-Path -Parent $PSScriptRoot
$dir=& "$PSScriptRoot\build_p6.ps1" -Engine $Engine -Probe
Write-Output $dir
$log=Join-Path $dir 'sample.log'
$sample=Join-Path $dir 'sample.dat'
$job=Start-Process -FilePath $Engine -WorkingDirectory $root -WindowStyle Hidden -PassThru -Wait -ArgumentList ('--headless --path . --log-file "'+$log+'" --script res://tests/p6_samples.gd -- "'+$sample+'"')
if($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath $sample) -or (Get-Content $log|Select-String '^(ERROR:|FAIL |SCRIPT ERROR:)')){throw "Invalid golden samples $log"}
function Invoke-AutoFightProbe([string]$kind,[string]$size){
    $log=Join-Path $dir ($kind+'-'+$size+'.log')
    $flags=('--resolution '+$size+' --quit-after 24000 --log-file "'+$log+'" -- '+$kind)
    $app=Start-Process -FilePath "$dir\AutoFight\AutoFight.exe" -WorkingDirectory "$dir\AutoFight" -WindowStyle Hidden -Wait -PassThru -ArgumentList $flags
    $lines=Get-Content -LiteralPath $log -Encoding UTF8
    if($app.ExitCode -ne 0 -or !($lines -match ('^PASS '+$kind)) -or $lines -match '^(ERROR:|FAIL |SCRIPT ERROR:)'){throw "Probe failed in $log"}
    $lines | Where-Object {$_ -match '^(COLD |PASS |P6 QA )'}
}
Invoke-AutoFightProbe 'create' '1280x720'
Invoke-AutoFightProbe 'resume' '1920x1080'
foreach($size in '1280x720','1920x1080','2560x1440'){Invoke-AutoFightProbe 'cold' $size}
Write-Output 'P6 PROBE DONE'
