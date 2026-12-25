# Building Shear

Everything here was done on Windows 11 with Visual Studio 2022. The plugin is Windows-only today; nothing in the geometry is platform-specific, but the dialog is plain Win32 and has no counterpart on macOS yet.

## What you need

| | |
| --- | --- |
| Toolchain | Visual Studio 2022, *Desktop development with C++* workload (platform toolset v143, C++17) |
| Windows SDK | 10.0 or later, for *winres.h* and the DPI entry points |
| Illustrator SDK | Adobe Illustrator 2026 SDK, build 114; for the 2027 edition, the Adobe Illustrator 2027 SDK, build 84 |
| Python | 3.x on *PATH* — the SDK's *tools/pipl/create_pipl.py* runs as a prebuild step |
| Architecture | x64 only |

The Adobe SDK is not redistributable, so it is not vendored in this repository and no path to it is baked into the project. Point at your own copy:

```powershell
$env:AI_SDK_ROOT = "<path to>\Adobe Illustrator 2026 SDK"
.\tools\build.ps1
```

`tools\build.ps1` refuses to run without *AI_SDK_ROOT* rather than guessing, and checks that the folder really is an Illustrator SDK before handing it to MSBuild. It takes `-Configuration Debug` as well; *Release* is the default and is what gets tested and shipped.

The build writes *build\Release\LiveShear.aip*.

### One edition for each Illustrator

`-Year` builds the edition for one Illustrator version, against the SDK of that year:

```powershell
.\tools\build.ps1 -Year 2026 -SdkRoot "<path to>\Adobe Illustrator 2026 SDK"
.\tools\build.ps1 -Year 2027 -SdkRoot "<path to>\Adobe Illustrator 2027 SDK"
```

The two go to *build\2026\Release* and *build\2027\Release*, so neither replaces the other or the build of the plain command. The script reads the year from the SDK's own headers and refuses an SDK of another year. *probe-build.ps1* takes the same `-Year` and `-SdkRoot`. `install.ps1 -Year 2027 -Edition` installs the edition; without `-Edition`, it installs *build\Release*.

Both editions are the same program, compiled from the same source with the same version number. The results of the 2026 edition are in *docs/evidence* and those of the 2027 edition in *docs/evidence/2027*; the tools choose the folder by the Illustrator they drive.

## What the project settings are for

A few of them are not obvious, and all of them matter.

- **`/utf-8`** — the source carries a degree sign in a string literal, and without this the compiler reads it in the system codepage.
- **Warning level 4, with 4819 and 4828 disabled** — those two fire once per Adobe SDK header per translation unit, because the SDK headers are not UTF-8 and `/utf-8` makes the compiler say so. Neither can be triggered by our own sources. Nothing else is suppressed, and our sources build clean.
- **`/PDBALTPATH:$(TargetName).pdb`** — without it the linker stamps the absolute path of the build machine's symbol file into the shipped binary.
- **`/Zc:sizedDealloc-`** and 8-byte struct alignment — required by the SDK's own ABI.
- **`PluginMain.def`** from the SDK — the one exported entry point Illustrator looks for.
- **Its own version resource** — the SDK ships a *VersionInfo.rc* that stamps every sample with Adobe's company name, product name, and copyright. That is right for an Adobe sample and wrong for anything else, so *plugin/Resources/Win/LiveShear.rc* declares its own.

## Installing what you built

```powershell
.\tools\install.ps1              # copy to where Illustrator loads it from
.\tools\install.ps1 -Year 2027   # the same, for Illustrator 2027
.\tools\install.ps1 -Uninstall   # take it out again (with -Year 2027 for that version)
```

Installing and uninstalling both use the folder a copy is already in. With none installed, that is the Additional Plug-ins Folder when that preference is set, and otherwise Illustrator's own *Plug-ins* folder under *Program Files*, which asks for administrator rights once.

For development, *Program Files* is the wrong place, and on a machine where your account is not an administrator it is not available at all — Windows asks for an administrator's password rather than offering a button. Use Illustrator's Additional Plug-ins Folder instead, which needs no rights whatsoever:

