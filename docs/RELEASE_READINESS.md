# Release readiness

## A. Verdict

**RELEASABLE, WITH DOCUMENTED LIMITATIONS**, as 0.1.4.

Both binaries have been run in their own Illustrator, and every result below was measured against the artifact being packaged rather than against an earlier one, with one stated exception: the crash comparison in section Q, which was measured against 0.1.1 and not repeated for the three releases since, none of which changed code that its trials reach. Source artwork is safe in every case the suite can construct: the effect's own path anchors are compared before and after in all 61 artwork cases and never move. The reference point matches Illustrator's own shear command for every kind of artwork the suite can build, along both axes. Claims in the README, the release notes, and the limitations list were checked one at a time against the evidence behind them, and several were weakened or corrected because the evidence did not support them.

What keeps this from being an unqualified release is a short list of bounded, named limitations, none of which risks a document, and none of which the release candidates closed:

- **Display scaling above 100% has not been seen in Illustrator.** The layout is proven by arithmetic at five scales, the dialog's own code was run at up to 200% in a virtual machine, outside Illustrator, and in Illustrator the dialog was sent the message of a change of scale, up to 250%, on a monitor at 100%.
- **GPU preview was not compared**, because no menu command switched the preview mode, and the run pressed no keys.
- **Nothing in this version was tried by hand.** Every check is a script's. The arrow keys with *Shift* held are among what no script covered.
- **Windows 10, and Illustrator versions other than the ones in section B, are expected rather than verified.** Illustrator 2025 does not load a build made for 2026.
- **Brushed and stroked-text artwork cannot match the destructive command**, and no live effect can — on brushes Adobe's own effect misses its own command as well, which was measured as the control. On all of that artwork the effect is the more exact of the two.
- **Two crashes of Illustrator 30.8.3 under the scripts are unexplained.** Each came once: one partway through one of twelve sessions that applied the effect from its menu item and dialog, the other in the export probe, which passed when it ran again. Section Q has the numbers.
- **A script that places a picture and applies the effect through the test bridge often loses Illustrator** when the last document is closed, with 0.1.3, too. The same work from the menu item and dialog did not. Section Q has the numbers.
- **Illustrator itself crashes under sustained scripted document churn.** The plugin is not necessary for it, and having it loaded does not detectably change how often it happens — three arms of six trials each, no difference between any pair. An experiment that size excludes a large influence, not a small one.

Section T says what would have to change for those qualifications to come off.

## B. Exact build

| | |
| --- | --- |
| Plugin version | 0.1.4 |
| Editions | one for Illustrator 2026 and one for Illustrator 2027: the same program, built against each year's SDK |
| Binaries | *LiveShear.aip* in both; size and SHA-256 in [evidence/build.txt](evidence/build.txt) for 2026 and [evidence/2027/build.txt](evidence/2027/build.txt) for 2027 |
| Commit | recorded in the same files, with whether the working tree was clean |
| Illustrator | 2026, version 30.8.3, and 2027, version 31.0.1, both 64-bit — **each binary has been loaded and driven by its own** |
| SDK | Adobe Illustrator 2026 SDK, build 114, and Adobe Illustrator 2027 SDK, build 84 |
| Compiler | MSVC 14.44.35207, C++17, `/W4`, x64 |
| Windows | Windows 11, 10.0.26200 |

Both configurations rebuild from clean with zero warnings and zero errors. Each Release binary links only the retail C runtime, exports the entry point Illustrator looks for, carries the PIPL resource, names *VulpesNexus* rather than Adobe as its publisher, and contains no path from the machine that built it.

**It needs nothing installed alongside it.** Its dependencies are Windows system libraries, the Universal CRT — part of Windows 10 and later — and `MSVCP140.dll`, `VCRUNTIME140.dll`, and `VCRUNTIME140_1.dll`. Those three are named by *Illustrator.exe* itself, so a machine that can start Illustrator already has them and no redistributable is required. Nothing from the SDK, from the developer's machine, or from the test harness is linked.

**What ties this artifact to that source is the commit, not the hash.** MSVC stamps a link timestamp into the PE header, so building the same source twice gives two different files: three builds of this source produced three different SHA-256s. Hash reproducibility would need `/Brepro`, which this project does not set. So the chain is: the build probe rebuilds both configurations from clean, records the commit it was at *and* whether the working tree was clean, and hashes what came out; each archive is assembled from that same file rather than from a fresh build, so the binary a user receives is the one whose hash is in the evidence.

The build probe reports the working tree as it stood when it ran. The records cited here were taken at 6f4f3d5, on a clean tree; nothing that is built has changed since. Each binary was then installed and driven through the whole suite in its own Illustrator before being packed. *tools/make-release.ps1* refuses to pack a binary other than the one its year's record names, one claiming Adobe as its publisher, or one carrying an absolute path from this machine.

**The recorded commit is the published one.** Both build records name the same commit, 6f4f3d5 (*Say plainly how the slider handles looked before 0.1.4*), built on a clean tree. This repository's history was rewritten on 2026-09-15 to remove absolute paths that earlier evidence had recorded, which is why the 0.1.1 record named a hash that no longer exists; this commit came after that rewrite, so the hash in the record is the hash on GitHub.

## C. Architecture

One standalone live effect, registered as a post-effect accepting any input art but plugin groups, at *Effect > Shear…*. Its `Go` handler reads two angles from the parameter dictionary, takes the center of the incoming artwork's geometric bounds as the reference point, builds one matrix, and calls `AITransformArtSuite::TransformArt` once.

It is not an extension of Adobe's *Transform* effect because it cannot be: that effect has no shear state to expose, and no public interface adds behavior to an effect another plugin registered. [LIVE_SHEAR_INVESTIGATION.md](../LIVE_SHEAR_INVESTIGATION.md) has the evidence for both.

