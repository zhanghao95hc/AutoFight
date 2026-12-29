param(
    [string]$Engine = $env:GODOT_471,
    [switch]$Windowed,
    [switch]$Matrix,
    [switch]$Soak,
    [switch]$OnlyOptional
)
$ErrorActionPreference = 'Stop'
if (-not $Engine) { $Engine = 'E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath $Engine -PathType Leaf)) { throw 'Set GODOT_471 to your Godot 4.7.1 executable.' }
$project = Split-Path -Parent $PSScriptRoot
$results = Join-Path $project 'qa-output\p5'
New-Item -Path $results -ItemType Directory -Force | Out-Null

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
    if ($Size -and -not ($lines -match '(0 failures|failures 0|passed=true)')) { throw "Missing success marker in $log" }
    if ($Name -eq 'p5_soak' -and -not ($lines -match '^SOAK PASS ')) { throw "No successful soak in $log" }
    $lines | Select-Object -Last 1
}

if (-not $OnlyOptional) {
    foreach ($test in 'core_tests','chapter_tests','full_tests','balance_controls','recovery','p5_io') {
        Invoke-AutoFightCheck $test
    }
    Invoke-AutoFightCheck 'checkpoint' -Inputs '--write' -Suffix '-write'
    Invoke-AutoFightCheck 'checkpoint' -Inputs '--continue' -Suffix '-continue'
}
if ($Windowed) {
    Invoke-AutoFightCheck 'play_tests' '1920x1080' '--repeat'
    foreach ($size in '1280x720','1600x900','1920x1080') { Invoke-AutoFightCheck 'act_play' $size }
    foreach ($test in 'full_play','demo_play','motion','performance','p5_save','p5_tactics') {
        Invoke-AutoFightCheck $test '1920x1080'
    }
    foreach ($size in '1280x720','1920x1080','2560x1440') {
        foreach ($test in 'presentation','p5_ui','p5_review') { Invoke-AutoFightCheck $test $size }
    }
    Invoke-AutoFightCheck 'feedback' '2100x900'
    Invoke-AutoFightCheck 'first_play' '1280x720' '--self-test'
}
if ($Matrix) {
    foreach ($i in 1,6,11,16,21,26,31,39,47,54) {
        $end = @{ 31=39; 39=47; 47=54; 54=61 }[$i]
        if (-not $end) { $end = $i + 5 }
        Invoke-AutoFightCheck 'p5_matrix' -Inputs @("$i","$end") -Suffix "-$i"
    }
    foreach ($i in 0..3) {
        Invoke-AutoFightCheck 'p5_lab' -Inputs "$i" -Suffix "-$i"
        Invoke-AutoFightCheck 'p5_branches' -Inputs "$i" -Suffix "-$i"
        Invoke-AutoFightCheck 'p5_profiles' -Inputs "$i" -Suffix "-$i"
    }
    Invoke-AutoFightCheck 'p5_equipment'
    python -X utf8 (Join-Path $PSScriptRoot 'p5_report.py')
    if ($LASTEXITCODE -ne 0) { throw 'Matrix comparisons failed' }
}
if ($Soak) { Invoke-AutoFightCheck 'p5_soak' -Inputs '7200' -Suffix '-7200' }
