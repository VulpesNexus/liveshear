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
    last part checks, on made-up processes, that they leave that one alone,
    and on a window of its own that a message box of another process is not
    answered. The real process list, COM, and Illustrator are never touched,
    and neither is the clipboard: the end checks only that every tool that
    copies asks first.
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

# ---- whose message boxes are answered -----------------------------------
#
# A stand-in for Illustrator's warning: the same class and title, outside the
# screen, never activated, and owned by this process.
& (Join-Path $PSScriptRoot 'dismiss-warnings.ps1') -Minutes 0 | Out-Null
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class FakeWarning {
    [StructLayout(LayoutKind.Sequential)] struct MSG { public IntPtr hwnd; public uint message; public IntPtr w, l; public uint time; public int x, y; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateWindowExW(uint ex, string cls, string title, uint style, int x, int y, int w, int h, IntPtr parent, IntPtr menu, IntPtr instance, IntPtr param);
    [DllImport("user32.dll")] static extern bool PeekMessageW(out MSG m, IntPtr h, uint first, uint last, uint remove);
    [DllImport("user32.dll")] public static extern bool DestroyWindow(IntPtr h);
    public static IntPtr Open() { return CreateWindowExW(0x08000080, "#32770", "Adobe Illustrator", 0x90000000, -32000, -32000, 200, 100, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero); }
    public static int Keys(IntPtr h) { MSG m; int n = 0; while (PeekMessageW(out m, h, 0x0100, 0x0101, 1)) n++; return n; }
}
"@
$box = [FakeWarning]::Open()
try {
    $answered = [AiWarning]::DismissAll([int[]] @(4))
    $keys = [FakeWarning]::Keys($box)
    Check 'a warning of another process is left alone' ($box -ne [IntPtr]::Zero -and $answered -eq 0 -and $keys -eq 0) "$answered answered, $keys keys"
    $answered = [AiWarning]::DismissAll([int[]] @($PID))
    $keys = [FakeWarning]::Keys($box)
    Check 'a warning of the driven Illustrator is answered' ($answered -eq 1 -and $keys -eq 2) "$answered answered, $keys keys"
}
finally { $null = [FakeWarning]::DestroyWindow($box) }

# No tool may go around the functions that find Illustrator.
$byName = @(Get-ChildItem -Path $PSScriptRoot -Filter *.ps1 | Where-Object { $_.Name -ne 'test-helpers.ps1' } |
            Select-String -Pattern 'Stop-Process -Name', "GetActiveObject\('Illustrator\.Application'\)", 'Get-Process Illustrator[^|]*\|\s*Stop-Process' |
            ForEach-Object { '{0}:{1}' -f $_.Filename, $_.LineNumber })
Check 'no tool ends or attaches to an Illustrator by name alone' ($byName.Count -eq 0) ($byName -join ', ')

# ---- whose clipboard it is ----------------------------------------------
$before = $env:LIVESHEAR_NO_CLIPBOARD
try {
    $env:LIVESHEAR_NO_CLIPBOARD = '1'
    Check 'LIVESHEAR_NO_CLIPBOARD rules the clipboard out' (-not (Test-ClipboardAllowed)) 'still allowed'
}
finally { $env:LIVESHEAR_NO_CLIPBOARD = $before }
$unasked = @(Get-ChildItem -Path $PSScriptRoot -File | Where-Object { 'test-helpers.ps1', 'keep-clipboard.ps1' -notcontains $_.Name -and '.ps1', '.jsx' -contains $_.Extension } |
             Where-Object { $text = [IO.File]::ReadAllText($_.FullName); $text -match 'app\.(copy|cut|paste)\(' -and ($text -notmatch 'Test-ClipboardAllowed' -or $text -notmatch 'Use-Clipboard \{') } |
             ForEach-Object { $_.Name })
Check 'no tool copies or pastes without asking whether it may, and putting back what was there' ($unasked.Count -eq 0) ($unasked -join ', ')

Write-Output ''
Write-Output ("{0} passed, {1} failed" -f $script:pass, $script:fail)
if ($script:fail) { exit 1 }