## D. Native equivalence

Each fixture is built twice, one copy carrying the live effect and the other sheared by *Object > Transform > Shear* with the same angles, and the two are compared on visible bounds. The live copy's own path anchors are compared before and after, because an effect that rewrote its own source would still look right and would still be wrong.

**61 cases: 55 matched, 4 differ for a reason that is proven rather than argued, and 2 could not be measured. None failed.** [RELEASE_TEST_MATRIX.md](RELEASE_TEST_MATRIX.md), [evidence/release-verdicts.tsv](evidence/release-verdicts.tsv).

**Not one case moved the source geometry.**

The tolerance is five thousandths of a point, about two microns — four hundred times finer than a 2400 dpi imagesetter can place a dot. It is not tighter because Illustrator will not report bounds more precisely than that where text is involved: the residues that turn up are 0.000488 and 0.000977 pt, which are 1/2048 and 1/1024 exactly, the last bit of a float32 rather than a measurement of anything.

The four that differ for a proven reason are the three brushes and stroked text; section R establishes why that is the only possible answer, and why on those four this effect is the one that gets the shear exactly right. The two that could not be measured are a zero-height line and a single-anchor path — Illustrator's own command declines to shear either, so there is nothing to compare against, and they are recorded as inconclusive rather than as agreement.

The arithmetic underneath is checked separately and without a host: **3,465 checks**, covering the matrix at every angle and axis, the determinant, the reference point as a fixed point, the exact extent of cubic Béziers against a hundred thousand samples each, the angle sanitizing, the dialog layout at five display scales, and which axis button an angle selects, which values the dialog opens with, and when a field holds a new value. [evidence/mathtest.txt](evidence/mathtest.txt).

## E. Reference point

**Settled, and it moved during this sprint.** Illustrator's own shear anchors on the center of the selection's **geometric** bounds: the Bézier outline, with strokes, effects, and the glyphs of area text excluded.

Two independent measurements agree.

The first fits the anchor out of artwork the native command actually produced. A shear along axis 0 displaces x in proportion to distance from the reference point's y and leaves y alone, so a straight-line fit through the anchors recovers the y exactly; axis 90 recovers the x. Every discriminating case comes back geometric, with residuals around 10⁻¹⁰. Fixtures whose geometric and visible centers coincide cannot tell the two apart and are reported as not discriminating rather than counted as agreement. [evidence/anchor-verdicts.tsv](evidence/anchor-verdicts.tsv).

The second works for artwork that has no path anchors to fit a line through — text, symbols, rasters. Two shears of the same angle about different reference points differ by a pure translation and nothing else, so subtracting the two bounding boxes recovers how far apart the reference points were, in points. **44 of 52 cases: the same reference point, exactly. Not one case anywhere shows a reference point in a different place.** The remaining 8 are the brushes and stroked text, where the two results differ by more than a translation — which means the difference is in what was transformed, not in where it was anchored. [evidence/artwork-anchor.txt](evidence/artwork-anchor.txt).

That covers paths open, closed, compound, and self-intersecting; groups plain, nested, clipped, and transformed; point, area, multi-line, stroked, retyped, resized, and deliberately off-center text; symbol instances; embedded rasters; and artwork rotated, scaled, or reflected before the effect was applied.

**Three things were wrong and were fixed, all found by pointing the measurement at artwork nobody had measured before:**

1. **The bounds flags were an invalid combination.** `kControlBounds` cannot be combined with `kNoStrokeBounds` or `kNoExtendedBounds`; together they return `kBadParameterErr`. Every request the effect made of the host failed, and it fell back to computing the box itself every single time. The previous release report explained those failures as the host declining to measure art outside the document tree — a satisfying story that was not what was happening. The SDK header is also wrong that `kNoExtendedBounds` implies `kNoStrokeBounds`: on a mitered triangle it leaves the 600 pt spike of the miter in. The flag table this was read off is in [evidence/bounds-flags.txt](evidence/bounds-flags.txt), and the `bounds flags` script selector prints it on demand.

2. **A clipping group anchors on its clip path**, not on the union of its children — even though the geometric bounds Illustrator *reports* for such a group are that union. Measured at 10 pt in y and 20 pt in x on one fixture, and settled with a clip path larger than what it clips, where the mask's box and the visible result are different rectangles: the native command follows the mask.

3. **Area text anchors on its frame, not its glyphs.** A frame whose ascenders overshoot its rectangle came back 3 pt taller than the rectangle, putting the reference point 1.5 pt from the native one.

The effect walks the artwork itself in preference to asking the host, for two reasons that are now measured rather than assumed: it measures paths from their segments, solving each cubic's derivative for the true extremes rather than taking the hull of the control points; and the host's own answer for a clipping group is the wrong box for this purpose. Where it does ask — text, symbols, rasters — it asks one leaf at a time, with flags that return exactly what the DOM calls `geometricBounds`.

The reference point is taken from the artwork the appearance pipeline hands the effect, not from the original object. That is deliberate, it is what makes the effect compose, and section G proves it rather than asserting it.

## F. Supported artwork

[SUPPORT_MATRIX.md](SUPPORT_MATRIX.md), generated from the release matrix rather than written by hand, and listing what the suite does not cover as untested rather than omitting it.

**Gradients and pattern fills shear with the artwork.** Rendered by the effect and by the native command, exported at the same size and compared pixel by pixel, a linear gradient, a radial gradient, and a pattern fill differ in **not one sampled pixel**. The pattern case also discriminates: with the native command's *Patterns* option off, 4.075% of pixels differ, so the comparison can see a pattern that failed to shear and is not merely holding two identical blanks against each other.

