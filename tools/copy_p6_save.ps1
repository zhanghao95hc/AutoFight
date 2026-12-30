# Point-in-time copy only. This command never edits the source or overwrites a target.
param(
    [Parameter(Mandatory=$true)][string]$Source,
    [Parameter(Mandatory=$true)][string]$Destination
)
$ErrorActionPreference='Stop'
if(!(Test-Path -LiteralPath $Source -PathType Container)){throw 'No source folder'}
if(Test-Path -LiteralPath (Join-Path $Source 'active-session')){throw 'Close the game before copying'}
if(Test-Path -LiteralPath $Destination){throw 'Pick an unused destination folder'}
$files=@(Get-ChildItem -LiteralPath $Source -File |Where-Object {
    $_.Name -match '^expedition\.v[12](\.(atlas|records|options|retry))?(\.bak)?$'
})
if(!$files.Count){throw 'No campaign files found'}
New-Item -ItemType Directory -Path $Destination | Out-Null
foreach($file in $files){
    $dest=Join-Path $Destination $file.Name
    $before=(Get-FileHash -LiteralPath $file.FullName).Hash
    [IO.File]::Copy($file.FullName,$dest,$false)
    if((Get-FileHash -LiteralPath $dest).Hash -ne $before -or (Get-FileHash -LiteralPath $file.FullName).Hash -ne $before){
        throw 'Copy verification failed. Do not use this incomplete backup.'
    }
}
Write-Output "Copied and verified $($files.Count) files"
