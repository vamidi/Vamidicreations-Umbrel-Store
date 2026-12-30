#Requires -Version 5.1
<#
    sync-unity-refs.ps1

    Copies the Unity editor assemblies and analyzers that the Unity-generated
    *.csproj files reference into .\unity-refs\<version>\Editor\Data\...

    The container mounts .\unity-refs read-only at /opt/unity, so MSBuild inside
    the container finds them at /opt/unity/<version>/Editor/Data/... (the path
    UnityLinuxFix.targets rewrites the Windows HintPaths/analyzers to).

    Why copy instead of bind-mounting the Unity install directly? Docker Desktop's
    Docker VMM engine on Windows cannot serve files from C:\Program Files to
    containers (Permission denied), and this keeps the mounted data small
    (about 40 MB for the current project) and independent of the editor install
    location.

    Run this once, and again whenever:
      * the Unity editor version changes (pass -UnityVersion), or
      * Unity regenerates the *.csproj files with new references/analyzers.

    Examples:
      .\scripts\sync-unity-refs.ps1
      .\scripts\sync-unity-refs.ps1 -UnityVersion 6000.5.12f1 `
          -UnityEditorData 'C:\Program Files\Unity\Hub\Editor\6000.5.12f1\Editor\Data' `
          -ProjectPath 'D:\personal\unity\other-project'
#>
[CmdletBinding()]
param(
    [string]$UnityVersion = '6000.5.11f1',
    [string]$UnityEditorData = "C:\Program Files\Unity\Hub\Editor\$UnityVersion\Editor\Data",
    [string]$ProjectPath = 'D:\personal\unity\temporal-defenders',
    [string]$OutRoot = ''
)

$ErrorActionPreference = 'Stop'

if (-not $OutRoot) {
    $OutRoot = Join-Path (Split-Path $PSScriptRoot -Parent) 'unity-refs'
}
$OutRoot = [System.IO.Path]::GetFullPath($OutRoot)

if (-not (Test-Path -LiteralPath $UnityEditorData)) { throw "Unity editor data folder not found: $UnityEditorData" }
if (-not (Test-Path -LiteralPath $ProjectPath))     { throw "Unity project folder not found: $ProjectPath" }

$prefix = $UnityEditorData.TrimEnd('\') + '\'
$outData = Join-Path $OutRoot (Join-Path $UnityVersion 'Editor\Data')

$csprojFiles = @(Get-ChildItem -LiteralPath $ProjectPath -Filter '*.csproj' -File)
if ($csprojFiles.Count -eq 0) {
    throw "No *.csproj files in $ProjectPath. Open the project in Unity (Preferences > External Tools > Regenerate project files) first."
}

# Collect unique Unity editor files referenced by the generated project files.
$files = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
foreach ($csproj in $csprojFiles) {
    $text = Get-Content -LiteralPath $csproj.FullName -Raw
    foreach ($m in [regex]::Matches($text, '<HintPath>([^<]+)</HintPath>')) {
        $p = $m.Groups[1].Value.Trim()
        if ($p.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) { [void]$files.Add($p) }
    }
    foreach ($m in [regex]::Matches($text, '<Analyzer Include="([^"]+)"')) {
        $p = $m.Groups[1].Value.Trim()
        if ($p.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) { [void]$files.Add($p) }
    }
}

$copied = 0
$missing = 0
[long]$bytes = 0

foreach ($src in ($files | Sort-Object)) {
    if (-not (Test-Path -LiteralPath $src)) {
        $missing++
        Write-Warning "Referenced in csproj but missing in the Unity install: $src"
        continue
    }
    $relative = $src.Substring($prefix.Length)
    $dst = Join-Path $outData $relative
    $dir = Split-Path -Path $dst -Parent
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    Copy-Item -LiteralPath $src -Destination $dst -Force
    $copied++
    $bytes += (Get-Item -LiteralPath $src).Length
}

Write-Host ("[sync-unity-refs] Unity {0}: {1} referenced files ({2:N1} MB) -> {3}" -f $UnityVersion, $copied, ($bytes / 1MB), $outData)
if ($missing -gt 0) {
    Write-Warning "[sync-unity-refs] $missing referenced files were not found in $UnityEditorData"
    exit 1
}
Write-Host '[sync-unity-refs] Done.'