Pattern fills were reported as untestable in the previous release report, on the grounds that Illustrator would not draw one. That was wrong, and it is worth recording because the wrong conclusion was the comfortable one. A pattern assigned as `new PatternColor()` with its `.pattern` set reads back correctly through the DOM and draws nothing whatsoever; the identical pattern assigned from a swatch draws. Measured side by side in one document: the first contributes no non-white pixel, the second nearly two thousand. Three different ways of building a tile had all failed for that one reason — every one of them ended at the same constructor.

## G. Appearance composition

**18 of 18.** [evidence/appearance.txt](evidence/appearance.txt).

Substitution holds in both directions, which is the strong form of the claim:

- A *Transform* above a live Shear renders exactly what that *Transform* renders above Illustrator's own shear.
- A live Shear above a *Transform* renders exactly what Illustrator's own shear renders on that *Transform* expanded into real geometry.
- The two stack orders differ from each other, so the effect is not ignoring its position.
- Two Shear effects on one object render as two successive native shears.
- Editing one instance leaves the other alone; forty reorders leave the result unchanged; swapping them changes it; deleting one leaves the other intact; deleting the last restores the artwork.

Stack-order dependence is therefore a consequence of composition semantics and not an implementation accident. It is described in the README as how the effect works, rather than in the limitations as a defect.

## H. Persistence

**5 of 5.** One effect on a path, on live text, and on stroked art; two Shear effects; and Shear with a *Transform*. Each is saved, closed, reopened, edited through the parameter dictionary, then saved and reopened again. [evidence/persistence.txt](evidence/persistence.txt).

## I. Export

**12 of 12.** PDF and SVG, for a rectangle, a stroked rectangle, point text, a group, a gradient fill, and a clipping group: the exported file, opened back in Illustrator, has the same visible bounds as the canvas and contains no raster image. Point text is still a text frame in both formats. [evidence/export.txt](evidence/export.txt).

## J. Serialization and parameter safety

Two questions, both answered against this binary.

**Hostile values.** One function makes an angle safe, and every route a value can arrive by passes through it. 90°, ±180°, 10⁹, ±∞, and NaN all come out inside ±89°, wherever they were written — including straight into the parameter dictionary by a script, and including a saved document that stores 90, which reopens clamped rather than hanging. Each redraw runs behind a watchdog, so a value that made the effect fail to return would be reported as a hang rather than hanging the run. [evidence/limits.txt](evidence/limits.txt).

**Hostile shapes.** A parameter block this version did not write: no schema key at all, a schema number from a version that does not exist yet, a nonsense schema, a missing angle, a missing axis, an angle stored as text, an angle stored as a flag, and a block with no keys at all. Every one renders safely and deterministically. [evidence/schema.txt](evidence/schema.txt).

The schema number is worth having rather than decorative, and that was measured too: a block carrying a later version's keys survives **the plugin's own dialog writing it back** — not merely the test bridge — and the block is stamped with the version that last wrote it, so it says what it means rather than what it used to mean. That is what lets a reference-point control be added later without making existing documents ambiguous.

## K. Blends

**12 of 12.** [evidence/blend.txt](evidence/blend.txt).

The effect implements Illustrator's interpolation handler, and until this sprint nothing had ever driven it — executable code in a shipped binary that the host may call on its own. Illustrator **does** call it while building a blend. Since no script can observe that, the handler writes to the plugin's trace and the probe reads it back.

The axis takes the short way round modulo 180, which is the arithmetic that is easy to get wrong, and it was checked where a naive midpoint would give the wrong answer: an axis of 179° blended with 0° passes through 179.5° rather than 89.5°; 179° with 1° passes through 180° rather than 90°; 89° with −89° passes through −90° rather than 0°.

## L. Dialog

Driven through the window manager from a second process, because the call that opens the dialog blocks until it closes. The checks that need to know what the artwork did *during* the dialog read the plugin's own trace, and the probe now verifies that tracing is actually live before relying on it — Illustrator reads `LIVESHEAR_LOG` from its own environment, so setting it after Illustrator has started does nothing, and a check that silently loses its instrument is worse than one that says so.

OK commits; Cancel, Escape, and the title bar's close button each restore both the artwork and the parameter; Enter commits; dragging through several positions does not compound; a value typed with a decimal comma or with trailing text commits; the arrow keys nudge; and the title and labels read back as the code points they should be.

**The axis is chosen the way Illustrator's own *Shear* dialog chooses it**, new in 0.1.2: *Horizontal*, *Vertical*, and *Angle* buttons above the *Axis Angle* row. Like Illustrator's, the buttons are names for two angles rather than new state, so a document saved by 0.1.2 holds the same keys 0.1.1 wrote. The probe checks that *Vertical* and *Horizontal* set the axis and shear the artwork that way with the angle row locked, that *Angle* gives back the angle it held after a look at *Horizontal*, that Cancel leaves the stored axis alone whatever buttons were pressed, that the arrow keys move between the buttons and wrap, that the arrow keys on *Preview*, *Reset*, *Cancel*, and *OK* do not move the axis, and that *Reset* goes back to *Horizontal* with no shear. Which button opens selected is derived from the stored axis, and only the exact angles name one: an axis of −90° shears like 90° but opens under *Angle*, so pressing OK does not rewrite it.

Why the buttons matter was measured in Illustrator during development rather than argued, and that measurement is not part of the suite. The effect runs after the object's own rotation, and Illustrator sends a live effect no notice of a rotation — the message that reaches it on a transform carries a scale factor and nothing else — so the shear stays lined up with the page. Setting the axis to the rotation angle keeps the slant: at 90°, −90°, and 37°, the result matched the original sheared and then rotated to within 0.000001 pt, while an axis left at 0° missed by 7 to 18 pt. What the suite does keep is the premise: the release matrix's `rotatedRect` case, a rectangle rotated 37° and then sheared along an axis of 0°, matches Illustrator's own command, which shears along the page.

