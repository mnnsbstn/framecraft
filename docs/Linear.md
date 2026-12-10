# FrameCraft in Linear

Project: [FrameCraft](https://linear.app/mnnsbstn/project/framecraft-00c6db8009c8)

English translation of the October 23, 2026 snapshot: 25 issues, 12 Done and 13 Backlog; five milestones. Read Linear for the current state before starting further work. The subsequent documentation-language task is tracked in [SBSTN-96](https://linear.app/mnnsbstn/issue/SBSTN-96).

All GitHub documentation is maintained in English. The live Linear project and its issues/journal, the app, local German documentation, and user communication remain German. IDs, URLs, and artifact filenames are preserved. The JSON snapshots include translation metadata and retain original source timestamps.

# FrameCraft – Development journal and next steps

English translation of the German Linear journal snapshot from October 23, 2026. Linear remains German. Source timestamps describe the original snapshot, not the translation.

## Goal and current status

Independent macOS app for screen recording, automatic click zooms, smooth cursor movement, and video export. User priorities: recording, zoom, and export. Screen Studio is a functional reference; no third-party assets or program components were copied.

As of October 23, 2026: version 0.3.0 built and launched locally; 17 automated tests passed. The app remains usable on this Mac independently of the chat. Minimum macOS 15; SwiftPM/SwiftUI with Apple frameworks and no third-party package dependencies.

## Development and evidence

### Foundation and version 0.1

REA 6.4.0 configured persistently: provenance and relevant installation paths reviewed; npm SHA-512 and 1,161 files compared. CLI/MCP, 170 tools and 6 prompts, archive analysis, and static JavaScript analysis verified. Official sources: [repository](https://github.com/morluto/rea), [website](https://rea.tools), [npm](https://www.npmjs.com/package/rea-agents). A missing native decompilation provider and failed plist/file test remain documented limitations.

Screen Studio package 4.1.0-5005 inspected read-only: 4,260 nodes, nine ASAR contradictions, and an invalid strict app signature. The reference app was neither run nor installed. Xcode setup and licensing were completed by the user.

Independent native app: ScreenCaptureKit recording, window/display selection, start/stop, menu bar, and error handling; system audio/microphone implemented. Editor with MP4/MOV import, demo, playback, scrubbing, trimming, manual zooms, focus/strength, three formats, four gradients, padding/corners/shadow. Shared preview/export pipeline, 30 fps MP4, progress/cancellation, and overwrite protection. Project folders contain originals and JSON; reopening verified. Silent real window test of 11.885 seconds and portrait demo exported.

### Version 0.2 – Clicks and cursor

Mouse movement and clicks captured only during recording and relative to the selected source; no keyboard input. Cursor rendered separately from the original video, smoothing 0–250 ms, adjustable size/visibility and click indicators. Exact click points despite smoothing; gaps and hidden regions respected. Nearby clicks group zoom intervals; manual changes survive recalculation.

After a rebuild, only the FrameCraft entry had to be renewed in macOS; authorized by the user, with Touch ID/password entered by the user. Remote UI clicks produced no global mouse movement. A real user mouse test therefore followed: 10.925 seconds, 10 clicks, 590 cursor positions (373 visible), six automatic 1.8× zooms. Export: 1920×1080, 30 fps, no audio; frames checked, click positions exact, saved project reopened. 13 tests passed.

### Version 0.3 – Smooth camera motion

A new ordered target sequence prevents returns to older overlapping zooms. Crop width and center are smoothed over 600 ms; new targets preserve continuous movement. Gaps of up to 300 ms connect camera moves; manual zooms have priority. Stateless evaluation gives reproducible preview, timeline jumps, and export.

Four new camera tests, 17 passed in total. Release build, launch, and strict local ad hoc signature verification succeeded. The same live project was loaded through the UI and exported with the new camera motion: 10.925 seconds, Full HD, 30 fps, no audio. Multiple frames decoded and visually inspected. Very short zoom intervals may ease out beyond their nominal end.

## Limitations and next steps

- Recording permission has not been retested after rebuilding 0.3; strengthen the update/signing workflow.
- System audio, microphone input, and full-display recording are implemented but not yet practically validated.
- Check multi-monitor/Retina coordinates, longer recordings, resource use, and failure cases.
- Currently a fixed arrow cursor; burned-in cursors in imported videos cannot be smoothed retroactively.
- No region recording, webcam, multi-clip editing, subtitles, GIF, cloud sharing, or configurable export quality; zoom edges are not draggable yet.
- Additional features are backlog proposals. Dates and implementation are not automatically committed.

## Issue index

- [SBSTN-71: Set up REA persistently and verify provenance](https://linear.app/mnnsbstn/issue/SBSTN-71/rea-dauerhaft-einrichten-und-herkunft-prufen) — Done
- [SBSTN-72: Inspect the Screen Studio reference read-only with REA](https://linear.app/mnnsbstn/issue/SBSTN-72/screen-studio-referenz-mit-rea-lesend-untersuchen) — Done
- [SBSTN-73: Set up the native app, local build environment, and reuse](https://linear.app/mnnsbstn/issue/SBSTN-73/native-app-lokale-build-umgebung-und-wiederverwendung-aufsetzen) — Done
- [SBSTN-74: Implement display and window recording](https://linear.app/mnnsbstn/issue/SBSTN-74/bildschirm-und-fensteraufnahme-implementieren) — Done
- [SBSTN-75: Build the editor with import, preview, trimming, and appearance controls](https://linear.app/mnnsbstn/issue/SBSTN-75/editor-mit-import-vorschau-schnitt-und-gestaltung-bauen) — Done
- [SBSTN-76: Validate the shared preview/export pipeline and MP4 export](https://linear.app/mnnsbstn/issue/SBSTN-76/gemeinsame-vorschau-exportpipeline-und-mp4-export-absichern) — Done
- [SBSTN-77: Save and reopen editable projects](https://linear.app/mnnsbstn/issue/SBSTN-77/editierbare-projekte-speichern-und-wieder-offnen) — Done
- [SBSTN-78: Generate automatic zooms from recorded mouse clicks](https://linear.app/mnnsbstn/issue/SBSTN-78/automatische-zooms-aus-aufgezeichneten-mausklicks-erzeugen) — Done
- [SBSTN-79: Add a separate cursor track, smoothing, and click indicators](https://linear.app/mnnsbstn/issue/SBSTN-79/separate-mausspur-glattung-und-klickmarkierungen-erganzen) — Done
- [SBSTN-80: Renew screen recording permission and validate a real click test](https://linear.app/mnnsbstn/issue/SBSTN-80/bildschirmfreigabe-erneuern-und-echten-klicktest-abnehmen) — Done
- [SBSTN-81: Implement smooth camera motion for rapid click sequences](https://linear.app/mnnsbstn/issue/SBSTN-81/sanfte-kamerafahrten-bei-schnellen-klickfolgen-implementieren) — Done
- [SBSTN-82: Keep screen recording permission reliable across app updates](https://linear.app/mnnsbstn/issue/SBSTN-82/bildschirmfreigabe-bei-app-updates-zuverlassig-erhalten) — Backlog
- [SBSTN-83: Test system audio and microphone input in practice](https://linear.app/mnnsbstn/issue/SBSTN-83/systemton-und-mikrofon-praktisch-testen) — Backlog
- [SBSTN-84: Validate display and multi-monitor recording with cursor coordinates](https://linear.app/mnnsbstn/issue/SBSTN-84/display-und-mehrmonitoraufnahme-samt-mauskoordinaten-abnehmen) — Backlog
- [SBSTN-85: Test stability with long recordings and failure cases](https://linear.app/mnnsbstn/issue/SBSTN-85/lange-aufnahmen-und-fehlerfalle-auf-stabilitat-prufen) — Backlog
- [SBSTN-86: Edit zoom intervals directly in the timeline](https://linear.app/mnnsbstn/issue/SBSTN-86/zoomintervalle-direkt-in-der-zeitleiste-bearbeiten) — Backlog
- [SBSTN-87: Add export options for quality, resolution, and GIF](https://linear.app/mnnsbstn/issue/SBSTN-87/exportoptionen-fur-qualitat-auflosung-und-gif-erganzen) — Backlog
- [SBSTN-88: Add region recording](https://linear.app/mnnsbstn/issue/SBSTN-88/bereichsaufnahme-erganzen) — Backlog
- [SBSTN-89: Support changing cursor shapes](https://linear.app/mnnsbstn/issue/SBSTN-89/wechselnde-cursorformen-unterstutzen) — Backlog
- [SBSTN-90: Add webcam composition](https://linear.app/mnnsbstn/issue/SBSTN-90/webcam-komposition-erganzen) — Backlog
- [SBSTN-91: Add multi-clip editing and internal cuts](https://linear.app/mnnsbstn/issue/SBSTN-91/mehrclip-schnitt-und-innere-schnitte-erganzen) — Backlog
- [SBSTN-92: Add subtitles](https://linear.app/mnnsbstn/issue/SBSTN-92/untertitel-erganzen) — Backlog
- [SBSTN-93: Evaluate cloud sharing as an optional extension](https://linear.app/mnnsbstn/issue/SBSTN-93/cloud-sharing-als-optionale-erweiterung-bewerten) — Backlog
- [SBSTN-94: Complete optional REA analysis capabilities](https://linear.app/mnnsbstn/issue/SBSTN-94/optionale-rea-analysearten-vervollstandigen) — Backlog
- [SBSTN-95: Publish source, documentation, and verification data to GitHub](https://linear.app/mnnsbstn/issue/SBSTN-95/quellcode-dokumentation-und-prufdaten-in-github-veroffentlichen) — Done

## Reuse and local evidence

The local project is under `outputs/FrameCraft` in the Codex workspace. Start `dist/FrameCraft.app`; build/test through `script/build_and_run.sh`. Local ad hoc signing, no public notarization.

Important files in the original output folder:

- `FrameCraft-App.zip`, `FrameCraft-Quellprojekt.zip`
- `FrameCraft-Klicktest.framecraft` (original, clicks, cursor, six zooms)
- `FrameCraft-Klicktest.mp4` (version 0.2) and `FrameCraft-Sanfte-Zooms.mp4` (version 0.3)
- `FrameCraft-Cursor-Demo.mp4/.framecraft` and earlier demo/recording test files
- `FrameCraft/README.md`, `FrameCraft/docs/Build-Status.txt`, `FrameCraft/docs/Analyse.md`
- `REA-Nutzung.md` and REA verification evidence

These references identify local files, not attachments uploaded to Linear.

## Required ongoing documentation

The user explicitly requested that previously unplanned features and all other new steps be documented carefully here too.

1. Before each new FrameCraft task, search the project for a matching issue; update it or create a new one. Include fixes, technical changes, research, and tests.
2. Record the goal, reason, scope, and verifiable acceptance criteria. Distinguish ideas from authorized implementation.
3. Set work to In Progress when starting; record decisions and material limitations as things change.
4. After implementation, document actual results, version, relevant tests, artifacts, and remaining risks. Mark Done only when acceptance criteria are met; otherwise record open work explicitly.
5. Update the journal and project summary for relevant releases or scope changes. Add unknown future work when it arises; do not claim completeness for requirements not yet known.
6. If Linear access is temporarily unavailable, record progress locally and submit pending updates once access returns. Do not claim synchronization before verifying it.

The rule is also recorded in the local project. No automatic background monitoring is configured; maintenance happens during subsequent work.

## GitHub publication — October 23, 2026

[FrameCraft repository](https://github.com/mnnsbstn/framecraft), branch main. [SBSTN-95](https://linear.app/mnnsbstn/issue/SBSTN-95) completed. At this snapshot: 25 documented issues, 12 Done and 13 Backlog.

[First complete project revision](https://github.com/mnnsbstn/framecraft/commit/19297da23cfb5075f2297ef1694ce30c2a99770f): source, tests, build instructions, development documentation, REA evidence, original example projects/videos, and the 0.3.0 app archive. The remote tree of 55 files was checked after pushing. Sources and tests match the tested local state; app archive integrity checked, SHA-256 manifest included. No build caches, credentials, or third-party reference binaries; personal machine paths in text evidence were neutralized.

GitHub contains a snapshot of the project, issues, and journal under docs/linear. Linear remains the current planning source. Further features, fixes, tests, and decisions are documented during the relevant work; no automatic background synchronization. The original example media referred to above as local files are also in GitHub under examples, and the app under artifacts. They were not uploaded as Linear attachments.

## Current development follow-up — October 24, 2026

[SBSTN-82](https://linear.app/mnnsbstn/issue/SBSTN-82) is now In Progress. Version 0.3.1 source adds permission recovery and safer local updates; 20 tests and release compilation pass. The new bundle is installed and live permission-denial UI checks passed. Access remains denied after a launch-only restart; user permission renewal is pending. Stable signing remains unavailable. See [implementation and verification](Recording-Permissions.md). The older translated snapshot above is retained as historical context.

## Follow-up diagnosis after user renewal — October 24, 2026

Source enumeration remained denied after normal launch-only restarts. The macOS privacy log explicitly reported a screen-capture code requirement mismatch: stored hash `641a69363d57c5da509cd6d6f6b68b8ccacf6c60`, installed hash `8f556a977cb9bc1f21f737963e0f756f9d368357`. The running process uses the expected app path.

The previously authorized renewal was limited to `tccutil reset ScreenCapture local.sebastian.FrameCraft`; it reported success. No other privacy service or app was reset. The unchanged app was reopened; working access has not yet been confirmed. Further UI work stopped because the Mac became locked. After manual unlock, renew only the FrameCraft registration with the user's authentication if required, then verify source loading and an original silent test window. No new recording/export is claimed.

## Recovery verified — October 24, 2026

After the user unlocked the Mac, FrameCraft 0.3.1 successfully enumerated recording sources. No further permission reset or app rebuild was needed. A new 9.19-second recording captured only the original TextEdit test window, with system audio and microphone disabled. The project was saved and reopened after a normal launch-only restart. Source enumeration still worked after that restart.

AVFoundation read both media files and decoded a frame from each: source 1172 × 976, export 1920 × 1080, duration 9.19 seconds each, zero audio tracks. The exported frame was visually checked for the expected test window, gradient, rounded corners, and framing. The first decoding attempt was blocked in the restricted execution environment; the same reviewed local verifier succeeded outside it. This is a metadata and sampled-frame check, not a complete frame-by-frame quality audit.

This recording contains zero captured clicks and no zoom segments; it verifies permission recovery, recording, persistence, and export, not a new mouse/click/zoom acceptance test. Earlier real-click evidence remains the reference for those features. The app binary and existing 20-test source state were unchanged. Stable signing and permission retention across future changed builds remain open under SBSTN-82; ordinary restart success does not establish update retention.

Evidence: [MP4 export](../examples/FrameCraft-Freigabetest-0.3.1.mp4), [editable project](../examples/FrameCraft-Freigabetest-0.3.1.framecraft), and [installation record](verification/install-0.3.1.json).

## Stable signing accepted — October 24, 2026

Version 0.3.2 build 6 is installed with a persistent local code-signing identity. The private key stays in the user keychain; the build script automatically reuses a saved public certificate selector. No certificate trust overrides, Gatekeeper changes, or direct TCC database edits were made. The setup was rerun successfully using the same identity.

The initial migration from ad hoc signing required one scoped FrameCraft ScreenCapture reset and registration of the current app. The first signed build (5) recorded an original silent TextEdit test window for 11.0 seconds. The next build (6) changed Swift code by adding a version/build tooltip to the footer, and was rebuilt, signed and installed at the same path. Both executable hash and CDHash changed, while the certificate-and-identifier requirement stayed identical. The second build immediately loaded sources and recorded 17.271667 seconds without another permission prompt, reset, toggle or registration. This verifies permission retention across an actual changed-code update on this Mac.

Both original clips are 1312 × 844 with no audio. The second clip exported at 1920 × 1080 with no audio. Metadata and one decoded frame per file were checked; the export frame was visually inspected. These are permission/update checks with zero captured clicks, not a new cursor/zoom acceptance test or full frame-by-frame video audit.

All 20 app tests passed. Native signing checks passed for different executables, mutually compatible requirements, rejection of an ad hoc impostor with the same identifier, and tamper detection. The running-app guard and explicit ad hoc downgrade rejection were also checked. Subsequent updates compare both old/new requirements before replacing the app. A missing key or incompatible identity must fail rather than silently changing identity.

This resolves the local update-related permission loss tracked by SBSTN-82. It does not guarantee that macOS will never request consent after revocation, policy changes, migration to another Mac, or certificate replacement/expiry. Developer ID distribution/notarization remains a separate, unimplemented workflow. Keep the local signing key; see [stable identity guidance](Signing-Identity.md).

Evidence: [machine-readable update test](verification/stable-signing-0.3.2.json), [20-test log](verification/tests-0.3.2.txt), [post-update export](../examples/FrameCraft-Signaturtest-B.mp4), and editable [before](../examples/FrameCraft-Signaturtest-A.framecraft)/[after](../examples/FrameCraft-Signaturtest-B.framecraft) projects.

## Reliability implementation and partial live acceptance — October 24, 2026

Version 0.3.3 build 7 adds background project persistence with staged creation and atomic metadata updates, modern async export progress/completion, propagated cancellation, and a specific full-disk error. All 29 tests pass, including 216,001 cursor samples and failure/retry cases. A 179.642-second original silent window recording was saved, reopened and exported in Full HD. Permission survived the update. See [reliability report](Reliability.md) for measured resources, timing, evidence and the bounded scope of this trial. The planned five-minute capture ended early without an observed agent stop action; its cause remains open in SBSTN-85. Audio/display tests and multi-hour high-motion endurance testing are not claimed.

## Recording-stop clarification — October 26, 2026

The user confirmed that they manually stopped the 179.642-second test recording. The unexplained-stop concern is resolved; this trial does not show an automatic recording failure. Existing save/reopen/export results and 29 passing tests remain valid. SBSTN-85 remains In Progress because the planned five-minute endurance trial has not yet been completed. Documentation-only clarification: no app rebuild, new recording, or new test run.

## Five-minute acceptance completed — October 26, 2026

The same FrameCraft 0.3.3 build 7 completed a 347.910-second silent test-window recording, project save/reopen and full Full-HD export. SBSTN-85 is complete for this scope. See [measured acceptance and limitations](Five-Minute-Test.md). No code change, app rebuild or automated test rerun.


## App icon — November 6, 2026

FrameCraft 0.3.4 (build 8), SBSTN-105: black tile with #e5ff42 screen frame and recording dot. PNG master, ten macOS icon representations, repeatable build integration and updated app archive are included. Native About-panel display, build, strict signing, previous/current identity compatibility and extracted archive passed verification. Runtime sources are unchanged; no new recording/export or automated-test run. The prior 29-test and five-minute functional acceptance remains the baseline. Details: [App icon](App-Icon.md).


## Black and lime interface — November 6, 2026

Version 0.3.5 (build 9), SBSTN-106: shared black/#e5ff42 theme for the welcome screen, editor, primary actions, timeline, inspector and recording sheet. All 29 existing tests pass again. UI states, recording source availability, signature continuity and extracted app archive verified. No new live recording; media palettes and processing behavior remain unchanged. [Design, screenshots and evidence](Interface-Theme.md).


## Timeline editing and white icon — November 6, 2026

0.4.0 (build 10): SBSTN-86 adds draggable zoom edges/intervals, keyboard steps and separate overlap rows. SBSTN-107 changes the app icon to white on black; the interface stays black/lime. 35 tests pass. UI drag/key checks, preservation after regeneration, save/reopen and a six-second Full HD export passed; 180 frames fully decoded. Stable signing and the extracted archive checked. See [timeline documentation](Timeline-Editing.md) and [icon provenance](App-Icon.md). No new live recording.


## November 6, 2026 — 0.5.0 export options (SBSTN-87)

Installed build 11 with configurable MP4 resolution/frame rate/quality and silent looping GIF output for short clips. All 40 tests pass; native MP4 and GIF save flows completed, with every output frame decoded. Signing identity and source parity verified; app archive extracted and strictly verified. See [export options](Export-Options.md). Real audio and multi-display acceptance remain separate open tasks.

Publication confirmed: implementation commit `c024dc4233d96b75a1084d0c3d031192d6aaf649`; SBSTN-87 is Done. The Linear project summary and development journal now identify version 0.5.0 as current.


## November 8, 2026 — SBSTN-83

System audio and microphone acceptance passed for window recording on this Mac. See [measurements and listening results](Audio-Acceptance.md). Full-display and multi-monitor acceptance remains tracked by SBSTN-84.

### November 8, 2026 · SBSTN-84 · FrameCraft 0.5.1

Whole-display capture passed on the internal and external LG monitors in extended mode. Six click targets matched the saved zoom coordinates. Seven off-display clicks produced no corresponding click or visible cursor in the checked frames. Fixed duplicate click zooms and a stale zoom-inspector binding. All 44 automated tests passed. The wider issue stays in progress for moving or covered single-window capture and a conclusive visual check of studio exclusion. [Test report](Display-Acceptance.md)

November 12, 2026. SBSTN-84 returned to Todo while the current application was packaged. The November 8 measurements remain the most recent functional results.

November 12, 2026 · SBSTN-90. The requested webcam overlay is implemented in 0.6.0, build 14. Hardware and functional acceptance are deferred by request.

November 12, 2026 · SBSTN-88. Implemented region selection, capture sizing and region-relative input for 0.7.0. Functional acceptance is pending. [Instructions](../README.md#region-recording)

November 12, 2026 · SBSTN-89. Implemented changing cursor shapes for the 0.8.0 build. Practical acceptance remains open. [Cursor settings and compatibility](../README.md#cursor-shapes)

## Remote editor work — November 12, 2026

- SBSTN-91 and SBSTN-92 implement source-time editing and manual captions. The editor supports raw videos and saved single-source projects. Software changes and hosted build information are in [PR #1](https://github.com/mnnsbstn/framecraft/pull/1). Functional acceptance remains open.
- SBSTN-93 evaluated private tutorial review and selected explicit sharing of the finished export through the owner's iCloud Drive. The owner chooses recipients, read-only access and revocation. There is no FrameCraft account, link database or automatic upload.
- SBSTN-84, SBSTN-88, SBSTN-89 and SBSTN-90 retain their outstanding practical checks. No new capture or functional tests were run.
- SBSTN-94 concerns the optional analysis provider on the user's Mac. The archived environment report identifies an unconfigured Ghidra provider and a separate plist probe I/O error. Installation and diagnostics on that device are deferred. See [the setup record](rea/REA-Nutzung.md).


## December 10, 2026 — remote 1.0 acceptance (SBSTN-166)

English translation of the current German Linear update. Version 0.9.1 (build 18) fixes the multi-clip AVFoundation failure found during acceptance by retaining each source asset. The ineffective single-source zoom command is disabled for sequences. PR #2 contains the fix and the verification work.

Both macOS 15 and macOS 26 passed 66 release-configuration tests with no failures or skips, including four actual ScreenCaptureKit recordings. Moving and covering a window preserves captured content; mouse/click targets remain aligned, the covered click is ignored, the recording process's window is excluded, and the selected region is captured at the expected size and color. The captured recording was saved, reopened and exported. Both app packages were extracted, strictly signature-checked and launched.

Multi-clip and caption pipeline acceptance is documented under SBSTN-91/SBSTN-92. SBSTN-84, SBSTN-88, SBSTN-89 and SBSTN-90 retain their explicit physical-display, actual-UI and camera checks. Hosted machines have one scale-1 display and no camera. SBSTN-166 remains open for those results; no 1.0 release was published. Optional REA setup SBSTN-94 remains deferred.

[Evidence, current preview and remaining acceptance](Release-1.0-Acceptance.md) · [CI run](https://github.com/mnnsbstn/framecraft/actions/runs/48577389663). Work remained exclusively on GitHub; no operations on the owner's Mac.
