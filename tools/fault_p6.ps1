# Hold a single test file open, then interrupt only our private QA executable.
param([string]$Engine=$env:GODOT_471)
$ErrorActionPreference='Stop'
$dir=& "$PSScriptRoot\build_p6.ps1" -Engine $Engine -Probe
Write-Output $dir
$tag=Split-Path -Leaf $dir
if($tag -notmatch '^check-\d{8}-\d{6}-\d{3}$'){throw 'Expected a new QA export'}
$slot="AutoFight-P6QA-$tag"
if(!(Select-String -LiteralPath "$dir\AutoFight\BUILD.txt" -SimpleMatch $slot)){throw 'Wrong export'}
$profileDir=Join-Path $env:APPDATA $slot
if((Test-Path -Path "$profileDir\expedition*") -or (Test-Path -LiteralPath "$profileDir\active-session")){throw 'Expected an empty test slot'}
New-Item -ItemType Directory -Force -Path $profileDir|Out-Null
$exe=Join-Path $dir 'AutoFight\AutoFight.exe'
function Start-AutoFightFaultProbe([string]$stage){
    $log=Join-Path $dir "$stage.log"
    Start-Process -WindowStyle Hidden -PassThru -WorkingDirectory "$dir\AutoFight" -FilePath $exe -ArgumentList ('--resolution 1280x720 --quit-after 14000 --log-file "'+$log+'" -- '+$stage)
}
function Wait-AutoFightProof([string]$file){
    $end=(Get-Date).AddSeconds(30)
    while(!(Test-Path -LiteralPath "$dir\$file")){
        if($task.HasExited -or (Get-Date) -gt $end){throw "Missing $file. Check $dir\interrupt.log"}
        Start-Sleep -Milliseconds 120
    }
}
$block=[IO.File]::Open("$profileDir\expedition.v2.tmp",[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try {
    $task=Start-AutoFightFaultProbe 'interrupt'
    Wait-AutoFightProof 'locked.png'
}finally{$block.Dispose()}
New-Item -ItemType File -Path "$dir\release"|Out-Null
Wait-AutoFightProof 'ready'
$expected=[int]([IO.File]::ReadAllText("$dir\ready"))
if(!$expected -or $task.HasExited -or $task.Id -ne $expected -or $task.Path -ne $exe){throw 'Never interrupt an unrelated process'}
Stop-Process -InputObject $task
if(!$task.WaitForExit(5000)){throw 'Test process failed to exit'}
$next=Start-AutoFightFaultProbe 'recovered'
if(!$next.WaitForExit(40000) -or $next.ExitCode -ne 0){throw 'Recover failed'}
if((Select-String -LiteralPath "$dir\recovered.log","$dir\interrupt.log" -Pattern '^(ERROR:|SCRIPT ERROR:|FAIL )') -or !(Select-String -LiteralPath "$dir\recovered.log" -Pattern '^PASS recovered tick=100 records=1 fire=3')){throw 'Unexpected recovery'}
Write-Output 'P6 FAULT PASS write denied, retry, interrupted at 117, restored at 100, one settlement'