**A new Shear opens with the values last committed**, as Illustrator's own dialogs do, and Illustrator does not provide that: the menu probe measures it handing a new instance the default parameters straight after a commit at 20°. So the plugin remembers the angles and the axis itself, until Illustrator quits, and the *Preview* box goes into Illustrator's preferences and survives a restart. That is the same split Illustrator's preferences file keeps for its own transform dialogs, a *Preview* flag each and no values. The menu probe checks that a new Shear opens on the last commit and that Cancel is not remembered; the dialog probe checks that an effect edited from the *Appearance* panel opens on its own values rather than the remembered ones, and that *Preview* opens the way it was left. Because the dialog now changes a person's session, both probes save and restore what it remembers, and the suite ticks *Preview* for its run and puts the person's own setting back afterward. **35 checks in the dialog probe and 11 in the menu probe, none failed, in each Illustrator.** [evidence/dialog.txt](evidence/dialog.txt), [evidence/menu.txt](evidence/menu.txt).

That last check exists because **a screen capture of the dialog found a defect no numeric check would have.** The window class was registered with the narrow entry point while `DefWindowProc` resolved to the wide one, so the title "Shear" was stored as its own bytes reinterpreted as UTF-16 and displayed as 桓槌r; the degree sign, written as UTF-8 into an ANSI call, came through the machine's code page as two half-width katakana. Every string the dialog touches now goes through the wide entry points, and the *Appearance* panel's description goes through `SetUnicodeStringEntry` rather than a plain `char*`. The picture is kept at [evidence/dialog.png](evidence/dialog.png).

**The dialog and the About window take Illustrator's own look**, new in 0.1.3. Text is in *Adobe Clean UX*, the typeface Illustrator carries in its own *dvaui.dll*, read at run time at the 13 pixels Illustrator's dialogs use, and push buttons are drawn the way Illustrator's are: fully rounded, the default filled in the accent color with white text, the others outlined, and a disabled one outlined in the disabled color. The code is *plugin/Source/HostLook.cpp*, shared with FreeDistort+ and Subgroup. It loads Direct2D rather than linking it, and when the typeface or Direct2D is missing, the dialog keeps *Segoe UI* and flat buttons. Nothing the dialog does changed, so its checks are the ones 0.1.2 had, and they pass on the new look; [evidence/dialog.png](evidence/dialog.png) is the dialog as Illustrator shows it now.

Also fixed here: the dialog rounded one typed number three different ways. The slider rounded a half away from zero, the field's formatting rounded a half to even, and the state kept the unrounded number until something re-read the field — typing 18.25 committed 18.2 while the slider sat at 18.3. Rounding happens once now, on the way in, so the number shown, the slider position, and the value stored are the same number. The resolution that gives is a tenth of a degree, and that is stated in the limitations.

**An angle nobody touched stays as it was stored**, new in 0.1.4. A script can store more precision than a tenth of a degree, and through 0.1.3 pressing *OK* replaced it with the rounded number on screen. A field that still reads the same, and a slider handle clicked but not moved, now leave the stored angle alone. The dialog probe has a check for each.

**Where the window opens is now measured, and it was wrong.** The dialog opened in the top-left corner of the primary monitor on every invocation, for five releases, and the probe never noticed because it read the window's size, its caption, its labels, and everything it did, and never once a coordinate. The cause was `CW_USEDEFAULT`, which reads as "let Windows choose" and applies to overlapped windows only: for a popup, which this is, the coordinates are documented to be taken as zero. It is centered on Illustrator's window now and clamped into the work area of the monitor that lands on, and both are checked — the centers coincide exactly when Illustrator is maximized, and the clamp is driven rather than assumed by putting Illustrator in the corner at 487 × 140, where centering alone would open the dialog thirty pixels above the top of the desktop and it opens at the edge instead. The plugin's own trace records the position it chose, so the driver's measurement has a second source.

**The About window had the same defect and kept it for one release longer.** The fix above reached the Shear dialog and not the About box, because the two windows each carried their own copy of the placement arithmetic — so the About box went on centering on its owner with nothing to keep it on the desktop, which matters more there than here: its prose does not scroll, so a clipped one can only be dragged, not read. Both windows now place themselves from one function, in *plugin/Source/DialogPlacement.h*, and there is no second copy left to forget. The same file is in *Subgroup*, which shows the same window.

That window's placement is now measured too, and it never had been — [evidence/about-placement.tsv](evidence/about-placement.tsv), **15 checks, none failed**. It needs no Illustrator: where the box opens depends only on the host window's rectangle and the monitor that rectangle falls on, so *tools/probe-about-placement.ps1* stands a plain window in for the host and drives it against each screen edge, off each edge, and onto a monitor whose origin is negative — this machine has one, at x 2560, y −497, which is exactly where the old code's `SPI_GETWORKAREA` fallback would have reported the primary monitor's rectangle and been wrong. Each case also records where the old arithmetic would have put the box, because a check that passes equally before and after a fix has not tested the fix: **six of the ten land outside the work area**, and four needed no clamping and got none.

