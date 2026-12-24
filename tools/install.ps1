<#
.SYNOPSIS
    Copies LiveShear.aip to the folder Illustrator loads it from, or removes it
    again.

.DESCRIPTION
    A copy that is already installed is replaced where it is. With none, the
    plugin goes into the Additional Plug-ins Folder when that preference is
    set, and into Illustrator's own Plug-ins folder otherwise. The script
    relaunches itself elevated only when it cannot write to the folder.
    Illustrator reads its plugin folders only at startup, and holds the plugin
    open while it runs, so it has to be closed: if it is up when the copy is
    attempted, the script says so and waits rather than failing.

.EXAMPLE
    .\install.ps1
    .\install.ps1 -Year 2027
    .\install.ps1 -Year 2027 -Edition
    .\install.ps1 -Uninstall
#>
[CmdletBinding()]
param(
    [string] $Configuration = 'Release',
    [string] $PluginFolder,
    # Which Illustrator, when -PluginFolder is not given: the one the other
    # tools drive, which is 2026 unless AI_GENERATION says otherwise. The same
    # build loads in both.
    [ValidateSet(2026, 2027)]
    [int] $Year = $(if ($env:AI_GENERATION) { 1996 + [int] $env:AI_GENERATION } else { 2026 }),
    # The build that build.ps1 -Year made for that Illustrator, rather than the
    # one in build\Release.
    [switch] $Edition,
    [switch] $Uninstall,
    [switch] $Elevated,
    [int] $WaitMinutes = 15
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ai.ps1')

$repo = Split-Path -Parent $PSScriptRoot
$source = Join-Path $repo ('build\{0}{1}\LiveShear.aip' -f $(if ($Edition) { "$Year\" }), $Configuration)

# Where the plugin actually is, rather than where it is usually put.
#
# On a machine where the signed-in account is an ordinary user, Illustrator's
# own Plug-ins folder under Program Files is not reachable at all, and the
# plugin lives in the Additional Plug-ins Folder instead. Elevating to remove a
# file that is not there would prompt for an administrator's password and then
# do nothing -- and the probes that take the plugin out and put it back would
# need a person for every run.
$defaultFolder = "C:\Program Files\Adobe\Adobe Illustrator $Year\Plug-ins"
if (-not $PluginFolder) {
    # The settings generation is the major version: 30 for 2026, 31 for 2027.
    $additional = Get-AiAdditionalPluginFolder -Generation ($Year - 1996)
    if ($additional -and (Test-Path (Join-Path $additional 'LiveShear.aip'))) {
        $PluginFolder = $additional
        Write-Output ("Using Illustrator's Additional Plug-ins Folder, where the plugin already is: {0}" -f $PluginFolder)
    }
    elseif ($additional -and -not (Test-Path (Join-Path $defaultFolder 'LiveShear.aip'))) {
        # Set, and neither place has it: install where this machine can write.
        $PluginFolder = $additional
        Write-Output ("Using Illustrator's Additional Plug-ins Folder: {0}" -f $PluginFolder)
    }
    else {
        $PluginFolder = $defaultFolder
    }
}
$target = Join-Path $PluginFolder 'LiveShear.aip'

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# Only a folder this account cannot write to needs elevating for. Testing it
# rather than assuming means the Additional Plug-ins Folder, which is the
# user's own, never raises a prompt.
$needsElevation = $false
if (-not $isAdmin) {
    try {
        $null = New-Item -ItemType Directory -Force -Path $PluginFolder -ErrorAction Stop
        $canary = Join-Path $PluginFolder ('.write-test-' + [Guid]::NewGuid().ToString('N').Substring(0, 6))
        [IO.File]::WriteAllText($canary, '')
        [IO.File]::Delete($canary)
    }
    catch { $needsElevation = $true }
}

if ($needsElevation) {
    if ($Elevated) { throw 'Relaunched elevated but still not running as administrator.' }
    # Every path here can contain spaces, ampersands, and non-ASCII characters,
    # so each one is quoted individually before Start-Process re-joins them.
    $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass',
                   '-File', "`"$PSCommandPath`"",
                   '-Configuration', "`"$Configuration`"",
                   '-PluginFolder', "`"$PluginFolder`"",
                   '-WaitMinutes', "$WaitMinutes",
                   '-Year', "$Year",
                   '-Elevated')
    if ($Edition) { $arguments += '-Edition' }
    if ($Uninstall) { $arguments += '-Uninstall' }
    Write-Output 'Requesting administrator rights...'
    $process = Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -Verb RunAs -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Elevated run failed with exit code $($process.ExitCode)." }
    Write-Output 'Done. Restart Illustrator for the change to take effect.'
    return
}

if ($Uninstall) {
    if (Test-Path $target) {
        [System.IO.File]::Delete($target)
        Write-Output "Removed $target"
    }
    else {
        Write-Output "Nothing to remove at $target"
    }
    return
}

if (-not (Test-Path $source)) { throw "Build output not found: $source. Run tools\build.ps1 first." }

# Illustrator holds the .aip open for as long as it runs, so the copy fails
# while it is up. Rather than refusing outright, wait for it: the installer is
# usually run by someone who can simply close it, and closing it themselves is
# better than having their unsaved work closed for them.
$deadline = (Get-Date).AddMinutes($WaitMinutes)
$warned = $false
while ($true) {
    try {
        [System.IO.File]::Copy($source, $target, $true)
        break
    }
    catch [System.UnauthorizedAccessException] {
        if (-not (Get-Process Illustrator -ErrorAction SilentlyContinue)) { throw }
        if (-not $warned) {
            Write-Output 'Illustrator is running and is holding the plugin open. Close it and this will continue.'
            $warned = $true
        }
        if ((Get-Date) -ge $deadline) {
            throw "Illustrator is still running after $WaitMinutes minutes. Close it and run this again."
        }
        Start-Sleep -Seconds 2
    }
}
Write-Output "Installed $target"
