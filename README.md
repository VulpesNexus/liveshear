# LiveShear

A non-destructive **Shear** effect for Adobe Illustrator, at *Effect > Shear…*.

<p align="center"><img src="docs/shear-dialog.jpg" alt="The Shear dialog, drawn in Illustrator's dark interface colors: a Shear Angle slider reading 0.0 degrees; an Axis row with Horizontal, Vertical, and Angle buttons, Horizontal selected; an Axis Angle row grayed out at 0.0 degrees; a ticked Preview check box; and Reset, Cancel, and OK buttons." width="432"></p>

## Why

Illustrator can shear an object through *Object > Transform > Shear…*, but that rewrites the geometry in place. Its Appearance system has no equivalent: the built-in *Transform* effect offers move, scale, rotate, and reflect, and stops there. Shear is the one ordinary affine degree of freedom that never made it into the non-destructive stack.

This adds it. The artwork underneath is never touched — text stays live text, paths stay editable paths, and deleting the effect gives back exactly what you started with.

## Install

**Do not double-click *LiveShear.aip*.** It is a plugin, not a document; double-clicking it makes Illustrator try to *open* it as artwork and answer that the file format is unknown. Nothing is wrong with the file when that happens.

1. Quit Illustrator. It reads its plugin folders only at startup, and holds the *.aip* open while it runs.
2. Download the archive for your Illustrator from the [latest release](../../releases/latest) and put its *LiveShear.aip* in the folder for that Illustrator, creating the folder if it is not there. The number is Illustrator's version number. With both installed, each gets the file from its own archive.

   | Illustrator | Archive | Folder |
   | --- | --- | --- |
   | 2026 | *LiveShear-0.1.4-Illustrator-2026.zip* | `%LOCALAPPDATA%\Adobe Illustrator Plug-ins\30` |
   | 2027 | *LiveShear-0.1.4-Illustrator-2027.zip* | `%LOCALAPPDATA%\Adobe Illustrator Plug-ins\31` |

3. Start Illustrator, open *Edit > Preferences > Plug-ins & Scratch Disks*, tick **Additional Plug-ins Folder**, choose that folder, and restart. Each Illustrator version keeps its own preference, so set it once in each.

No administrator rights are needed for any of it, and `.\tools\sideload.ps1 -Path <folder>` sets the same preference from a script, for the Illustrator the folder is named after.

**Share that folder with your other Illustrator plugins.** Illustrator has one Additional Plug-ins Folder, not a list, so pointing it at a folder holding this plugin alone stops every other plugin you installed that way from loading.

