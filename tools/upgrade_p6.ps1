param([string]$Engine=$env:GODOT_471, [string]$Previous, [string]$Candidate)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
if(!$Previous){$Previous=& "$PSScriptRoot\build_p6.ps1" -Engine $Engine -Probe -Legacy}
if(!$Candidate){$Candidate=& "$PSScriptRoot\build_p6.ps1" -Engine $Engine -Probe}
function Get-AutoFightTestData([string]$Built){
    $key=Split-Path -Leaf $Built
    if($key -notmatch '^check-\d{8}-\d{6}-\d{3}$'){throw 'Only new private QA exports can be used'}
    $slot='AutoFight-P6QA-'+$key
    if(!(Select-String -LiteralPath "$Built\AutoFight\BUILD.txt" -SimpleMatch $slot)){throw 'Incorrect data slot'}
    return (Join-Path $env:APPDATA $slot)
}
function Invoke-AutoFightUpgrade([string]$Built,[string]$Step){
    $log=Join-Path $Built ($Step+'.log')
    $job=Start-Process -WindowStyle Hidden -Wait -PassThru -WorkingDirectory "$Built\AutoFight" -FilePath "$Built\AutoFight\AutoFight.exe" -ArgumentList ('--resolution 1280x720 --quit-after 900 --log-file "'+$log+'" -- '+$Step)
    $lines=Get-Content -LiteralPath $log -Encoding utf8
    if($job.ExitCode -ne 0 -or $lines -match '^(ERROR:|SCRIPT ERROR:|FAIL )' -or !($lines -match ('^PASS '+$Step))){throw "Failed $Step. See $log"}
    $lines|Select-Object -Last 1
}
$oldData=Get-AutoFightTestData $Previous
$newData=Get-AutoFightTestData $Candidate
$fixture=Join-Path $root 'qa-output\p6\compat\journey-0.5-prep'
if(!(Test-Path -LiteralPath $fixture -PathType Leaf)){throw 'Run tools\compat_p6.ps1 first'}
$backup=Join-Path $Candidate 'synthetic-backup'
New-Item -ItemType Directory -Path $backup -Force | Out-Null
if(!(Test-Path -LiteralPath "$backup\expedition.v2")){Copy-Item -LiteralPath $fixture -Destination "$backup\expedition.v2"}
if((Get-FileHash $fixture).Hash -ne (Get-FileHash "$backup\expedition.v2").Hash){throw 'Fixture mismatch'}
function Copy-AutoFightFixture([string]$slot,[string]$label){
    $stage=Join-Path $Candidate ('copy-'+$label)
    & "$PSScriptRoot\copy_p6_save.ps1" -Source $backup -Destination $stage
    New-Item -ItemType Directory -Path $slot -Force|Out-Null
    [IO.File]::Copy("$stage\expedition.v2","$slot\expedition.v2",$false)
}
Copy-AutoFightFixture $newData 'current'
Invoke-AutoFightUpgrade $Candidate 'upgrade'
Copy-AutoFightFixture $oldData 'prior'
Invoke-AutoFightUpgrade $Previous 'rollback'
Invoke-AutoFightUpgrade $Candidate 'reopen'
if((Get-FileHash $fixture).Hash -ne (Get-FileHash "$oldData\expedition.v2").Hash){throw 'Rollback data changed'}
Write-Output "UPGRADE PASS $Previous -> $Candidate"