**High-DPI scaling is exercised outside Illustrator only.** The display Illustrator runs on here reports 96 dots per inch. The layout is arithmetic, and it is checked: every control's box comes from one table in *ShearLayout.h*, which the dialog builds from and the test reads, and the test walks it at 100%, 125%, 150%, 200%, and 250% checking that nothing leaves the window, nothing overlaps, every focusable control stays at least sixteen pixels across, and the tab order still reads left to right and top to bottom. That covers the layout and not the rendering. Since 0.1.4, the dialog also lays itself out again when it reaches a monitor with another scale. Its code was driven outside Illustrator in two ways: with the message Windows sends at that moment, at 100%, 125%, 150%, 175%, 200%, and 250%, and in a Windows 10 virtual machine whose display was set to 100%, 125%, 150%, 175%, and 200%. After a change to 175% or 200% there, the window could be up to 6 by 9 pixels larger than computed; nothing was cut off. Every control stood in its box with the text at the right size, and in the virtual machine, with a plain window in Illustrator's place, the dialog opened at the size computed for the scale.

**The slider handles stayed too small and too high at those scales, and it was a fault of the dialog.** A Windows trackbar sizes its handle by the size of a scroll bar and keeps it near its top edge, however tall its box is. Opened at 200% in the virtual machine, the handle reached row 39 of 52, and after a change to 200% it could end at row 30, so its middle sat well above that of its row. It is given its length now, so it fills its row, 48 of 52 pixels at 200%, and a drag with the mouse from the middle of the row moves it at every scale. The dialog probe checks the handles at 100% and, with the message alone, at 200%. In Illustrator 30.8.3 and 31.0.1, the message alone was also sent for 125%, 150%, 175%, and 250% ([2026](evidence/history/dialog-scales-2026-2026-12-25.txt), [2027](evidence/history/dialog-scales-2027-2026-12-25.txt)), and a mouse drag posted to the handle at 200% moved the angle from 18.3° to 55.2°. The dialog has not been dragged to a monitor with another scale in Illustrator: none was available.

## M. Undo and redo

**One pass through the dialog costs one undo step**, however many slider positions it went through. Applying the effect is one step, and redo puts it back. Deleting an effect and reordering the stack through the script bridge each cost one undo step too, and undo leaves the document coherent; a parameter edit made through the bridge is not an undo step, which is stated in the limitations. The source path is unchanged after all of it. [evidence/undo.txt](evidence/undo.txt).

## N. Performance

**50 to 67 ms per evaluation** in both versions, including Illustrator's own redraw, against 31 ms for the same loop with nothing to recompute — and no slower for a group of two hundred children than for one rectangle, which is what one matrix and one `TransformArt` call should look like. These are timings on a shared machine and move with whatever else it is doing: 0.1.3's run followed a restart and measured 47 to 50 ms, and 0.1.1's, on a busier machine, 61 to 70 ms on the same fixtures and the same code path. A document with two hundred independent Shear effects builds, saves, and reopens with all two hundred objects intact.

The earlier figures for this were negative, because the measurement was taken across the COM bridge and the round trip dwarfed the effect. Timing inside a single scripting call fixed it. [evidence/stability.txt](evidence/stability.txt).

## O. Ordinary use

Every other probe shears one scripted object in an empty document, which is not how anyone uses Illustrator. This one asks what a person would do in the first five minutes that nothing else had ever done. [evidence/everyday.txt](evidence/everyday.txt).

Selecting three objects at once and applying the effect gives all three the effect, **each sheared about its own center** — which is not what Illustrator's own command does with a multiple selection, since that shears the whole selection about one center. Neither is wrong: a live effect is applied per object and can only anchor on what it is handed. It is written into the README rather than left as a surprise.

Also covered: text set along a path, shearing one child of a group without disturbing its siblings, duplicating a sheared object and editing the duplicate, and copying one into another document. A graphic style carrying the effect to another object is **untested**, not covered: Illustrator has no scripting call that creates a graphic style, so the probe cannot set one up and records the case as untested rather than passing it. This paragraph listed it as covered through 0.1.1, which the evidence never said.

## P. Memory, resources, and what the code review found

The effect acquires no suites of its own beyond the import table the SDK manages, creates no temporary art, and holds no handle past the callback that gave it. The dialog registers one window class lazily and unregisters it at shutdown, creates one font, and deletes it after its modal loop rather than during `WM_DESTROY`, when the controls still hold it, and hands the application's own quit message back instead of swallowing it. Illustrator's typeface, which that font is made from when it can be read, is added to the process once and removed when the plugin shuts down. Illustrator quits cleanly in 1.4 to 5.6 seconds from each of four states the plugin can leave it in, with nothing new in the Windows event log.

Fixed across the two hardening sprints, each described where it lives: the reference point came from the wrong box; the parameter clamp lived in the dialog and so did not apply to a value from a saved document; `DeleteObject` on the dialog's font ran while the child controls still held it; the modal loop consumed `WM_QUIT`; the window class was never unregistered; six `reinterpret_cast<HMENU>(int)` conversions were narrowing in reverse on 64-bit; the arrow keys never reached the numeric fields because `IsDialogMessage` consumed them; the dialog mangled its own text; a preview that would change nothing still asked Illustrator to re-render; the binary claimed Adobe as its publisher; and the linker stamped the build machine's symbol path into the shipped binary.

Found and fixed in this sprint: the script bridge bounds-checked the source index of `move effect` but handed its *destination* index to `InsertNthPostEffect` unchecked.

**The script bridge ships enabled, deliberately**, so that the binary the tests pass against is the binary that ships. It is documented in [BUILDING.md](BUILDING.md) as a test interface with no stability guarantee. It grants no privilege a script does not already have through Illustrator's own scripting and action interfaces, and every argument that reaches a host API is range-checked first.

## Q. The host crash

Illustrator 30.7.0 dies with an access violation inside *Illustrator.exe* under sustained scripted document churn.

