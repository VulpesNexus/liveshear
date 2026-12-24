<#
.SYNOPSIS
    Checks the built plugin itself: both configurations, warnings, identity,
    linkage, and what the binary gives away about the machine that made it.

.DESCRIPTION
    None of this needs Illustrator. It is the part of a release check that is
    about the artifact rather than the behavior: that Release and Debug both
    build clean at the warning level the project sets, that Release links the
    retail C runtime rather than the debug one a user will not have, that the
    binary carries this project's identity rather than the Adobe SDK sample
    defaults it started from, that it exports the one entry point Illustrator
    looks for, and that it contains no absolute path from the build machine.

    With -Year, it does the same for the edition of that year, in the folder
    build.ps1 -Year uses, and writes its record where that edition's results
    go: docs\evidence for 2026, docs\evidence\2027 for 2027.
#>
[CmdletBinding()]
param(
    [string] $OutPath,
    [string] $SdkRoot = $env:AI_SDK_ROOT,
    [ValidateSet(2026, 2027)]
    [int] $Year
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ai.ps1')

$repo = Split-Path -Parent $PSScriptRoot
$edition = if ($Year) { "$Year\" } else { '' }
if (-not $OutPath) { $OutPath = Join-Path $(if ($Year) { Get-EvidenceFolder $Year } else { Get-EvidenceFolder }) 'build.txt' }
$null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $OutPath)
if (-not $SdkRoot) { throw 'Set AI_SDK_ROOT, or pass -SdkRoot, to point at your copy of the Adobe Illustrator 2026 SDK, or of the 2027 one for -Year 2027.' }
if ($Year) { Assert-AiSdkYear $SdkRoot $Year }

$log = New-Object Collections.Generic.List[string]
function Note([string] $line) { $log.Add($line); Write-Output $line }

$script:pass = 0
$script:fail = 0
function Check([string] $name, [bool] $ok, [string] $detail) {
    if ($ok) { $script:pass++ } else { $script:fail++ }
    Note ("[{0}] {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $name)
    if ($detail) { Note ("       " + $detail) }
    Add-ProbeResult -Group 'release build' -Case $name -Expected 'the artifact is fit to ship' -Observed $detail -Status $(if ($ok) { 'PASS' } else { 'FAIL' })
}

Start-ProbeResults -Probe 'build'
Note 'Live Shear -- the built artifact'
Note ("Run at {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Note ("Windows {0}" -f [Environment]::OSVersion.Version)
Note ''

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (-not (Test-Path $vswhere)) { throw 'vswhere.exe not found; install Visual Studio 2022 or the Build Tools.' }

# More than one Visual Studio can be installed, and the newest is not
# necessarily the one with the C++ compiler in it, so take the first that has
# both MSBuild and a C++ toolchain rather than whichever is latest.
$msbuild = $null
$toolsVersion = $null
$dumpbin = $null
foreach ($candidate in (& $vswhere -products * -requires Microsoft.Component.MSBuild -format value -property installationPath)) {
    $exe = Join-Path $candidate 'MSBuild\Current\Bin\MSBuild.exe'
    $versionFile = Join-Path $candidate 'VC\Auxiliary\Build\Microsoft.VCToolsVersion.default.txt'
    if ((Test-Path $exe) -and (Test-Path $versionFile)) {
        $msbuild = $exe
        $toolsVersion = (Get-Content $versionFile -Raw).Trim()
        $dumpbin = Join-Path $candidate ("VC\Tools\MSVC\{0}\bin\Hostx64\x64\dumpbin.exe" -f $toolsVersion)
        break
    }
}
if (-not $msbuild) { throw 'No Visual Studio installation with both MSBuild and a C++ toolchain was found.' }
Note ("Toolchain: MSVC {0}" -f $toolsVersion)
Note ("SDK:       Adobe Illustrator {0} SDK" -f $(if ($Year) { $Year } else { 2026 }))

# Which source this artifact came from. A release report that cannot say that
# describes a binary nobody can identify again.
$commit = (& git -C $repo rev-parse HEAD 2>$null)
# The results of the probes are left out: nothing is built from them, and the
# record of the edition probed first is already one of them.
$dirty = @(& git -C $repo status --porcelain -- . ':(exclude)docs/evidence' 2>$null)
if ($commit) {
    Note ("Commit:    {0}{1}" -f $commit.Trim(), $(if ($dirty.Count) { ' (working tree not clean)' } else { '' }))
}
Note ''

foreach ($configuration in @('Release', 'Debug')) {
    $output = & $msbuild (Join-Path $repo 'plugin\LiveShear.vcxproj') "/p:Configuration=$configuration" /p:Platform=x64 /v:minimal /nologo /nodeReuse:false "/p:AISDKRoot=$SdkRoot" "/p:AIEdition=$(if ($Year) { $Year })" /t:Rebuild 2>&1
    $warnings = @($output | Where-Object { $_ -match ': warning ' })
    $errors = @($output | Where-Object { $_ -match ': error ' })
    Check ("{0} builds with no warnings and no errors" -f $configuration) (($warnings.Count -eq 0) -and ($errors.Count -eq 0)) ("{0} warnings, {1} errors" -f $warnings.Count, $errors.Count)
    foreach ($w in ($warnings | Select-Object -First 5)) { Note ("       " + $w) }
}

$binary = Join-Path $repo "build\${edition}Release\LiveShear.aip"
# Repo-relative, because this string ends up in a file that gets committed and
# the absolute one names the machine it was built on.
Check 'the Release build produced a plugin' (Test-Path $binary) "build\${edition}Release\LiveShear.aip"
if (-not (Test-Path $binary)) {
    Save-ProbeResults -Path ($OutPath -replace '\.txt$', '.tsv')
    Save-ProbeTranscript -Path $OutPath -Lines $log
    throw 'No Release binary to inspect.'
}

$info = (Get-Item $binary).VersionInfo
Note ''
Note ("File version:   {0}" -f $info.FileVersion)
Note ("Company:        {0}" -f $info.CompanyName)
Note ("Product:        {0}" -f $info.ProductName)
Note ("Description:    {0}" -f $info.FileDescription)
Note ("Copyright:      {0}" -f $info.LegalCopyright)
Note ("Size:           {0:N0} bytes" -f (Get-Item $binary).Length)
Note ("SHA-256:        {0}" -f (Get-FileHash $binary -Algorithm SHA256).Hash)
Note ''

Check 'the binary does not claim Adobe as its publisher' ($info.CompanyName -notmatch 'Adobe') ("CompanyName is {0}" -f $info.CompanyName)
Check 'the binary names its own product' ($info.ProductName -notmatch '^Adobe Illustrator$') ("ProductName is {0}" -f $info.ProductName)
Check 'the binary carries a version' ([bool] $info.FileVersion) ("FileVersion is {0}" -f $info.FileVersion)

$bytes = [IO.File]::ReadAllBytes($binary)
$ascii = ConvertTo-BinaryText $bytes

$runtimes = ([regex]::Matches($ascii, 'MSVCP\d+D?\.dll|VCRUNTIME\d+D?\.dll|ucrtbased?\.dll') | ForEach-Object { $_.Value } | Sort-Object -Unique)
$debugRuntime = @($runtimes | Where-Object { $_ -match 'D\.dll$|ucrtbased' })
Check 'Release links the retail C runtime, not the debug one' ($debugRuntime.Count -eq 0) ("links {0}" -f ($runtimes -join ', '))

# Counted rather than quoted, because this detail is committed.
$patterns = @('[A-Za-z]:\\(Users|Documents and Settings)[ -~]{0,100}')
foreach ($secret in @($repo, (Split-Path -Parent $repo), $env:USERPROFILE)) {
    if ($secret) { $patterns += Get-BinaryPatterns $secret }
}
$paths = [regex]::Matches($ascii, ($patterns -join '|'))
Check 'no path from the build machine is embedded' ($paths.Count -eq 0) $(if ($paths.Count -eq 0) { 'none found' } else { "{0} found" -f $paths.Count })

# Wrapped in @() because a single match would otherwise arrive as a bare
# string, whose [0] is its first character rather than the whole name.
$pdbNames = @([regex]::Matches($ascii, '[ -~]{0,80}\.pdb') | ForEach-Object { $_.Value } | Sort-Object -Unique)
Check 'the symbol reference is a bare file name' (($pdbNames.Count -eq 1) -and ($pdbNames[0] -eq 'LiveShear.pdb')) ("symbol references: {0}" -f ($pdbNames -join ', '))

# Read from the export table itself: the PIPL names PluginMain too, so finding
# the word somewhere in the file would not show that it is exported.
$exports = @(if (Test-Path $dumpbin) { & $dumpbin /nologo /exports $binary })
$exported = [bool] ($exports -match '\sPluginMain(\s|$)')
Check 'the entry point Illustrator looks for is exported' $exported $(
    if ($exported) { 'PluginMain is in the export table' }
    elseif ($exports.Count) { 'PluginMain is not in the export table' }
    else { 'dumpbin.exe was not found, or listed nothing' })
Check 'the plugin metadata resource is present' ($ascii -match 'ADBEkind' -or $ascii -match 'PiPL') 'the PIPL resource is in the binary'
Check 'the effect name that documents store is unchanged' ($ascii -match 'VulpesNexus Shear') 'VulpesNexus Shear'
# The category is gone on purpose: Illustrator files a third-party category
# under a group it names "Live 3rd Party " plus the category, so it never joins
# the Adobe submenu of the same name -- it builds a second one beside it. A
# category string reappearing in the binary would mean that came back.
Check 'the effect claims no submenu of its own' (-not ($ascii -match 'Distort & Transform')) 'no effect category is compiled in'
$logSource = Get-Content (Join-Path $repo 'plugin\Source\ShearLog.cpp') -Raw
Check 'no debug trace is on by default' ($logSource -match 'path = std::getenv\("LIVESHEAR_LOG"\);\s*return path;') 'tracing is behind the LIVESHEAR_LOG environment variable'

Check 'the source this was built from is identified' ([bool] $commit) ("commit {0}" -f $(if ($commit) { $commit.Trim() } else { 'unknown' }))
Check 'the working tree was clean when it was built' ($dirty.Count -eq 0) (Format-Count $dirty.Count 'uncommitted change' 'uncommitted changes')

# --- what a machine that is not this one would have to supply -------------
#
# The interesting question is not which DLLs the plugin names but whether a
# user could be missing any of them. Windows supplies its own; the Universal
# CRT is part of Windows 10 and later; and the three Visual C++ runtime files
# are not, which would normally mean an installation note. They are named by
# Illustrator's own executable too, though, so a machine that can start
# Illustrator already has them and the plugin adds nothing to install.
if (Test-Path $dumpbin) {
    $hostExe = if ($Year) { $script:AiExe -replace 'Illustrator \d{4}', "Illustrator $Year" } else { $script:AiExe }
    $ours = @((& $dumpbin /dependents $binary) -match '^\s+\S+\.dll\s*$' | ForEach-Object { $_.Trim() })
    Note ''
    Note ("Depends on: {0}" -f ($ours -join ', '))

    $system = '^(KERNEL32|USER32|GDI32|COMCTL32|ADVAPI32|SHELL32|OLE32|OLEAUT32|SHLWAPI|COMDLG32|WINSPOOL|UxTheme)\.dll$'
    $ucrt = '^api-ms-win-crt-'
    $vcredist = '^(MSVCP140|VCRUNTIME140)(_\w+)?\.dll$'

    $unexpected = @($ours | Where-Object { $_ -notmatch $system -and $_ -notmatch $ucrt -and $_ -notmatch $vcredist })
    Check 'nothing is linked but Windows and the C runtime' ($unexpected.Count -eq 0) `
        $(if ($unexpected.Count -eq 0) { 'no SDK, developer, or test-harness DLL is named' } else { 'unexpected: ' + ($unexpected -join ', ') })

    $needed = @($ours | Where-Object { $_ -match $vcredist })
    if (Test-Path $hostExe) {
        $hostNeeds = @((& $dumpbin /dependents $hostExe) -match '^\s+\S+\.dll\s*$' | ForEach-Object { $_.Trim() })
        $unmet = @($needed | Where-Object { $hostNeeds -notcontains $_ })
        Check 'the C runtime it needs is one Illustrator already needs' ($unmet.Count -eq 0) `
            $(if ($unmet.Count -eq 0) { ("Illustrator.exe names the same {0}, so no redistributable has to be installed for the plugin" -f ($needed -join ', ')) } else { 'Illustrator does not name: ' + ($unmet -join ', ') })
    }
    else {
        Note '       (Illustrator not installed here, so the runtime comparison was skipped)'
    }
}

Note ''
Note ("{0} passed, {1} failed" -f $script:pass, $script:fail)
Save-ProbeResults -Path ($OutPath -replace '\.txt$', '.tsv')
Save-ProbeTranscript -Path $OutPath -Lines $log
Write-Output "Written to $OutPath"
