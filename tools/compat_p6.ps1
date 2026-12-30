param([string]$Engine=$env:GODOT_471)
$ErrorActionPreference='Stop'
if(!$Engine){$Engine='E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe'}
$ref='c49d3825dc1257b10f0edcaa8c058cfda830ae1c'
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'qa-output\p6'
$work=Join-Path $out ('legacy-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
$repo=Join-Path $work 'baseline'
$zip=Join-Path $work 'old.zip'
New-Item -ItemType Directory -Path $repo |Out-Null
# Archive the approved sources only. The working tree and git index are untouched.
git -C $root archive --format=zip -o $zip $ref -- project.godot main.tscn src tests
if($LASTEXITCODE){throw 'Need c49d382 locally to record legacy fixtures.'}
Expand-Archive -LiteralPath $zip -DestinationPath $repo
New-Item -ItemType File -Path (Join-Path $work '.gdignore')|Out-Null
Copy-Item -LiteralPath (Join-Path $root 'tests\p6_compat.gd') -Destination (Join-Path $repo 'tests')
$log=Join-Path $work 'record.log'
$job=Start-Process -FilePath $Engine -WorkingDirectory $repo -WindowStyle Hidden -PassThru -Wait -ArgumentList ('--headless --path . --log-file "'+$log+'" --script res://tests/p6_compat.gd -- record')
if($job.ExitCode -ne 0 -or !(Test-Path $log) -or (Get-Content $log -Encoding UTF8 | Select-String '^(ERROR:|SCRIPT ERROR:|FAIL )')){throw "Recording failed. Check $log"}
$compat=Join-Path $out 'compat'
New-Item -ItemType Directory -Path $compat -Force|Out-Null
$from=Join-Path $repo 'qa-output\p6\compat'
$manifest=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $from 'index.json')|ConvertFrom-Json
$keys=@($manifest.PSObject.Properties.Name)
if($keys.Count -lt 13){throw 'Incomplete fixtures'}
foreach($name in $keys+'index.json'){
    if($name -notmatch '^(journey-0\.[35]-[a-z-]+|v1|index\.json)$'){throw 'Invalid fixture name'}
    Copy-Item -LiteralPath (Join-Path $from $name) -Destination $compat -Force
}
Write-Output "Recorded $($keys.Count) fixtures from $ref. Source data in $work"
