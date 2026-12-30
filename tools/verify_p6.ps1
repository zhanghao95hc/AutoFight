param(
    [string]$Engine = $env:GODOT_471,
    [switch]$Windowed,
    [switch]$RecordLegacy,
    [switch]$Build,
    [switch]$Soak,
    [switch]$OnlyOptional
)
$ErrorActionPreference = 'Stop'
if (-not $Engine) { $Engine = 'E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath $Engine -PathType Leaf)) { throw 'Set GODOT_471 to your Godot 4.7.1 executable.' }
$project = Split-Path -Parent $PSScriptRoot
$results = Join-Path $project 'qa-output\p6\checks'
New-Item -Path $results -ItemType Directory -Force | Out-Null
$exclude=Join-Path $project 'qa-output\.gdignore'
if (!(Test-Path -LiteralPath $exclude)) { New-Item -Path $exclude -ItemType File | Out-Null }

function Invoke-AutoFightCheck {
    param([string]$Name, [string]$Size = '', [string[]]$Inputs = @(), [string]$Suffix = '')
    $slug = $Name + $Suffix
    $flags = @('--headless')
    if ($Size) {
        $flags = @('--resolution', $Size, '--quit-after', '40000')
        $slug += '-' + $Size
    }
    $log = Join-Path $results ($slug + '.log')
    $params = @('--path', ('"' + $project + '"'), '--log-file', ('"' + $log + '"')) + $flags + @('--script', "res://tests/$Name.gd")
    if ($Inputs) { $params += @('--') + $Inputs }
    Write-Host "Running $slug"
    $process = Start-Process -FilePath $Engine -ArgumentList $params -WorkingDirectory $project -WindowStyle Hidden -Wait -PassThru
    if ($process.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $log)) { throw "Godot failed in $slug" }
    $lines = Get-Content -LiteralPath $log -Encoding UTF8
    if ($lines -match '^(ERROR:|SCRIPT ERROR:|FAIL )') { throw "Runtime error in $log" }
    if ($Name -in 'p6_compat','p6_cases' -and -not ($lines -match '(failures=0|0 failures)')) { throw "Missing success marker in $log" }
    if ($Size -and -not ($lines -match '(0 failures|failures 0|passed=true)')) { throw "Missing success marker in $log" }
    if ($Name -eq 'p5_soak' -and -not ($lines -match '^SOAK PASS ')) { throw "No successful soak in $log" }
    $lines | Select-Object -Last 1
}

if ($RecordLegacy) {
    & (Join-Path $PSScriptRoot 'compat_p6.ps1') -Engine $Engine
    & (Join-Path $PSScriptRoot 'hotfix_p6.ps1') -Engine $Engine
}
New-Item -ItemType Directory -Path (Join-Path $project 'qa-output/p5') -Force | Out-Null
if (-not $OnlyOptional) {
    foreach ($test in 'core_tests','chapter_tests','full_tests','balance_controls','recovery','p5_io','p6_compat','p6_cases','p6_audio','p6_identity') {
        Invoke-AutoFightCheck $test
    }
    Invoke-AutoFightCheck 'checkpoint' -Inputs '--write' -Suffix '-write'
    Invoke-AutoFightCheck 'checkpoint' -Inputs '--continue' -Suffix '-continue'
}
if ($Windowed) {
    foreach ($size in '1280x720','1920x1080') {
        foreach ($test in 'p6_save','p6_window','p6_catalog','p6_latency') { Invoke-AutoFightCheck $test $size }
        Invoke-AutoFightCheck 'field_art' $size 'assist' -Suffix '-assist'
    }
    Invoke-AutoFightCheck 'play_tests' '1920x1080' '--repeat'
    foreach ($size in '1280x720','1600x900','1920x1080') { Invoke-AutoFightCheck 'act_play' $size }
    foreach ($test in 'full_play','demo_play','motion','performance','p5_save','p5_tactics') {
        Invoke-AutoFightCheck $test '1920x1080'
    }
    foreach ($size in '1280x720','1920x1080','2560x1440') {
        foreach ($test in 'presentation','p5_ui','p5_review','p6_seek') { Invoke-AutoFightCheck $test $size }
    }
    Invoke-AutoFightCheck 'field_motion' '1600x900'
    Invoke-AutoFightCheck 'field_signals' '1600x900'
    Invoke-AutoFightCheck 'field_clarity' '1280x720' 'mask'
    Invoke-AutoFightCheck 'feedback' '2100x900'
    Invoke-AutoFightCheck 'first_play' '1280x720' '--self-test'
}

if ($Build) { & (Join-Path $PSScriptRoot 'build_p6.ps1') -Engine $Engine }
if ($Soak) { Invoke-AutoFightCheck 'p5_soak' -Inputs '7200' -Suffix '-2h' }
Write-Output 'P6 CHECKS DONE'
