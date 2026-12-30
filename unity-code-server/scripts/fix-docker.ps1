#Requires -RunAsAdministrator
<#
    fix-docker.ps1
    One-time host fix so Docker Desktop can run containers on this machine.

    Why: Docker Desktop 4.103 (Docker VMM engine) has a bug on Windows machines
    without usable Hyper-V sockets - containers hang in "Created". 4.94.0 does
    not have that bug, so this script swaps 4.103 for 4.94.0 and selects the
    Docker VMM engine (UseLibkrun, the name 4.94 uses for it).

    Run it as administrator via scripts\fix-docker.cmd (double-click,
    approve the UAC prompt). When it prints DONE, tell OpenCode "done".
#>

$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'fix-docker.log'
Start-Transcript -Path $log -Force | Out-Null

try {
    "=== $(Get-Date -Format o) ==="

    # 1. Stop Docker Desktop if it is running
    $procNames = 'Docker Desktop', 'com.docker.backend', 'com.docker.build', 'com.docker.sailor', 'com.docker.admin'
    Get-Process -Name $procNames -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3

    # 2. Uninstall the current Docker Desktop
    $inst = 'C:\Program Files\Docker\Docker\Docker Desktop Installer.exe'
    if (Test-Path $inst) {
        "Uninstalling current Docker Desktop..."
        $p = Start-Process -FilePath $inst -ArgumentList 'uninstall', '--quiet' -Wait -PassThru
        "uninstall exit code: $($p.ExitCode)"
    }
    else {
        "No existing installer found at $inst (continuing)"
    }
    Start-Sleep -Seconds 8

    # 3. Locate/download the 4.94.0 installer
    $installer = Join-Path $PSScriptRoot 'DockerDesktop-4.94.0.exe'
    if (-not (Test-Path $installer)) {
        $candidate = Join-Path $env:TEMP 'opencode\DockerDesktop-4.94.0.exe'
        if (Test-Path $candidate) {
            "Using cached installer: $candidate"
            Copy-Item $candidate $installer -Force
        }
        else {
            $url = 'https://desktop.docker.com/win/main/amd64/241994/Docker%20Desktop%20Installer.exe'
            "Downloading Docker Desktop 4.94.0 from $url ..."
            Invoke-WebRequest -Uri $url -OutFile $installer -UseBasicParsing
        }
    }
    $ver = (Get-Item $installer).VersionInfo.ProductVersion
    "Installer version: $ver"
    if ($ver -notlike '4.94.0*') { throw "Unexpected installer version '$ver' (expected 4.94.0.x)" }

    # 4. Install Docker Desktop 4.94.0
    "Installing Docker Desktop $ver ..."
    $p2 = Start-Process -FilePath $installer -ArgumentList 'install', '--quiet', '--accept-license' -Wait -PassThru
    "install exit code: $($p2.ExitCode)"

    # 5. Select the Docker VMM engine before the first start
    $settingsDir = Join-Path $env:APPDATA 'Docker'
    New-Item -ItemType Directory -Force -Path $settingsDir | Out-Null
    $settingsPath = Join-Path $settingsDir 'settings-store.json'
    $obj = $null
    if (Test-Path $settingsPath) {
        try { $obj = Get-Content $settingsPath -Raw | ConvertFrom-Json } catch { $obj = $null }
    }
    if ($null -eq $obj) { $obj = [pscustomobject]@{} }
    # 4.94 selects Docker VMM with UseLibkrun; the other keys are harmless.
    $obj | Add-Member -NotePropertyName UseLibkrun         -NotePropertyValue $true           -Force
    $obj | Add-Member -NotePropertyName EngineTypeWindows  -NotePropertyValue 'docker-vmm'    -Force
    $obj | Add-Member -NotePropertyName AutoStart          -NotePropertyValue $false          -Force
    if (-not ($obj.PSObject.Properties.Name -contains 'LicenseTermsVersion')) {
        $obj | Add-Member -NotePropertyName LicenseTermsVersion -NotePropertyValue 2 -Force
    }
    ($obj | ConvertTo-Json -Depth 10) | Set-Content -Path $settingsPath -Encoding UTF8
    "Wrote settings: $settingsPath"
    Get-Content $settingsPath

    # 6. Result
    $exe = 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
    if (Test-Path $exe) {
        "Installed Docker Desktop: " + (Get-Item $exe).VersionInfo.ProductVersion
        "DONE. Tell OpenCode 'done' (or restart Docker Desktop and then tell OpenCode 'done')."
    }
    else {
        "WARNING: Docker Desktop.exe was not found after install. Check the log above."
    }
}
catch {
    "ERROR: $($_.Exception.Message)"
}
finally {
    Stop-Transcript | Out-Null
    Read-Host "Press Enter to close this window"
}
