<#
.SYNOPSIS
    Installs (or removes) Simple Activiti in tray mode in the Windows autostart of the current user.

.DESCRIPTION
    Copies the jar to %LOCALAPPDATA%\simple-activiti\simple-activiti.jar and creates a shortcut
    "Simple Activiti.lnk" in the user's Startup folder that runs it with javaw.exe (no console window)
    and the --tray option. No administrator rights are required.

.PARAMETER Jar
    Path to the jar. Default: the newest target\simple-activiti-*.jar next to this script.

.PARAMETER Mode
    Movement mode on startup: 1 (simple) or 2 (natural). Default: 2.

.PARAMETER StartNow
    Also start Simple Activiti right away after installing.

.PARAMETER Uninstall
    Remove the shortcut and the copied jar.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install-autostart.ps1 -Mode 1 -StartNow
#>
[CmdletBinding()]
param(
    [string]$Jar,
    [ValidateSet(1, 2)]
    [int]$Mode = 2,
    [switch]$StartNow,
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'

$installDir = Join-Path $env:LOCALAPPDATA 'simple-activiti'
$installedJar = Join-Path $installDir 'simple-activiti.jar'
$shortcut = Join-Path ([Environment]::GetFolderPath('Startup')) 'Simple Activiti.lnk'

if ($Uninstall) {
    if (Test-Path $shortcut) {
        Remove-Item $shortcut -Force
        Write-Host "Removed autostart shortcut: $shortcut"
    } else {
        Write-Host "No autostart shortcut found: $shortcut"
    }
    if (Test-Path $installDir) {
        try {
            Remove-Item $installDir -Recurse -Force
            Write-Host "Removed $installDir"
        } catch {
            Write-Warning "Could not remove $installDir (is Simple Activiti still running? Exit it via the tray menu and run again)."
        }
    }
    return
}

# Locate the jar
if (-not $Jar) {
    $candidate = Get-ChildItem -Path (Join-Path $PSScriptRoot 'target') -Filter 'simple-activiti-*.jar' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $candidate) {
        throw "No jar found in $(Join-Path $PSScriptRoot 'target'). Build it with 'mvn package' or pass -Jar <path>."
    }
    $Jar = $candidate.FullName
}
if (-not (Test-Path $Jar)) {
    throw "Jar not found: $Jar"
}

# Locate javaw.exe (prefer JAVA_HOME, then PATH)
$javaw = $null
if ($env:JAVA_HOME -and (Test-Path (Join-Path $env:JAVA_HOME 'bin\javaw.exe'))) {
    $javaw = Join-Path $env:JAVA_HOME 'bin\javaw.exe'
} else {
    $cmd = Get-Command javaw.exe -ErrorAction SilentlyContinue
    if ($cmd) { $javaw = $cmd.Source }
}
if (-not $javaw) {
    throw 'javaw.exe not found. Install Java 8+ and set JAVA_HOME or add it to PATH.'
}

# Copy the jar to a stable location so 'mvn clean' does not break the autostart
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
try {
    Copy-Item -Path $Jar -Destination $installedJar -Force
} catch {
    throw "Could not copy jar to $installedJar (is Simple Activiti still running? Exit it via the tray menu and run again)."
}

$shell = New-Object -ComObject WScript.Shell
$lnk = $shell.CreateShortcut($shortcut)
$lnk.TargetPath = $javaw
$lnk.Arguments = "-jar `"$installedJar`" $Mode --tray"
$lnk.WorkingDirectory = $installDir
$lnk.Description = 'Simple Activiti (tray mode)'
$lnk.Save()

Write-Host "Installed jar:      $installedJar"
Write-Host "Autostart shortcut: $shortcut"
Write-Host "Command:            `"$javaw`" $($lnk.Arguments)"

if ($StartNow) {
    Start-Process -FilePath $javaw -ArgumentList $lnk.Arguments -WorkingDirectory $installDir
    Write-Host 'Simple Activiti started (see the tray icon).'
} else {
    Write-Host 'Simple Activiti will start at the next login (use -StartNow to start it right away).'
}
