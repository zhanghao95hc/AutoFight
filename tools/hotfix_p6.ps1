# Test a description-only patch and then a stat change in a disposable project.
param([string]$Engine=$env:GODOT_471)
$ErrorActionPreference='Stop'
if(!$Engine){$Engine='E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe'}
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'qa-output\p6'
$stage=Join-Path $out ('hotfix-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path "$stage\qa-output\p6" |Out-Null
foreach($item in 'tests','src','project.godot','main.tscn'){
    Copy-Item -LiteralPath "$root\$item" -Destination $stage -Recurse
}
Copy-Item -LiteralPath "$out\compat" -Destination "$stage\qa-output\p6" -Recurse
function Invoke-AutoFightTextTest([string]$name,[string]$tag,[string]$extra){
    $log=Join-Path $stage ($tag+'.log')
    $params='--headless --path . --script res://tests/'+$name+'.gd --log-file "'+$log+'" '+$extra
    $job=Start-Process -FilePath $Engine -ArgumentList $params -WorkingDirectory $stage -WindowStyle Hidden -PassThru -Wait
    $lines=Get-Content -LiteralPath $log -Encoding UTF8
    if($job.ExitCode -or $lines -match '^(ERROR:|SCRIPT ERROR:|FAIL )' -or !($lines -match '(0 failures|failures=0)')){throw "See $log"}
    $lines|Where-Object {$_ -like 'IDS *'}
}
$encoding=New-Object System.Text.UTF8Encoding($false)
$source=Join-Path $stage 'src\core\roster.gd'
$text=[IO.File]::ReadAllText($source)
$description=$text.Replace('400%','400 %')
if($description -eq $text){throw 'Expected a tooltip'}
[IO.File]::WriteAllText($source,$description,$encoding)
Invoke-AutoFightTextTest 'p6_identity' 'description' ''
Invoke-AutoFightTextTest 'p6_compat' 'load' ''
$stat=$description.Replace('1080, 51, 48','1081, 51, 48')
if($stat -eq $description){throw 'Expected a health field'}
[IO.File]::WriteAllText($source,$stat,$encoding)
Invoke-AutoFightTextTest 'p6_identity' 'mechanics' '-- modified'
Write-Output 'P6 HOTFIX PASS text, old saves, combat stat change'