**Proven: this plugin is not necessary for it.** With *LiveShear.aip* out of the plugin folder altogether, six trials of up to sixty create/close cycles each — a fresh Illustrator every trial, nothing ever touching the effect — crashed four times, at 3, 11, 13, and 16 cycles; the other two completed all sixty ([evidence/history/crash-arm-a-2026-09-14.txt](evidence/history/crash-arm-a-2026-09-14.txt), measured against 0.1.1). The faulting offset was `0x18162a7` every time.

**Measured for 0.1.1, where before it was left open: having the plugin loaded does not detectably change how often it happens.** Three arms of six trials, interleaved, each trial in a fresh host — the plugin absent, the plugin loaded but never used, and the effect applied on every cycle ([evidence/history/crash-ab-2026-09-14.tsv](evidence/history/crash-ab-2026-09-14.tsv)).

| arm | crashed | cycles reached | mean |
| --- | --- | --- | --- |
| plugin absent | 4 of 6 | 60, 3, 11, 60, 16, 13 | 27.2 |
| loaded, never used | 4 of 6 | 3, 60, 18, 60, 20, 19 | 30.0 |
| effect exercised | 2 of 6 | 60, 60, 60, 10, 60, 26 | 46.0 |

Absent against loaded-but-unused is four of six against four of six: Fisher's exact test gives p = 1.000 on the counts, and an exact rank test on cycles reached gives p = 0.494. The arm that exercised the effect crashed *less* often rather than more, and that difference is not significant either — p = 0.567 on counts, p = 0.275 on cycles. No pair of arms is separated by anything.

**What an experiment this size can and cannot settle**, because the numbers above are easy to over-read in either direction. Six trials per arm can detect only a large difference. The smallest two-tailed p reachable on crash counts at this size is 0.0022, and it requires one arm to crash in every trial while another crashes in none; since the plugin-absent arm crashed four of six, no possible result in either other arm could have reached 0.05 on counts alone. Cycles reached is the more powerful comparison and is the one this conclusion rests on — it reaches p = 0.002 on complete separation — and it found nothing. So a large effect in either direction is excluded. A small one is not, and a null result at this size is not a demonstration that the plugin is irrelevant.

During this sprint the full suite crashed three times, at three different fault offsets — `0xdfdd45`, `0x849dee`, and the earlier `0x18162a7` — always well into a long run. Twice it happened at the same probe, which looked like a reproducible sequence, so it was controlled: the same composition-then-save work, with the effect and without it, alternated, each trial in a fresh Illustrator. **No trial in either arm crashed** — which rules the sequence out as a reliable trigger, and nothing further. Six trials that produce no events at all cannot compare one arm against the other, and when the experiment was first run two of the six did not run to the end for reasons of their own (3 trials per arm, 2 of 3 finishing in each). It is repeated against each release's binary; for 0.1.2, for 0.1.3, and for each plugin of 0.1.4 all six ran to the end and none crashed. What they establish is the narrow thing: the failure that had just happened twice running did not happen when the same sequence was driven deliberately. The reading that it is cumulative session load instead comes from the paragraph below, not from these six trials. [evidence/sequence-crash.txt](evidence/sequence-crash.txt).

The practical consequence is in the test suite rather than the product: every probe that drives Illustrator now gets a fresh one, because a result that depends on how much work preceded it is not a measurement. A fourth run did not crash outright but began failing checks that pass cleanly in isolation — forty reorders came back with eighteen errors where a fresh host gives eighteen passes out of eighteen.

**This is a host defect under scripted automation, not something a person using Illustrator will meet:** nothing anyone does in the interface creates and destroys documents at that rate.

The versions 0.1.4 was tested in do it, too: 30.8.3 at `0x18f2c67`, and 31.0.1 at `0x15773c7`. In 31.0.1 it came at that address with every third-party plugin taken out ([evidence/history/churn-control-2026-12-25.txt](evidence/history/churn-control-2026-12-25.txt)).

**Another crash does need a plugin, and it takes the test bridge.** After a script had placed a picture and applied most of its effects through the bridge, Illustrator crashed or hung once the last document was closed, in 10 of 12 sessions with 0.1.4 and in 4 of 7 with 0.1.3, over both versions of Illustrator; the six runs with 0.1.4 before those, with all plugins loaded, all ended that way, too. These are too few to say whether 0.1.4 does it more often. It did not without the picture (4 sessions), nor with Adobe's own effect and no plugin loaded (4 sessions), nor when Shear was applied from its menu item and dialog (11 sessions). So 0.1.4 did not bring it, and the way a person applies the effect, played by a script, did not cause it here. A twelfth session from the menu item crashed partway, in 30.8.3 at `0x17e51ca`; that did not come back, and its cause is not known. The same file has the table. The export probe's first attempt in 30.8.3 ended at `0xdbc8f5`, near some of the addresses in that table, though it places no picture; that is not explained either.

## R. Artwork Illustrator generates from a path

A brush is not artwork, it is a rule for making artwork out of a path, and that leaves two defensible answers. Transforming the path destructively lays the brush along it again; a live effect is handed the art the brush already produced and can only transform that, because the brush definition is not what arrives and there is no way back to it.

So the question is not whether this effect matches the destructive command — it cannot — but whether it behaves the way a live effect is supposed to. **Adobe's own *Transform* effect settles that.** Put through the same vertical scale, Adobe's effect differs from Adobe's own command by 1.276% of sampled pixels on a pattern brush, 0.167% on an art brush, and 0.220% on a calligraphic brush, while a plain rectangle, a stroked rectangle, and stroked text — the controls — differ in **not one pixel**. [evidence/generated-art.txt](evidence/generated-art.txt).

Those three brushes are therefore recorded as EXPECTED rather than FAIL in the matrix, and the solver's own self-test guards the excuse: the same difference on a fixture that is not regenerated still fails, and a brush that moved its own source geometry still fails.

