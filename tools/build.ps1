<#
.SYNOPSIS
    Builds LiveShear.aip against a local copy of the Adobe Illustrator SDK.

.DESCRIPTION
    The SDK is not redistributable and is not vendored into this repository.
    Point -SdkRoot at your copy, or set the AI_SDK_ROOT environment variable.

    With -Year, this builds the edition for that Illustrator, in a folder of
    its own: build\2026\Release or build\2027\Release. The SDK has to be the
    one of that year, and is refused otherwise. Without it, whichever SDK is
    given is used, and the build goes to build\Release.

.EXAMPLE
    .\tools\build.ps1 -Year 2027 -SdkRoot "<path to>\Adobe Illustrator 2027 SDK"
#>
[CmdletBinding()]
param(
    [ValidateSet('Release', 'Debug')]
    [string] $Configuration = 'Release',
    [string] $SdkRoot = $env:AI_SDK_ROOT,
    [ValidateSet(2026, 2027)]
    [int] $Year
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ai.ps1')

$repo = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repo 'plugin\LiveShear.vcxproj'
if (-not (Test-Path $project)) { throw "Project not found: $project" }

if (-not $SdkRoot) {
    throw 'Set the AI_SDK_ROOT environment variable, or pass -SdkRoot, to point at your copy of the Adobe Illustrator 2026 SDK, or of the 2027 one for -Year 2027.'
}
if (-not (Test-Path (Join-Path $SdkRoot 'illustratorapi\illustrator\AILiveEffect.h'))) {
    throw "That does not look like an Illustrator SDK: $SdkRoot"
}
if ($Year) { Assert-AiSdkYear $SdkRoot $Year }

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (-not (Test-Path $vswhere)) { throw "vswhere.exe not found; install Visual Studio 2022 or the Build Tools." }

$msbuild = $null
foreach ($install in (& $vswhere -products * -requires Microsoft.Component.MSBuild -format value -property installationPath)) {
    $candidate = Join-Path $install 'MSBuild\Current\Bin\MSBuild.exe'
    if (Test-Path $candidate) { $msbuild = $candidate; break }
}
if (-not $msbuild) { throw 'MSBuild.exe not found.' }

$arguments = @($project, "/p:Configuration=$Configuration", '/p:Platform=x64', '/v:minimal', '/nologo', '/nodeReuse:false')
if ($SdkRoot) { $arguments += "/p:AISDKRoot=$SdkRoot" }
$edition = ''
if ($Year) { $arguments += "/p:AIEdition=$Year"; $edition = "$Year\" }

& $msbuild @arguments
if ($LASTEXITCODE -ne 0) { throw "Build failed with exit code $LASTEXITCODE." }

$output = Join-Path $repo "build\$edition$Configuration\LiveShear.aip"
if (-not (Test-Path $output)) { throw "Build reported success but $output is missing." }
Write-Output $output
