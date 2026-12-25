<#
.SYNOPSIS
    Assembles the two distribution archives, one for each Illustrator.

.DESCRIPTION
    Produces dist\LiveShear-<version>-Illustrator-2026.zip and the same for
    2027, each containing the plugin built against that year's SDK, the README,
    the license text, the release notes, the list of known limitations, and an
    INSTALL.txt for that Illustrator alone. The symbol files stay beside them in
    dist\symbols rather than inside the archives.

    Nothing is published, and nothing is built. This only assembles what a
    release would contain, out of the files tools\probe-build.ps1 -Year built,
    inspected, and hashed.

    Both editions are checked before either is packed: that each plugin is the
    one its own year's build record names, that both were built from the same
    commit, that each carries this project's identity rather than the Adobe SDK
    sample defaults, and that neither contains an absolute path from the machine
    that built it.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ai.ps1')

$repo = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $repo 'dist'
$docs = @('README.md', 'LICENSE', 'LICENSE-EXCEPTION', 'KNOWN_LIMITATIONS.md', 'RELEASE_NOTES.md')

# A text that still waits for a result says so in brackets.
$gaps = @(Get-Item (($docs + 'docs\RELEASE_READINESS.md') | ForEach-Object { Join-Path $repo $_ }) |
          Select-String -SimpleMatch '[PENDING' | ForEach-Object { '{0}:{1}' -f $_.Filename, $_.LineNumber })
if ($gaps.Count) { throw ('Results are still missing from the texts: ' + ($gaps -join ', ')) }

$editions = foreach ($year in 2026, 2027) {
    $evidence = Get-EvidenceFolder $year
    [pscustomobject]@{
        Year     = $year
        Binary   = Join-Path $repo "build\$year\Release\LiveShear.aip"
        Symbols  = Join-Path $repo "build\$year\Release\LiveShear.pdb"
        Evidence = $evidence
        Record   = Join-Path $evidence 'build.txt'
        Version  = ''
        Commit   = ''
    }
}