**Stroked text belongs with them**, and one measurement settles it without needing any oracle at all.

A shear along the horizontal axis maps (x, y) to (x + (y − c)·tan θ, y). The y is untouched, so the vertical extent of the artwork cannot change. Anything that does change it did not come from the shear.

Sheared 30° horizontally, the effect moves the top and bottom of stroked text by **exactly zero**, and the destructive command moves them by **0.40 pt**. The same holds for all three brushes — 2.20 pt, 1.05 pt, and 0.02 pt for the destructive command, zero for the effect — while a plain rectangle and a stroked rectangle, the controls, move zero either way.

So on this artwork the two routes do not merely differ: the effect is the one that keeps the shear exact, and the destructive command is the one that changes something the shear did not do, because it regenerates the stroke around the sheared outline. The 0.40 pt difference in visible bounds is that regeneration, and rendered it comes to 0.099% of sampled pixels — edge antialiasing on a 6 pt stroke around 96 pt glyphs.

## S. Without the plugin

Illustrator shows its standard missing-plugin warning naming *Shear (LiveShear.aip)*, opens the document, and draws the artwork sheared from the cached result. The source geometry is neither expanded nor flattened, text stays live, and a file re-saved from that state loses nothing. What stops is the effect itself, so an edit made without the plugin renders against the old shape — Illustrator's standard behavior for any missing effect.

## T. What would have to change

Nothing here is a correctness, persistence, serialization, or documentation blocker. To take the qualifications off the verdict:

1. **Run the dialog in Illustrator on a display above 100%.** Needs a scaled monitor, or a second display this machine can be told to scale without disturbing the one in use.
2. **Compare GPU and CPU preview.** Needs a run that may press *Ctrl+E*, or a menu command that switches the mode.
3. **Find the cause of the crashes at `0x17e51ca` and `0xdbc8f5` in Illustrator 30.8.3**, one of each, or show with many more sessions that they come without the plugin, too.
4. **Run it on Windows 10.** A neighboring Illustrator version has since been tried and is settled rather than outstanding: Illustrator 2025, given its own folder and its own preference, did not load this build at all, and neither did *Subgroup*'s. An older Illustrator needs a build made against its own SDK. The forward direction worked for 0.1.3, whose one build, made for 2026, loaded in Illustrator 2027 (31.0.1) on 2026-12-12. Since 0.1.4, each has its own.
5. **Run the crash comparison at a size that could find a small difference.** The question as it stood — whether three runs per arm was the honest end of it — is answered: it was not, and 0.1.1 replaced it with three arms of six trials of sixty cycles, which found no difference between the plugin absent and the plugin loaded. Six per arm still only excludes a large effect. Separating a modest one needs tens of trials per arm and days of machine time, and nothing in the product depends on the answer.

## U. Evidence

Raw output from every probe is in [evidence/](evidence/). [RELEASE_TEST_MATRIX.md](RELEASE_TEST_MATRIX.md) is generated from it by *tools/make-test-matrix.py*, and [SUPPORT_MATRIX.md](SUPPORT_MATRIX.md) by *tools/make-support-matrix.py*. Nothing in either is transcribed by hand.

### Which evidence describes the binary being shipped

