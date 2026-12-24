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

Write-Output ''
Write-Output ("{0} passed, {1} failed" -f $script:pass, $script:fail)
if ($script:fail) { exit 1 }