```powershell
.\tools\sideload.ps1 -Path "$env:LOCALAPPDATA\Adobe Illustrator Plug-ins\30"   # the shared folder, 30 being Illustrator 2026
.\tools\sideload.ps1 -Path "$env:LOCALAPPDATA\Adobe Illustrator Plug-ins\31"   # the same, for Illustrator 2027; -Show and -Restore then take -Generation 31
.\tools\sideload.ps1 -Show                                          # what it is set to now
.\tools\sideload.ps1 -Restore                                       # put the setting back
```

The preference lives in Illustrator's own preferences file rather than anywhere a script can reach, so the tool edits that file; it refuses to run while Illustrator is open, because Illustrator rewrites the file when it exits and would undo the change. After that, deploying a new build is a file copy and a restart, with no prompt of any kind.

**Only one at a time.** If the same plugin is in both folders under the same file name, Illustrator says so and ignores the additional folder entirely. Under different file names it loads both and registers the effect twice.

Illustrator reads its plugin folders only at startup and holds the *.aip* open while it runs, so it has to be closed first; `tools\redeploy.ps1` does build, stop, install, and start in one step, and can turn the plugin's trace file on for the new session.

## Tracing

Set `LIVESHEAR_LOG` to a writable file path before starting Illustrator, and the effect records every evaluation: the art type it was handed, the angles it read, which bounds route answered, the anchor, and the matrix it applied. Read it back without leaving Illustrator with

```javascript
app.sendScriptMessage("LiveShear", "log", "");
```

Tracing is off when the variable is unset, which is the normal case.

## Running the tests

Six of them need no Illustrator at all. *probe-build.ps1* rebuilds both configurations from clean and inspects the binary; *run-mathtest.ps1* compiles the arithmetic under the effect against a handful of stub types and checks it against brute-force sampling; *test-solvers.py* checks the scripts that turn measurements into verdicts; *probe-about-placement.ps1* checks where the About window opens, with a plain window standing in for the host; *test-sideload.ps1* checks the edit *sideload.ps1* makes to the preferences; and *test-helpers.ps1* checks the search for build-machine paths in the binary, that the tools act only on the Illustrator they drive and answer only its warnings, and that none of them copies or pastes without asking whether it may and putting back what was there.

```powershell
.\tools\probe-build.ps1          # warnings, identity, linkage, embedded paths
.\tools\run-mathtest.ps1         # the affine algebra and the Bezier extremes
python .\tools\test-solvers.py   # the scripts that judge
.\tools\probe-about-placement.ps1   # where the About window opens
.\tools\test-sideload.ps1        # the preferences edit sideload.ps1 makes
.\tools\test-helpers.ps1         # paths inside a binary, and which Illustrator is driven
```

The arithmetic test exists because the effect measures paths itself, from their Bézier segments, before it asks the host anything, so an error there would move the reference point of every path. Here it is checked against brute-force sampling.

The rest of the suite drives a real Illustrator over COM; there is no mock. It drives Illustrator 2026, or Illustrator 2027 when the environment variable `AI_GENERATION` is `31`, and it quits and restarts that version without saving, so save your work there first. A session of the other version is never quit or ended: while one is open, the tools do not start Illustrator, and a tool that has to restart it stops with a message. Two probes take the foreground: *probe-dialog.ps1* presses *Shift* once, and *probe-gpu.ps1* presses *Ctrl+E*. With the environment variable `LIVESHEAR_QUIET` set to `1`, they do neither: arrow keys are only posted to the dialog, and the preview mode is switched by menu command or not at all. Two probes copy and paste once: *probe-everyday.ps1* and *probe-behavior.ps1*. *tools/keep-clipboard.ps1* keeps in memory what was on the clipboard and puts it back within seconds, unless something newer is there by then. With `LIVESHEAR_NO_CLIPBOARD` set to `1`, they leave that check out, and the test matrix lists it as not run. Start Illustrator, then:

```powershell
.\tools\probe-release.ps1        # every art type against the native shear command
python .\tools\solve-release.py  # turns the raw numbers into verdicts
.\tools\probe-appearance.ps1     # stack order, two instances, reorder, delete
.\tools\probe-persistence.ps1    # save, close, reopen, edit, save, reopen
.\tools\probe-export.ps1         # PDF and SVG
.\tools\probe-fills.ps1          # gradients and patterns, compared in pixels
.\tools\probe-stability.ps1      # identity, drift, performance, bulk documents
.\tools\probe-limits.ps1         # hostile parameter values
.\tools\probe-dialog.ps1         # the dialog, driven through the window manager
.\tools\probe-undo.ps1           # undo, redo, and how many steps an edit costs
.\tools\probe-anchor.ps1         # which bounds the native command anchors on
python .\tools\solve-anchor.py
.\tools\probe-theme.ps1          # the dialog against Illustrator's own brightness
```

*probe-theme.ps1* restarts Illustrator once per brightness setting and once more to put the machine back, because Illustrator applies that preference only at startup: written through scripting it reads back as the new value while the running application goes on drawing itself, and reporting its colors, at the old one.

Two more are run separately, because each has to take the plugin out and put it back:

```powershell
.\tools\probe-missing-plugin.ps1 -CrashTrials 6   # what a machine without it sees, and crash arm A
.\tools\probe-crash-ab.ps1 -SkipArmA              # crash arms B and C, interleaved
```

Arm A of the crash experiment runs inside the missing-plugin probe on purpose: that probe already arranges for the plugin to be absent, and arranging it twice would mean doing the same work again. Installed through the Additional Plug-ins Folder, taking it out is deleting a file you own, so neither of these needs administrator rights any more.

The missing-plugin probe needs a helper alongside it, because opening a document whose effects are missing raises Illustrator's own modal warning and a modal blocks the scripting call that raised it:

```powershell
$job = Start-Job -FilePath .\tools\dismiss-warnings.ps1 -ArgumentList 12
.\tools\probe-missing-plugin.ps1
Receive-Job $job -Wait
```

`DONTDISPLAYALERTS` does not cover that one — it suppresses alerts a script causes, and this is raised while a document opens.

And one that is only worth running when the host has just died:

```powershell
.\tools\probe-sequence-crash.ps1 -Trials 3        # the same work with and without the effect
```

Or the main suite in order, which also regenerates both matrices:

```powershell
.\tools\run-release-suite.ps1
```