foreach ($edition in $editions) {
    $binary = $edition.Binary
    Write-Output ''
    Write-Output ("=== Illustrator {0} ===" -f $edition.Year)
    if (-not (Test-Path $binary)) { throw "Build output not found: $binary. Run tools\probe-build.ps1 -Year $($edition.Year) first." }

    # --- the build record names this file --------------------------------------
    if (-not (Test-Path $edition.Record)) { throw "No build record: $($edition.Record). Run tools\probe-build.ps1 -Year $($edition.Year) first." }
    $record = [IO.File]::ReadAllText($edition.Record)
    $hash = (Get-FileHash $binary -Algorithm SHA256).Hash
    if ($record -notmatch "SHA-256:\s+$hash" -or $record -notmatch "Adobe Illustrator $($edition.Year) SDK") {
        throw "The $($edition.Year) plugin is not the one its build record describes. Its SHA-256 is $hash; the record is $($edition.Record)."
    }
    if ($record -notmatch '(?m)^Commit:\s+([0-9a-f]{40})\s*$') { throw "The $($edition.Year) plugin was not built from a clean commit." }
    $edition.Commit = $Matches[1]
    Write-Output "Build record: $hash, from commit $($edition.Commit)"

    # --- identity ------------------------------------------------------------
    $info = (Get-Item $binary).VersionInfo
    $version = $edition.Version = $info.FileVersion
    Write-Output ("Version:   {0}" -f $version)
    Write-Output ("Company:   {0}" -f $info.CompanyName)
    Write-Output ("Product:   {0}" -f $info.ProductName)
    Write-Output ("Copyright: {0}" -f $info.LegalCopyright)

    if ($info.CompanyName -match 'Adobe') {
        throw 'The binary still claims Adobe as its publisher. It is carrying the SDK sample version resource.'
    }
    if (-not $version) { throw 'The binary has no file version.' }

    # --- no developer paths ---------------------------------------------------
    $bytes = [IO.File]::ReadAllBytes($binary)
    $ascii = ConvertTo-BinaryText $bytes
    # Derived from where this actually is rather than from a list of folder names
    # somebody once had. An earlier version hard-coded the first word of the
    # developer's own directory, in the file whose whole job is keeping the
    # developer out of the binary, so the names are taken from $repo and the
    # environment at run time and none of them is written down here. Naming a
    # folder in order to explain why you should not name it still names it.
    $patterns = @('[A-Za-z]:\\Users[ -~]{0,120}', '[A-Za-z]:\\Documents and Settings[ -~]{0,120}')
    foreach ($secret in @($repo, $env:USERPROFILE, (Split-Path -Parent $repo))) {
        if ($secret) { $patterns += Get-BinaryPatterns $secret | ForEach-Object { $_ + '[ -~]{0,120}' } }
    }
    # The account name, but only as a whole word. Without the boundaries a short
    # account name turns up inside ordinary English: one here is a prefix of
    # "through", and it matched the plugin's own trace line "art passed through
    # unchanged", refusing to pack a binary that was perfectly clean.
    if ($env:USERNAME -and $env:USERNAME.Length -gt 2) {
        $patterns += '(?<![A-Za-z0-9])' + [regex]::Escape($env:USERNAME) + '(?![A-Za-z0-9])'
    }
    $leaks = [regex]::Matches($ascii, ($patterns -join '|'))
    if ($leaks.Count -gt 0) {
        $leaks | Select-Object -First 5 | ForEach-Object { Write-Output ("  leak: " + $_.Value) }
        throw 'The binary contains an absolute path from the build machine.'
    }
    Write-Output 'No build-machine paths in the binary.'

    # --- the evidence describes this binary -----------------------------------
    #
    # A probe that dies partway leaves its previous results on disk, and the
    # generated matrix then quotes rows measured against a different binary as
    # though they described this one. That happened: the persistence probe printed
    # its heading, lost its COM connection, and left an older file behind, and the
    # suite's summary column showed nothing wrong.
    #
    # So every evidence file has to be newer than the build record, which is
    # written by probe-build.ps1 at the start of the sequence.
    #
    # A file earns an exemption by not describing this binary at all -- and by
    # nothing else. Being awkward to run, slow, or outside the suite is a reason to
    # remember to run it, not a reason for the gate to stop asking. The list was
    # once the other way round, and it quietly carried a crash comparison measured
    # against an older build through a release, plus an entry for a probe that had
    # not been run at all.
    #
    # The sentence above said "every evidence file" for two releases while the code
    # below filtered *.tsv, so every readable transcript and every screenshot was
    # outside the gate the whole time -- including the crash comparison that started
    # all this. That is the same defect as the exemption list, one level down: the
    # earlier fix went into the list of what is excused when the hole was in the
    # list of what is examined. A gate is worth exactly what its narrowest clause
    # says, not what its comment says, so the two now agree by construction.
    $builtAt = (Get-Item $edition.Record).LastWriteTimeUtc
    # native-shear.tsv records what Illustrator's own Shear command does. It is
    # the oracle this plugin is measured against, not a measurement of it, so a
    # rebuild cannot invalidate it; only a new Illustrator could.
    #
    # build.tsv is the build probe's own result, written in the same instant as
    # the record it would be compared against; a strict comparison makes it look
    # older than itself. build.txt is that record, and comparing it against
    # itself is not a question worth asking.
    $exempt = @('native-shear.tsv', 'build.tsv', 'build.txt')
    # Results, transcripts, and screenshots alike: a stale screenshot of the
    # dialog misrepresents this build exactly as a stale row does. Not recursive
    # on purpose -- docs\evidence\history\ holds runs that are dated in their
    # filenames and are not claimed to describe this binary, which is a thing a
    # reader sees in the path rather than having to find in this script.
    $kinds = @('.tsv', '.txt', '.png')
    $stale = @(Get-ChildItem $edition.Evidence -File |
               Where-Object { $kinds -contains $_.Extension.ToLower() -and
                              $_.LastWriteTimeUtc -lt $builtAt -and
                              $exempt -notcontains $_.Name })
    if ($stale.Count -gt 0) {
        $stale | ForEach-Object {
            Write-Output ("  stale: {0}  written {1}" -f $_.Name, $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
        }
        $message = "{0} the build in {1}, so the matrix would " +
                   "describe a binary this archive does not contain. Re-run those probes. If a file is an " +
                   "older run kept for the record and nothing cites it as current, move it to " +
                   "docs\evidence\history\ with its date in the filename instead. Only add a file to the " +
                   "exempt list in this script if it does not describe the plugin binary at all; being " +
                   "slow or run by hand does not qualify."
        throw ($message -f (Format-Count $stale.Count 'evidence file predates' 'evidence files predate'), $edition.Record)
    }
    # --- the evidence is complete, and nothing in it failed -------------------
    #
    # A probe that never ran leaves nothing that could be stale. Illustrator 2027
    # has a folder of its own, which starts almost empty, so what has to be there
    # comes from the list the test matrix is made from, and from the raw
    # measurements that list does not name.
    $list = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'make-test-matrix.py'))
    $needed = @([regex]::Matches($list, '(?m)^ *\("([\w.-]+\.tsv)",') | ForEach-Object { $_.Groups[1].Value })
    if ($needed.Count -lt 20) { throw 'The list of results in tools\make-test-matrix.py could not be read.' }
    $needed += 'anchor.tsv', 'release-matrix.tsv', 'effect-matrix.tsv', 'theme.tsv'
    $missing = @($needed | Where-Object {
        $path = Join-Path $edition.Evidence $_
        -not (Test-Path $path) -or @([IO.File]::ReadAllLines($path) | Where-Object { $_ }).Count -lt 2
    })
    if ($missing.Count) {
        $missing | ForEach-Object { Write-Output ("  missing or empty: " + $_) }
        throw ("{0} missing for Illustrator {1}. Run the suite and the four probes it leaves out with AI_GENERATION set to {2}." -f
               (Format-Count $missing.Count 'result file is' 'result files are'), $edition.Year, ($edition.Year - 1996))
    }
    # Every other word in the status column says that something is not right.
    $fine = 'PASS', 'EXPECTED', 'MEASURED', 'INCONCLUSIVE', 'NOT DISCRIMINATING', 'UNTESTED'
    # The one check that may be left out: it needs the clipboard, which belongs
    # to whoever works at the machine. Test-ClipboardAllowed in ai.ps1 says how.
    $mayBeLeftOut = 'everyday.tsv: pasting into another document carries the effect with it'
    $failed = @(foreach ($file in Get-ChildItem (Join-Path $edition.Evidence '*.tsv')) {
        $rows = @([IO.File]::ReadAllLines($file.FullName) | Where-Object { $_ })
        $head = $rows[0].Split("`t")
        $status = [Array]::IndexOf($head, 'status')
        if ($status -lt 0) { continue }
        $case = [Array]::IndexOf($head, 'case')
        foreach ($row in ($rows | Select-Object -Skip 1)) {
            $cells = $row.Split("`t")
            $check = '{0}: {1}' -f $file.Name, $cells[$case]
            if ($cells[$status] -ceq 'NOT RUN' -and $check -ceq $mayBeLeftOut) { Write-Host ("  not run: " + $check); continue }
            if ($fine -notcontains $cells[$status]) { '{0} ({1})' -f $check, $cells[$status] }
        }
    })
    if ($failed.Count) {
        $failed | Select-Object -First 10 | ForEach-Object { Write-Output ("  failed: " + $_) }
        throw ("{0} failed against the plugin for Illustrator {1}." -f (Format-Count $failed.Count 'check' 'checks'), $edition.Year)
    }
    $newest = (Get-ChildItem (Join-Path $edition.Evidence '*.tsv') | Measure-Object -Property LastWriteTimeUtc -Maximum).Maximum
    $matrix = 'docs\RELEASE_TEST_MATRIX{0}.md' -f $(if ($edition.Year -eq 2026) { '' } else { "_$($edition.Year)" })
    if (-not (Test-Path (Join-Path $repo $matrix)) -or (Get-Item (Join-Path $repo $matrix)).LastWriteTimeUtc -lt $newest) {
        throw "$matrix is missing or older than the results it is made from. Run tools\make-test-matrix.py again."
    }
    Write-Output 'Evidence checked: complete but for any check named above as not run, newer than the build it describes, and without a failed check.'

    # --- the source on the release page is the source of this binary ----------
    & git -C $repo diff --quiet $edition.Commit -- plugin
    if ($LASTEXITCODE -ne 0) { throw "plugin\ has changed since commit $($edition.Commit), which the $($edition.Year) plugin was built from." }
}

