<#
.SYNOPSIS
    Checks that sideload.ps1 changes the /plugins entry of Illustrator's
    preferences and nothing else.

.DESCRIPTION
    Runs the two functions that read and write the entry on a made-up
    preferences text, through the sequence that once lost the entries after
    it: set the folder, restore it to "not set", set it again. Needs no
    Illustrator and touches no preferences file.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Get-ScriptFunctions([string] $file, [string[]] $names) {
    $tokens = $null
    $errors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot $file), [ref] $tokens, [ref] $errors)
    if ($errors.Count) { throw "$file does not parse: $($errors[0].Message)" }
    foreach ($name in $names) {
        $found = $ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name }.GetNewClosure(), $true)
        if (-not $found) { throw "$file has no function $name" }
        $found.Extent.Text
    }
}

foreach ($text in (Get-ScriptFunctions 'sideload.ps1' @('Get-PluginsBlock', 'New-PluginsBlock'))) {
    . ([scriptblock]::Create($text))
}

$script:pass = 0
$script:fail = 0
function Check([string] $name, [bool] $ok) {
    if ($ok) { $script:pass++ } else { $script:fail++ }
    Write-Output ("[{0}] {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $name)
}

function Set-Folder([string] $prefs, [string] $folder) {
    $block = Get-PluginsBlock $prefs
    $entry = New-PluginsBlock $folder
    if ($block) { return $prefs.Remove($block.Match.Index, $block.Match.Length).Insert($block.Match.Index, $entry) }
    $entry + $prefs
}

$before = "/first 1`r`n"
$after = "/keepme 5`r`n/other [ 2`r`n`t6162`r`n]`r`n/last 9`r`n"

# The three shapes an unset entry takes: the one Illustrator writes, and the
# indented ones it uses for nested entries, the first of which this script
# wrote through 0.1.3.
foreach ($indent in @('', "`t", "`t`t")) {
    $prefs = $before + "/plugins [ 0`r`n`r`n$indent]`r`n" + $after
    $label = "unset entry, bracket indented by $($indent.Length)"
    $block = Get-PluginsBlock $prefs
    Check "${label}: read as not set" ([bool] $block -and $block.Value -eq '')
    Check "${label}: setting it leaves the other entries alone" ((Set-Folder $prefs 'C:\ProgramData\Plugins') -ceq ($before + (New-PluginsBlock 'C:\ProgramData\Plugins') + $after))
}

$long = 'C:\ProgramData\' + ('Illustrator ' * 8) + [char] 0x2013
$prefs = $before + (New-PluginsBlock 'C:\ProgramData\Old') + $after
foreach ($folder in @($long, '', 'C:\ProgramData\Plugins')) {
    $prefs = Set-Folder $prefs $folder
    $shown = if ($folder) { 'a folder' } else { 'not set' }
    Check "set to ${shown}: read back the same" ((Get-PluginsBlock $prefs).Value -ceq $folder)
    Check "set to ${shown}: the other entries are unchanged" ($prefs -ceq ($before + (New-PluginsBlock $folder) + $after))
}

# ai.ps1 reads the same entry to find where the plugin is installed, with its
# own copy of the expression.
$expressions = foreach ($reader in @(@('sideload.ps1', 'Get-PluginsBlock'), @('ai.ps1', 'Get-AiAdditionalPluginFolder'))) {
    [regex]::Match((Get-ScriptFunctions $reader[0] @($reader[1])), '"/plugins \\\[ [^"]+"').Value
}
Check 'ai.ps1 looks for the entry with the same expression' ([bool] $expressions[0] -and $expressions[0] -ceq $expressions[1])

Write-Output ''
Write-Output ("{0} passed, {1} failed" -f $script:pass, $script:fail)
if ($script:fail) { exit 1 }
