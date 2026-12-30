param(
    [string]$Engine = $env:GODOT_471,
    [switch]$Probe,
    [switch]$Legacy
)
$ErrorActionPreference = 'Stop'
if (-not $Engine) { $Engine='E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe' }
$root=Split-Path -Parent $PSScriptRoot
if($Legacy -and !$Probe){throw 'Use -Legacy only with the private QA build.'}
$base=git -C $root rev-parse HEAD
if($LASTEXITCODE){throw 'No source revision'}
if($Legacy){$base='c49d3825dc1257b10f0edcaa8c058cfda830ae1c'}
$prefix=if($Probe){'check'}else{'win64'}
$target=Join-Path $root ('qa-output\p6\'+$prefix+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
$stage=Join-Path $target 'stage'
$bin=Join-Path $target 'AutoFight'
New-Item -ItemType Directory -Path $stage,$bin | Out-Null
$utf8=New-Object System.Text.UTF8Encoding($false)
function Invoke-AutoFightBuildStep([string]$name,[string]$params){
    $log=Join-Path $target ($name+'.log')
    $job=Start-Process -WindowStyle Hidden -PassThru -Wait -WorkingDirectory $stage -FilePath $Engine -ArgumentList ('--headless --path . --log-file "'+$log+'" '+$params)
    if($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or (Get-Content -LiteralPath $log -Encoding UTF8 | Select-String -Pattern '^(ERROR|SCRIPT ERROR|FATAL):')){throw "Failed $name ($log)"}
}
# Build from a clean, explicit input set. No user data, logs or credentials.
if($Legacy){
    $old=Join-Path $target 'legacy.zip'
    git -C $root archive --format=zip -o $old $base -- assets src project.godot main.tscn
    if($LASTEXITCODE){throw 'Missing tagged baseline'}
    Expand-Archive -LiteralPath $old -DestinationPath $stage
}else{
    foreach($item in 'assets','src','project.godot','main.tscn'){
        Copy-Item -LiteralPath (Join-Path $root $item) -Destination $stage -Recurse
    }
}
Copy-Item -LiteralPath (Join-Path $root 'export_presets.cfg') -Destination $stage
# A text scene without a root ID gets a random node_ids value during packing.
# Pin that one metadata field in staging so identical inputs produce identical PCKs.
$scene=Join-Path $stage 'main.tscn'
$scn=[IO.File]::ReadAllText($scene).Replace('[node name="Expedition" type="Node"]','[node name="Expedition" type="Node" unique_id=740001]')
[IO.File]::WriteAllText($scene,$scn,$utf8)
$project=Join-Path $stage 'project.godot'
$body=[IO.File]::ReadAllText($project)
$data='AutoFight-Playtest'
if($Probe){
    $data='AutoFight-P6QA-'+(Split-Path -Leaf $target)
    Copy-Item -LiteralPath (Join-Path $root 'tests\p6_package.gd') -Destination $stage
    Copy-Item -LiteralPath (Join-Path $root 'tests\route_strategy.gd') -Destination $stage
    $body+="`n[autoload]`nPackageQA=""*res://p6_package.gd""`n"
}
$body=$body.Replace('config/custom_user_dir_name="AutoFight"',('config/custom_user_dir_name="'+$data+'"'))
if(!$body.Contains($data)){throw 'Missing playtest directory override'}
[IO.File]::WriteAllText($project,$body,$utf8)
$version=[regex]::Match($body,'config/version="([^"]+)"').Groups[1].Value
$source=@(Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName | ForEach-Object {
    if($_.Extension -notin '.gd','.tscn','.godot','.cfg','.gdshader','.uid','.import','.res','.ogg','.png','.md'){throw "Unexpected file $_"}
    $_.FullName.Substring($stage.Length+1)+' '+(Get-FileHash -LiteralPath $_.FullName).Hash
})
# Also identify the actual tools, distribution guide and launch templates.
$template=Join-Path $env:APPDATA 'Godot\export_templates\4.7.1.stable\windows_release_x86_64.exe'
$editor=Join-Path (Split-Path -Parent $Engine) 'Godot_v4.7.1-stable_win64.exe'
$known=@{
    $template='76269A403BB832599EDEEE4432A5B7A7E88C018EB5C9C798DFD8289359B0EC07'
    $editor='323F9C4CC5DB674E98815CDD8E69DA007D5EFC779ABEDC8C0E42883B7FDEA12A'
}
foreach($binary in $known.Keys|Sort-Object){
    if((Get-FileHash -LiteralPath $binary).Hash -ne $known[$binary]){throw "Unrecognized Godot release tool $binary"}
    $source+=('tools\'+(Split-Path -Leaf $binary)+' '+$known[$binary])
}
foreach($inputFile in 'tools\build_p6.ps1','tools\p6_notices.gd','tests\P6-Player.md'){
    $source+=($inputFile+' '+(Get-FileHash -LiteralPath (Join-Path $root $inputFile)).Hash)
}
$source | Set-Content -LiteralPath (Join-Path $target 'inputs.txt') -Encoding UTF8
$buildId=(Get-FileHash -LiteralPath (Join-Path $target 'inputs.txt')).Hash
Invoke-AutoFightBuildStep 'import' '--import'
$exe=Join-Path $bin 'AutoFight.exe'
Invoke-AutoFightBuildStep 'export' ('--export-release Windows64 "'+$exe+'"')
foreach($item in 'AutoFight.exe','AutoFight.pck'){if(!(Test-Path -LiteralPath (Join-Path $bin $item))){throw "Missing $item"}}
Copy-Item -LiteralPath (Join-Path $root 'tools\p6_notices.gd') -Destination $stage
Invoke-AutoFightBuildStep 'notices' ('--script res://p6_notices.gd -- "'+(Join-Path $bin 'NOTICES.txt')+'"')
if(!(Get-Content -LiteralPath (Join-Path $bin 'NOTICES.txt') -Encoding UTF8 -TotalCount 1).Contains('4.7.1-stable')){throw 'Expected Godot 4.7.1 stable'}
if(!$Probe -and (Select-String -Path (Join-Path $target 'export.log') -Pattern 'res://(tests/|tools/|qa-output/|p6_package|route_strategy)')){throw 'Unexpected test data in export'}
"AutoFight $version","Build $buildId","Base $base plus local changes","Godot 4.7.1.stable Windows x86_64","User data %APPDATA%\$data" |Set-Content -LiteralPath (Join-Path $bin 'BUILD.txt') -Encoding UTF8
Copy-Item -LiteralPath (Join-Path $root 'tests\P6-Player.md') -Destination (Join-Path $bin 'README.txt')
$manifest=Get-ChildItem -LiteralPath $bin -File | ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash+'  '+$_.Name }
$manifest | Set-Content -LiteralPath (Join-Path $bin 'SHA256SUMS.txt') -Encoding ASCII
if(!$Probe){
    Compress-Archive -LiteralPath $bin -DestinationPath (Join-Path $target "AutoFight-$version-win64.zip")
}
Write-Output $target
