# Test only a fresh, unpacked local candidate with no existing playtest data.
# All messages are limited to our own game window, never global keystrokes.
param([Parameter(Mandatory=$true)][string]$Folder,[string]$Engine=$env:GODOT_471)
$ErrorActionPreference='Stop'
if(!$Engine){$Engine='E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe'}
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'qa-output\p6'
$folder=(Resolve-Path -LiteralPath $Folder).Path
if(!$folder.StartsWith("$out\win64-") -or !(Select-String -LiteralPath "$Folder\BUILD.txt" -SimpleMatch 'User data %APPDATA%\AutoFight-Playtest')){throw 'Select the unpacked local test build'}
$slot=Join-Path $env:APPDATA 'AutoFight-Playtest'
function Test-ActivePlaytest {
    if(!(Test-Path -LiteralPath "$slot\active-session")){return $false}
    if(!(Test-Path -LiteralPath "$slot\active-session\pid")){return $true}
    $owner=[BitConverter]::ToUInt32([IO.File]::ReadAllBytes("$slot\active-session\pid"),0)
    return [bool](Get-Process -Id $owner -ErrorAction SilentlyContinue)
}
if((Test-ActivePlaytest) -or (Test-Path -Path "$slot\expedition*")){throw 'Playtest slot in use or not empty. Do not touch player data.'}
$dir=Join-Path $out ('stock-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $dir | Out-Null
Write-Output $dir
foreach($line in (Get-Content -LiteralPath "$Folder\SHA256SUMS.txt")){
    $hash,$name=$line -split '  '
    if((Get-FileHash -LiteralPath (Join-Path $folder $name)).Hash -ne $hash){throw "Corrupt input $name"}
}
$traceFile=Join-Path $out 'stock.txt'
$driver=Start-Process -FilePath $Engine -WorkingDirectory $root -PassThru -Wait -WindowStyle Hidden -ArgumentList ('--path . --resolution 1280x720 --quit-after 4000 --log-file "'+$dir+'\driver.log" --script res://tests/p6_stock.gd')
if($driver.ExitCode -or !(Select-String -LiteralPath "$dir\driver.log" -Pattern '^P6 STOCK .+ 0 failures')){throw 'Invalid reference route'}
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AutoFightDriver {
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr w, out uint process);
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr w, out Bounds bounds);
    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll", SetLastError=true)] static extern bool PostMessage(IntPtr w, uint id, IntPtr v, IntPtr p);
    [DllImport("user32.dll")] static extern bool EnumWindows(Find callback, IntPtr v);
    [DllImport("user32.dll")] static extern uint MapVirtualKey(uint key,uint mode);
    struct Bounds { public int x,y,width,height; }
    delegate bool Find(IntPtr w, IntPtr arg);
    public static IntPtr OwnWindow(uint pid) {
        SetThreadDpiAwarenessContext((IntPtr)(-4));
        IntPtr result=IntPtr.Zero;
        EnumWindows(delegate(IntPtr win, IntPtr arg){
            uint id;
            Bounds rect;
            GetWindowThreadProcessId(win,out id);
            if(id==pid && GetClientRect(win,out rect) && rect.width==1280 && rect.height==720) result=win;
            return result==IntPtr.Zero;
        }, IntPtr.Zero);
        return result;
    }
    public static void Send(IntPtr win, uint pid, uint msg, int v, int p) {
        uint owner;
        GetWindowThreadProcessId(win,out owner);
        if(msg==256 || msg==257) p=1|((int)MapVirtualKey((uint)v,0)<<16)|(msg==257 ? unchecked((int)0xC0000000) : 0);
        if(owner!=pid || !PostMessage(win,msg,(IntPtr)v,(IntPtr)p)) throw new Exception("Window "+win+" owner "+owner+" expected "+pid+" OS code "+Marshal.GetLastWin32Error());
    }
}
'@
function Get-AutoFightStockState {
    $read=Start-Process -FilePath $Engine -WorkingDirectory $root -PassThru -Wait -WindowStyle Hidden -ArgumentList ('--headless --path . --log-file "'+$dir+'\read.log" --script res://tests/p6_stock.gd -- read')
    if(!$read.ExitCode){return (Get-Content "$dir\read.log" | Where-Object {$_ -like 'STATE *'}) -replace '^STATE ','check '}
}
if((Test-ActivePlaytest) -or (Test-Path -Path "$slot\expedition*")){throw 'Playtest slot changed'}
$exe=Join-Path $folder 'AutoFight.exe'
$app=Start-Process -WindowStyle Hidden -PassThru -FilePath $exe -WorkingDirectory $folder -ArgumentList ('--resolution 1280x720 --fixed-fps 30 --quit-after 54000 --log-file "'+$dir+'\game.log"')
$completed=$false
try{
    $limit=(Get-Date).AddSeconds(35)
    do{
        $win=[AutoFightDriver]::OwnWindow($app.Id)
        if($app.HasExited -or (Get-Date) -gt $limit){throw 'No game window'}
        Start-Sleep -Milliseconds 200
    }while($win -eq [IntPtr]::Zero -or !(Test-Path -LiteralPath "$slot\active-session\pid"))
    Start-Sleep -Seconds 3
    $win=[AutoFightDriver]::OwnWindow($app.Id)
    if($win -eq [IntPtr]::Zero){throw 'Window was not created at 1280x720'}
    Write-Output "Data verification for PID $($app.Id) on $win"
    $drag=0
    $label=''
    foreach($line in Get-Content -LiteralPath $traceFile){
        if($app.HasExited){throw 'Unexpected game exit'}
        $kind,$x,$y=$line -split ' '
        switch($kind){
            'button' {$label=$x}
            'key' {
                if($x -eq '52'){Start-Sleep -Milliseconds 800}
                [AutoFightDriver]::Send($win,$app.Id,256,[int]$x,0)
                Start-Sleep -Milliseconds 23
                [AutoFightDriver]::Send($win,$app.Id,257,[int]$x,0)
                Start-Sleep -Milliseconds 40
            }
            'check' {
                $stop=(Get-Date).AddSeconds(5)
                if($x -eq 'report'){$stop=(Get-Date).AddSeconds(50)}
                do{
                    Start-Sleep -Milliseconds 250
                    $seen=Get-AutoFightStockState
                    if((Get-Date) -gt $stop){throw "Wanted [$line] after $label. Saw [$seen]"}
                }while($seen -ne $line)
                Write-Output $line
                if($x -eq 'won'){Start-Sleep -Milliseconds 2400}
                if($x -eq 'lost' -and (Select-String -LiteralPath "$dir\read.log" -Pattern '^BOOK 2$')){$completed=$true}
            }
            default {
                $point=[int]$x+([int]$y -shl 16)
                if($kind -eq 'down'){$drag=1}
                if($kind -eq 'up'){$drag=0}
                $msg=@{move=512;down=513;up=514}[$kind]
                if(!$msg){throw 'Unexpected mouse command'}
                [AutoFightDriver]::Send($win,$app.Id,$msg,$drag,$point)
                Start-Sleep -Milliseconds $(if($kind -eq 'up'){70}else{30})
            }
        }
    }
}finally{
    if(!$app.HasExited){
        $handle=[AutoFightDriver]::OwnWindow($app.Id)
        if($handle -ne [IntPtr]::Zero){[AutoFightDriver]::Send($handle,$app.Id,16,0,0)}
    }
    if(!$app.WaitForExit(12000)){throw 'Manual game exit required'}
    # This folder was empty on launch. Preserve the synthetic player data as
    # local evidence outside the normal game profile. Never touch existing data.
    if(Test-Path -LiteralPath "$slot\active-session"){throw 'Session still active'}
    $proof=Join-Path $dir 'synthetic'
    if(!(Test-Path -LiteralPath $proof)){New-Item -ItemType Directory -Path $proof | Out-Null}
    foreach($file in Get-ChildItem -LiteralPath $slot -File){
        if($file.Name -notmatch '^expedition\.v2(\.(atlas|records|options|retry))?(\.bak)?$'){continue}
        if($file.CreationTime -lt $app.StartTime){throw 'Unrelated data, keep in place'}
        $to=Join-Path $proof $file.Name
        Copy-Item -LiteralPath $file.FullName -Destination $to
        if((Get-FileHash $to).Hash -ne (Get-FileHash $file.FullName).Hash){throw 'Archive failed'}
        Remove-Item -LiteralPath $file.FullName
    }
}
if(!$completed -or $app.ExitCode -ne 0 -or (Select-String -LiteralPath "$dir\game.log" -Pattern '^(ERROR|SCRIPT ERROR|FAIL)')){throw 'Check game log and both records'}
Write-Output 'P6 STOCK PASS 12 wins, 3 natural losses, 2 records'