The files directly under *evidence/* describe the 2026 edition, and those under *evidence/2027/* describe the 2027 edition, each measured against its own year's build record. Every file under *evidence/* except two was written after the build recorded in [evidence/build.txt](evidence/build.txt), against the binary that hash names. The two exceptions are **native-shear.tsv** and **build.tsv**, and each earns it by not describing this binary at all. *native-shear.tsv* records what Illustrator's own *Shear* command does — it is the oracle this plugin is measured against, not a measurement of it, so a rebuild cannot invalidate it and only a new Illustrator could. *build.tsv* is the build probe's own result, written in the same instant as the record it would otherwise be compared against: seven milliseconds earlier, in this release, which a strict comparison reads as older than itself.

Nothing else is exempt, and **sequence-crash.tsv** used to be. It was on the list because that probe is slow and runs outside the suite — a reason to remember to run it, not a reason for the gate to stop asking — and the cost was what such a list always costs: a crash comparison measured against an older build rode through 0.1.0 as though it described the binary being shipped, and beside it sat an entry for **crash-ab.tsv**, a probe that had never been run at all. *sequence-crash.tsv* is measured against this build. The crash comparison is not, and it is not exempt either: for 0.1.2 its three files moved to *evidence/history/* with their date in the name, which is where a run kept for the record belongs, and every citation of them says they describe 0.1.1. A file earns an exemption by not describing the plugin binary, and by nothing else.

For 0.1.4 the whole suite ran once against each installed binary, in Illustrator 30.8.3 and in 31.0.1, on 2026-12-25, and some probes were run again. It ran with `LIVESHEAR_QUIET` set, so the tools pressed no key and brought no window to the front. For the geometry, the export, the fills, the menu item, and undo, the results in the two versions are the same row for row.

Illustrator 30.8.3 died in three probes: in persistence and in export on both attempts, and in the parameter limits once, which then passed. Persistence passed when it ran again by itself, 5 of 5, and so did export, 12 of 12, each on its second attempt. 31.0.1 died in one, persistence, on both attempts, and it passed when it ran again, 5 of 5. All but one of these are the first crash of section Q, at the same address each time; the first attempt at export in the suite was the one at `0xdbc8f5`. The effect matrix ran in four groups, each in a fresh Illustrator; in 30.8.3, two of the four needed a second attempt.

Four more probes were run again. *Everyday use* was first run without copying and pasting, because the clipboard belongs to whoever works at the machine, and again once it could be used: it is the run in the evidence, 7 of 7, and what was on the clipboard was put back. The preview mode probe failed its check of the picture in both versions, and the dialog probe two checks of where the dialog opens in 31.0.1, because Illustrator's window was not there yet when the probe looked for it. The tools now wait for the window, and both probes passed in both versions. The missing-plugin probe was run again in 30.8.3, because the detail beside one of its checks said the opposite of what it had found; the check had passed and passed again, 8 of 8. The pattern fixture had to be repaired first: Illustrator has moved the library it comes from, and the fixture then fell back to the last gradient used without saying so. It now stops with an error instead.

For 0.1.3 the whole suite ran once against the installed binary, and one probe had to be run again on its own. Illustrator died three times during the suite, each at `0x18162a7`: once in the persistence probe, which passed its second attempt, 5 of 5, and on both attempts of the export probe. The suite now starts Illustrator without activating it, so its restarts do not take the focus from a person at the machine; at first it started it minimized, and the export probe then died three more times on its own, five of five in all, each at a different step. Started shown, as in every earlier run, it passed the first time, 12 of 12. The effect matrix, which runs outside the suite, died at the same offset on the whole list both times it ran, with Illustrator shown, so the window state is not shown to matter. Its 23 cases were run through the probe's own *-Case* parameter, six to a fresh Illustrator, one of the four groups needing a second attempt, and the rows joined under one header in the probe's order; they are the rows 0.1.2 recorded from the whole list in one session, unchanged. The missing-plugin probe needs *tools/dismiss-warnings.ps1* running, because opening a document without the plugin raises a modal warning that blocks the script that opened it; started late, it answered that warning and the probe passed, 8 of 8. The sequence trials all ran to the end, and the About placement passed 15 of 15. Both matrices were regenerated afterward.

For 0.1.2 the whole suite ran once against the installed binary, and one probe had to be run again on its own. Illustrator died three times during that run, each time with an access violation at `0x18162a7`, the same host crash section Q describes: twice in the persistence probe, which saves, closes, and reopens documents, and once in the export probe, which opens exported files back in. The suite gives a probe a second attempt in a fresh Illustrator when the host stops answering. Export passed on its second attempt, 12 of 12. Persistence crashed on both, left its 0.1.1 files in place, and printed only an RPC failure, which is the stale-evidence case the paragraphs below describe. It was run again by itself afterward, in a fresh Illustrator, against the same installed binary: 5 passed, 0 failed. Both matrices were then regenerated, so they read the new persistence rows rather than the old ones.

For 0.1.1 that evidence again came from more than one pass of the suite, and the timestamp rule above is what makes that safe to say. Nothing failed in that run: fourteen probes ran, and then Illustrator was handed to another session working on a different plugin, because one machine has one copy of it. The rest ran afterward with *tools/run-release-suite.ps1* `-From schema`, which was new in 0.1.1 and starts at a named probe instead of the beginning. A skipped probe keeps the evidence it already had — those rows were measured against this same binary — and a `-From` that matches no probe stops the run rather than skipping everything and finishing with an empty summary that reads like success. Two probes were then run a third time, *blend* and *dialog*, because their evidence carried the workspace folder's name and the redaction that should have removed it had to be fixed first; both came back with the counts they had before, 12 and 17.

0.1.0's run was messier, and the same rule covered it. The machine was short of memory and the suite was killed partway through twice; the probes it had not reached were then run one at a time, which is what `-From` now exists to avoid. Three had to be re-measured for reasons that were not the plugin: the release matrix's `patternFill` case, the fills probe, and the everyday-use probe all died on the same `app.paste()` failure, a clipboard race on a machine several applications were sharing, and all three came back clean afterward — `patternFill` at a difference of 0.00e+00 from the native result. The blend probe and two dialog checks were re-run because the first pass was started without `LIVESHEAR_LOG` set, and without the trace there is no way to see whether Illustrator called the interpolation handler at all. Every one of these ran against the same installed binary, whose hash is compared with the build record before anything is packed.

That distinction is worth making because it has already caught something. In the run for 0.1.0 the persistence probe printed its heading, died on an RPC failure when Illustrator dropped the connection, and left its previous results in place; the suite's summary showed nothing wrong, and the matrix would have quoted rows measured against a different binary as though they described this one. Comparing each evidence file's timestamp against the build record is what found it. That check belongs in the release sequence, not in a person's memory.

The two solvers that turn measurements into verdicts, and the statuses the support matrix gives them, are themselves tested against rows whose right answer is known by construction — **18 checks**, recorded in [evidence/solvers.tsv](evidence/solvers.tsv) — because a bug in one of them would turn a real failure into a green matrix, which is the one kind of bug that running more tests cannot catch. That test earned its place this sprint: the release probe was skipping the oracle entirely for any angle below a hundredth of a degree, on a premise that turned out to be false, and comparing a sheared result against artwork nothing had been done to.

Every path in the evidence is written through a redaction step, so nothing in it names the machine it was measured on. That was not true until this release, and the way it failed is worth keeping. The redaction replaces the paths this machine knows the spelling of, and ends with a net that redacts anything still shaped like an absolute path — which needs a drive letter to recognize one. A session working directory is encoded as a single folder name, every character that is not a letter or a digit becoming a dash, and in that spelling the workspace folder matched no rule; by the time the net could have caught it, the rule for the temporary directory had already replaced the drive letter with a placeholder. Sanitizing the front of a string had disarmed the check on the rest of it. Two files, *blend.txt* and *dialog.txt*, carried the name of the folder this repository sits in through the whole of 0.1.0. Both the redaction and the workspace privacy gate now know that spelling, and both probes were re-run rather than edited, because evidence that has been corrected by hand is no longer evidence.