Each writes its raw output under *docs/evidence/*. [RELEASE_TEST_MATRIX.md](RELEASE_TEST_MATRIX.md) is generated from those files.

The measurement library the probes share is *tools/harness.jsx*. Illustrator keeps the globals of one `DoJavaScript` call alive for the next, so it is sent once per session and every probe afterward is a short call into `LS.*`. Its fixtures are deliberately asymmetric: a centered square cannot tell a geometric anchor from a visible one.

## Cutting a release

The order matters, because the build probe rebuilds and a rebuild is not the same file.

MSVC stamps a link timestamp into the binary, so building the same source twice produces two different SHA-256s. Nothing here sets `/Brepro`. That means the binary cannot be tied to its source by hash alone, and it means a suite that rebuilds halfway through has stopped testing the artifact it started with.

So:

```powershell
git commit ...                                   # a clean tree first
.\tools\probe-build.ps1 -Year 2026 -SdkRoot "<path to>\Adobe Illustrator 2026 SDK"   # rebuild, record the commit and the hash
.\tools\probe-build.ps1 -Year 2027 -SdkRoot "<path to>\Adobe Illustrator 2027 SDK"
```

Then test each edition in its own Illustrator, with the other one closed. For Illustrator 2027, set `$env:AI_GENERATION = '31'` first, and give *make-test-matrix.py* the folder *docs\evidence\2027* and the file *docs\RELEASE_TEST_MATRIX_2027.md*:

```powershell
.\tools\install.ps1 -Edition                     # install that exact file
$env:LIVESHEAR_LOG = "$env:TEMP\liveshear.log"   # the blend and dialog probes read it
.\tools\run-release-suite.ps1 -SkipBuildProbe    # test it without rebuilding it
.\tools\probe-effect-matrix.ps1                  # the four probes the suite leaves out
.\tools\probe-about-placement.ps1
.\tools\probe-sequence-crash.ps1 -Trials 3
$job = Start-Job -FilePath .\tools\dismiss-warnings.ps1 -ArgumentList 12
.\tools\probe-missing-plugin.ps1
Receive-Job $job -Wait
python .\tools\make-test-matrix.py docs\evidence docs\RELEASE_TEST_MATRIX.md
```

And pack both:

```powershell
.\tools\make-release.ps1                         # one archive for each Illustrator, from the files that were tested
```

*make-release.ps1* builds nothing. It refuses a plugin that is missing or is not the one its own year's build record names, any evidence file older than that record, a result file that is missing or holds a failed check, a check that was not run other than the one that needs the clipboard, a test matrix older than its results, source in *plugin* that changed after the build, and any text that still has a `[PENDING` note where a result belongs. The suite does not run those four probes. If Illustrator dies during the effect matrix, run it in groups with `-Case`, each in a fresh Illustrator, and join the rows under one header.

What ties the artifact to the source is *tools/probe-build.ps1* recording the commit it built at and whether the working tree was clean, in *evidence/build.txt* and *evidence/2027/build.txt*, alongside the hash of what came out. Everything after that step uses that same file.

Before committing, both gates of the development workspace, which are kept outside this repository:

```powershell
python .workspace\tools\housestyle.py --check <repo>
python .workspace\tools\privacy.py --check --tracked <repo>
```

The second one matters here more than in most repositories: the probes write paths into the evidence, and the evidence is committed. Every probe transcript and result file goes through `Hide-Personal` in *tools/ai.ps1* on the way out, so a generated file comes back redacted rather than needing to be scrubbed each time.

## The scripting bridge

The plugin answers `app.sendScriptMessage("LiveShear", selector, arguments)` with a set of selectors used by the probes: `version`, `log`, `registry`, `appearance`, `selection`, `geometry`, `matrix`, `apply effect`, `set param`, `delete param`, `move effect`, `remove effect`, `count effects`, `bounds`, `bounds flags`, `edit effect`, `dialog memory`, `menu groups`, `effect menu`, `about`, and `native shear`.

**Status: a test interface, not a public API.** It is unsupported, undocumented beyond this paragraph, and carries no stability guarantee whatsoever: selectors may change meaning, change arguments, or disappear between any two versions without a note. Do not build anything on it.

It is in the shipped binary on purpose, so that the binary which passes the tests is the binary that ships — a test suite that runs against a different build than the one users get is testing the wrong thing. Two questions follow from shipping it, and both have been answered rather than assumed:

**Does it grant anything?** No. Everything it reaches is reachable through Illustrator's own scripting and action interfaces, which any script already has. `native shear` plays Illustrator's own shear action; `apply effect` applies an effect by name; `dialog memory` reads or resets what this plugin's dialog remembers, one entry of which is its own line in Illustrator's preferences file; the rest read state or edit this plugin's own parameters. There is no network or process access in any of it, and the only file it touches is the plugin's own trace, which `log` reads back when tracing is on.

**One trap, if you use it for testing.** `set param` writes the effect's parameter dictionary in place. An object and its duplicate *share* an art style until something forks it, so editing either one through the bridge moves both. Editing through the dialog does not: that goes through `EditEffectParameters` and `UpdateParameters`, which forks the style properly. A test that used the bridge to check two duplicates were independent reported a defect that does not exist for anyone using Illustrator — which is why *tools/ai.ps1* has `Invoke-ShearDialog`, and why the case is driven that way instead.

**Can a malformed message hurt the host?** Every argument is parsed defensively. Numbers go through `atof`, which yields zero rather than throwing on nonsense; missing fields take documented defaults; and every index that reaches a host API is range-checked first against the actual number of post-effects — including the destination index of `move effect`, which was not, and which would otherwise have handed `InsertNthPostEffect` whatever a caller sent. A selector that is not recognized returns a message and does nothing.

If you would rather it were not there at all, `HandleScriptMessage` in *LiveShearPlugin.cpp* is the only entry point; removing the `kCallerAIScriptMessage` branch in `Message` removes the whole surface. The test suite stops working at that point, which is the trade.
