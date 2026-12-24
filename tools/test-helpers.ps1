<#
.SYNOPSIS
    Checks the helpers in ai.ps1 that the release checks rely on and that need
    no Illustrator.

.DESCRIPTION
    make-release.ps1 and probe-build.ps1 refuse a binary that carries a path
    from the machine that built it. Through 0.1.3 they read the binary as
    ASCII, so a path with one character outside ASCII in it could never match.
    This plants such a path in a made-up binary, in each encoding it could
    have been written in, and checks that it is found.

    The tools quit, and when that fails end, the Illustrator they drive. With
    two versions installed they once could not tell which one was open, and
    would have ended a session of the other version with its unsaved work. The
    last part checks, on made-up processes, that they leave that one alone.
    The real process list, COM, and Illustrator are never touched.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ai.ps1')

$script:pass = 0
$script:fail = 0
function Check([string] $name, [bool] $ok, [string] $detail) {
    if ($ok) { $script:pass++ } else { $script:fail++ }
    Write-Output ("[{0}] {1}{2}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $name, $(if ($ok) { '' } else { "  --  $detail" }))
}

# ---- a path inside a binary ---------------------------------------------
$folder = 'C:\ProgramData\Work ' + [char] 0x2013 + ' plugins\Shear'
$filler = [byte[]] (0..255)
$pattern = (Get-BinaryPatterns $folder) -join '|'

foreach ($encoding in @([Text.Encoding]::UTF8, [Text.Encoding]::Default, [Text.Encoding]::Unicode)) {
    $planted = [byte[]] ($filler + $encoding.GetBytes("$folder\main.cpp") + $filler)
    $found = [regex]::Matches((ConvertTo-BinaryText $planted), $pattern).Count
    Check ("a planted path is found in {0}" -f $encoding.WebName) ($found -eq 1) "$found found"
}
$found = [regex]::Matches((ConvertTo-BinaryText ([byte[]] ($filler + $filler))), $pattern).Count
Check 'a binary without the path is clean' ($found -eq 0) "$found found"

# ---- a count and its noun -----------------------------------------------
foreach ($case in @(@(0, '0 effects'), @(1, '1 effect'), @(2, '2 effects'))) {
    $text = Format-Count $case[0] 'effect' 'effects'
    Check ("{0} takes the right noun" -f $case[0]) ($text -ceq $case[1]) $text
}

# ---- which Illustrator the tools act on ---------------------------------
#
# Stand-ins for everything that would reach a real Illustrator. A function
# answers before a cmdlet of the same name, in ai.ps1's functions too.
$script:running = @()
$script:reached = ''
function Get-Process { [CmdletBinding()] param([string] $Name) $script:running }
function Invoke-AiScript { $script:reached = 'a script'; throw 'reached Illustrator' }
function Invoke-WorkspaceGuard { $script:reached = 'the launch'; throw 'reached the launch' }
function New-FakeAi([int] $year) {
    [pscustomobject]@{ Year = $year; Path = "C:\Program Files\Adobe\Adobe Illustrator $year\Support Files\Contents\Windows\Illustrator.exe" }
}
function Get-Refusal([scriptblock] $action) {
    try { & $action | Out-Null; 'nothing was refused' } catch { $_.Exception.Message }
}

$script:AiExe = (New-FakeAi 2026).Path
$script:running = @((New-FakeAi 2026), (New-FakeAi 2027))
$found = @(Get-AiProcess | ForEach-Object { $_.Year }) -join ', '
Check 'with two versions open, only the driven one is found' ($found -eq '2026') "found $found"

$script:running = @(New-FakeAi 2027)
Check 'with only the other version open, there is nothing to end' (@(Get-AiProcess).Count -eq 0) 'the other version was found'
$said = Stop-Ai
Check 'and nothing to quit' ($said -eq 'Illustrator was not running.' -and -not $script:reached) "$said $script:reached"
$said = Get-Refusal { Start-Ai }
Check 'and the driven one is not started beside it' ($said -like 'Another Illustrator*' -and -not $script:reached) $said

$script:running = @(New-FakeAi 2026)
Check 'with only the driven version open, nothing is refused' ((Get-Refusal { Assert-NoOtherAi }) -eq 'nothing was refused') 'refused'

# ---- where an edition's results go --------------------------------------
$folders = @(2026, 2027 | ForEach-Object { Get-EvidenceFolder $_ })
Check 'each edition has an evidence folder of its own' ($folders[0] -like '*\docs\evidence' -and $folders[1] -like '*\docs\evidence\2027') ($folders -join ', ')

# ---- which SDK an edition is built against ------------------------------
$sdk = Join-Path ([IO.Path]::GetTempPath()) ('liveshear-sdk-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$null = New-Item -ItemType Directory -Force -Path (Join-Path $sdk 'illustratorapi\illustrator')
try {
    [IO.File]::WriteAllLines((Join-Path $sdk 'illustratorapi\illustrator\AITypes.h'), @(
        '#define kPluginInterfaceVersion30081    0x30000081  // AI 30.8',
        '#define kPluginInterfaceVersion31001    0x31000001  // AI 31.0',
        "#define kPluginInterfaceVersion`t`t`tkPluginInterfaceVersion31001"))
    Check 'an SDK of the year asked for is taken' ((Get-Refusal { Assert-AiSdkYear $sdk 2027 }) -eq 'nothing was refused') 'refused'
    $said = Get-Refusal { Assert-AiSdkYear $sdk 2026 }
    Check 'an SDK of another year is refused' ($said -like 'The 2026 edition needs*this is the 2027 one*') $said
}
finally { [IO.Directory]::Delete($sdk, $true) }

# No tool may go around the functions that find Illustrator.
$byName = @(Get-ChildItem -Path $PSScriptRoot -Filter *.ps1 | Where-Object { $_.Name -ne 'test-helpers.ps1' } |
            Select-String -Pattern 'Stop-Process -Name', "GetActiveObject\('Illustrator\.Application'\)", 'Get-Process Illustrator[^|]*\|\s*Stop-Process' |
            ForEach-Object { '{0}:{1}' -f $_.Filename, $_.LineNumber })
Check 'no tool ends or attaches to an Illustrator by name alone' ($byName.Count -eq 0) ($byName -join ', ')

Write-Output ''
Write-Output ("{0} passed, {1} failed" -f $script:pass, $script:fail)
if ($script:fail) { exit 1 }