if ($editions[0].Commit -ne $editions[1].Commit -or $editions[0].Version -ne $editions[1].Version) {
    throw 'The two plugins do not come from the same commit and version.'
}

# --- assemble -------------------------------------------------------------
foreach ($edition in $editions) {
    # Named to match the repository and the plugin file rather than the
    # product name, so an archive on disk is obviously this thing.
    $name = 'LiveShear-{0}-Illustrator-{1}' -f $edition.Version, $edition.Year
    $stage = Join-Path $dist $name
    if (Test-Path $stage) { [IO.Directory]::Delete($stage, $true) }
    $null = New-Item -ItemType Directory -Force -Path $stage
    $null = New-Item -ItemType Directory -Force -Path (Join-Path $dist 'symbols')

    Copy-Item $edition.Binary (Join-Path $stage 'LiveShear.aip')
    # LICENSE-EXCEPTION travels with the binary, not just with the source: it is
    # the permission that makes this .aip distributable at all, because seven of
    # its object files are compiled from Adobe's sample framework. An archive that
    # cited it without carrying it would be citing a file its recipient does not
    # have.
    foreach ($doc in $docs) {
        $source = Join-Path $repo $doc
        if (Test-Path $source) { Copy-Item $source (Join-Path $stage $doc) }
        else { Write-Output ("  missing, not packed: {0}" -f $doc) }
    }

    # INSTALL.txt names the version and the one Illustrator its plugin is for,
    # so it is a template, and it is the file a downloader actually reads: the
    # README is long and the .aip sits next to it looking openable. A tester
    # double-clicked the .aip and got Illustrator's "the file format is unknown"
    # alert, which says nothing about what to do instead. This is what says it.
    $installTemplate = Join-Path $repo 'packaging\INSTALL.txt'
    if (Test-Path $installTemplate) {
        $installText = [IO.File]::ReadAllText($installTemplate).Replace('{VERSION}', $edition.Version).Replace('{YEAR}', $edition.Year).Replace('{FOLDER}', $edition.Year - 1996)
        $utf8 = New-Object Text.UTF8Encoding($false)
        [IO.File]::WriteAllText((Join-Path $stage 'INSTALL.txt'), $installText, $utf8)
        Write-Output '  INSTALL.txt written from packaging\INSTALL.txt'
    }

    $archive = Join-Path $dist "$name.zip"
    if (Test-Path $archive) { [IO.File]::Delete($archive) }
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $archive
    if (Test-Path $edition.Symbols) { Copy-Item $edition.Symbols (Join-Path $dist "symbols\$name.pdb") -Force }

    Write-Output ''
    Write-Output ("Archive:  {0} ({1:N0} bytes)" -f $archive, (Get-Item $archive).Length)
    Get-ChildItem $stage | ForEach-Object { Write-Output ("  {0,-24} {1,10:N0} bytes" -f $_.Name, $_.Length) }
}

Write-Output ("Symbols:  {0}" -f (Join-Path $dist 'symbols'))
Write-Output '          The symbol file records the absolute paths of the machine that'
Write-Output '          built it. That is what makes it useful for reading a crash dump,'
Write-Output '          and it is why it is kept out of the archive.'
Write-Output ''
Write-Output 'Nothing has been published.'