From a clone with [an edition built in it](docs/BUILDING.md#one-edition-for-each-illustrator), `.\tools\install.ps1 -Edition` copies the plugin for you (with `-Year 2027` for Illustrator 2027). It replaces a copy that is already installed; with none, it uses the Additional Plug-ins Folder when that preference is set, and otherwise Illustrator's own *Plug-ins* folder under *Program Files*, which needs administrator rights and asks for them. Keep one copy per Illustrator, [never two](KNOWN_LIMITATIONS.md#two-copies-installed-at-once-give-two-shear-commands). To uninstall, delete the *.aip*, or run `.\tools\install.ps1 -Uninstall` (with `-Year 2027` for that version); nothing else is installed, and no services, registry entries, or startup items are involved.

## Use

Select some artwork and choose *Effect > Shear…*. The effect sits on the *Effect* menu itself, below Illustrator's own submenus, with the other third-party effects — Illustrator will not let a third-party effect join one of its own submenus, and [the investigation](LIVE_SHEAR_INVESTIGATION.md#where-the-menu-item-goes) has the measurements.

- **Shear Angle** is how far the artwork leans, in degrees, from −89° to 89°. Positive values lean the leading edge forward, the same direction Illustrator's own *Shear* command leans it.
- **Axis** is the direction the shear runs along, chosen the way Illustrator's own *Shear* dialog chooses it. *Horizontal* is the familiar italic slant and *Vertical* runs it up the page; both lock the **Axis Angle** slider at 0° or 90°. *Angle* unlocks the slider for any direction in between, and keeps what you typed if you look at *Horizontal* or *Vertical* and come back. The arrow keys move between the three. An axis of φ and one of φ + 180° describe the same shear.
- **Rotated artwork** keeps its slant only if the axis turns with it. The effect is applied after the object's own rotation, so the shear stays lined up with the page. After rotating by some angle, select *Angle*, set **Axis Angle** to that angle, and leave **Shear Angle** as it was. For a quarter turn either way, that is *Vertical*.
- **Preview** updates the artwork as you drag. *Cancel*, *Escape*, and the window's close button all put everything back exactly as it was; *OK* and *Enter* commit.
- A new Shear opens with the angles and axis you last committed, like Illustrator's own dialogs. Editing a Shear from the *Appearance* panel opens with that effect's own values instead. The angles are kept until Illustrator quits, and the *Preview* box stays the way you left it, across restarts too. *Reset* goes back to no shear along *Horizontal*.
- The numeric fields take a decimal point or a decimal comma, ignore a degree sign, and respond to the up and down arrow keys — by ten degrees with *Shift* held. They work to a tenth of a degree, which is what the sliders carry and what the fields show.
- The window takes its colors from Illustrator, down to the title bar, so it matches whatever you have set under *Edit > Preferences > User Interface > Brightness*. Illustrator applies that setting when it starts, so the dialog that matches is one opened after a restart.

The artwork is sheared about the center of its **geometric** bounds, which is the reference point *Object > Transform > Shear* uses. With several objects selected, each is sheared about its own center, where the native command shears the whole selection about one; group them first to shear them as one. The effect anchors on what the appearance stack hands it, so an *Offset Path* or a *Transform* below the Shear moves that center with it; put the Shear at the bottom of the *Appearance* panel to anchor on the bare geometry. [docs/BEHAVIOR.md](docs/BEHAVIOR.md) covers the two cases where Illustrator is not consistent about this, and how the stacking was checked against Illustrator's own shear.

**Sending a file to someone without the plugin** is safe: Illustrator warns, opens the document, and still draws the artwork sheared, with the source geometry and live text intact. What stops is the effect, so an edit made there renders against the old shape until the plugin is back. That is Illustrator's behavior for [any missing effect](KNOWN_LIMITATIONS.md#documents-opened-without-the-plugin-keep-drawing-but-stop-updating).

## Requirements

**Illustrator 2026 or 2027**, 64-bit, on Windows. Each has an archive of its own; the two hold the same program, built against each year's SDK. What is claimed here was measured on Windows 11 build 10.0.26200 against Illustrator 2026 (30.8.3) and Illustrator 2027 (31.0.1), each with its own archive's plugin and the same tests. Windows 10 is expected to work and has not been run.

It does not load in Illustrator 2025. Given its own folder and its own preference there, an earlier build made for 2026 did not load: an older Illustrator needs a build made against its own SDK. No Visual C++ redistributable is needed: the three runtime files the plugin uses are the ones *Illustrator.exe* names itself.

## Limits

Windows only; the shear angle stops at ±89°; the reference point is always the center; brushed artwork and stroked text cannot match the destructive command, and no live effect can; the dialog has been seen on a display scaled above 100% outside Illustrator only; and GPU preview was not compared with CPU preview.

[KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md) has the full list, with what each one is and whether there is a way around it. [docs/SUPPORT_MATRIX.md](docs/SUPPORT_MATRIX.md) says which kinds of artwork are verified, which cannot match the native command, and which are untested.

## Documentation

Every claim above comes from a probe that drives a real Illustrator over COM; there is no mock. The current run is **364 checks for Illustrator 2026 and 361 for Illustrator 2027, none failed**, against the exact binaries in the release. It was run by script; nobody tried this version by hand. [docs/RELEASE_TEST_MATRIX_2027.md](docs/RELEASE_TEST_MATRIX_2027.md) has the results for 2027.

- [docs/BEHAVIOR.md](docs/BEHAVIOR.md) — where the shear anchors, and how it stacks
- [docs/RELEASE_TEST_MATRIX.md](docs/RELEASE_TEST_MATRIX.md) — every check and its result, generated from the raw output
- [docs/RELEASE_READINESS.md](docs/RELEASE_READINESS.md) — the release assessment, with evidence
- [docs/evidence/](docs/evidence/) — what each probe actually printed
- [docs/BUILDING.md](docs/BUILDING.md) — toolchain, SDK, how to run the suite, and the scripting bridge
- [LIVE_SHEAR_INVESTIGATION.md](LIVE_SHEAR_INVESTIGATION.md) — why this is a standalone effect rather than an extension of Adobe's *Transform*, and what was ruled out on the way

## License

**GPL-3.0-or-later**, with an **Adobe Illustrator SDK linking exception** ([LICENSE](LICENSE), [LICENSE-EXCEPTION](LICENSE-EXCEPTION)). The exception is load-bearing rather than boilerplate, and LICENSE-EXCEPTION says why. It comes with **no warranty**; the [documentation](#documentation) and the [known limitations](KNOWN_LIMITATIONS.md) are what is offered instead of a promise.

Not affiliated with, endorsed by, or connected to Adobe. *Adobe*, *Illustrator*, and *Adobe Illustrator* are trademarks of Adobe Inc.

Vibecoded by [Vixen420](https://github.com/VulpesNexus) in September 2026. Copyright © 2026 Vixen420.
