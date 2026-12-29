# Isolated Godot smoke and visual tests. Run only with trusted project scripts.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Project,
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string[]]$Tests,
    [switch]$Render,
    [int]$Frames=4200
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath $Project).Path
$engine=(Resolve-Path -LiteralPath $Godot).Path
if (!(Test-Path -LiteralPath "$root/game/project.godot")) {throw 'Pass the project root containing game/project.godot'}
foreach ($name in $Tests) {
    if ($name -notmatch '^[a-z0-9_]+$' -or !(Test-Path -LiteralPath "$root/game/tests/$name.gd")) {throw "Invalid test $name"}
}
$run=Join-Path ([IO.Path]::GetTempPath()) ("campfire-"+[guid]::NewGuid().ToString('N'))
Write-Output "Results in $run"
New-Item -ItemType Directory -Path "$run/game","$run/user","$run/references/gameplay" | Out-Null
Get-ChildItem -LiteralPath "$root/game" -Force | Where-Object Name -ne '.godot' | Copy-Item -Destination "$run/game" -Recurse -Force
$previous=$env:APPDATA
try {
    $env:APPDATA="$run/user"
    Get-ChildItem "$root/references/gameplay" -Directory | ForEach-Object { New-Item -ItemType Directory -Path (Join-Path "$run/references/gameplay" $_.Name) -Force | Out-Null }
    $base=@('--path',"$run/game")
    & $engine @base --headless --import --log-file "$run/import.log" *> "$run/import.txt"
    if ($LASTEXITCODE -ne 0 -or (Select-String -Path "$run/import.txt" -Pattern 'ERROR:')) {throw "Import failed. See $run/import.txt"}
    $mode=@('--headless')
    if ($Render) { $mode=@('--resolution','1152x648') }
    foreach ($name in $Tests) {
        $log="$run/$name.txt"
        & $engine @base @mode --log-file "$run/$name.log" --fixed-fps 60 --quit-after $Frames --script "res://tests/$name.gd" *> $log
        $code=$LASTEXITCODE
        $out=Get-Content -LiteralPath $log -Raw
        if ($code -ne 0 -or $out -match 'ERROR:|Assertion failed|SHADER ERROR') {throw "Failed $name. See $log"}
        if ($out -match 'WARNING:') {Write-Warning "Review warnings in $log"}
        if ($Render -and $out -notmatch 'Forward\+') {Write-Warning "Check renderer in $log"}
        if ($out -match 'PASS|Bunny OK') {Write-Output "Passed $name"}
        else {Write-Warning "No pass marker for $name. Check frame limit, output and images in $run"}
    }
} finally {
    $env:APPDATA=$previous
}