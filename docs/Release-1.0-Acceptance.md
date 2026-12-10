# Version 1.0 acceptance

## Status — December 10, 2026

FrameCraft 0.9.1 (build 18) fixes an export defect found during acceptance. The 1.0 release remains pending the hardware checks below. Work was performed exclusively through GitHub-hosted macOS jobs and the connected issue tracker. No commands, recordings, installations, permission changes or file operations were performed on the owner's Mac.

Tracking: [SBSTN-166](https://linear.app/mnnsbstn/issue/SBSTN-166) · [PR #2](https://github.com/mnnsbstn/framecraft/pull/2).

## Confirmed automated results

The original 44 tests passed before extending coverage. The expanded release-configuration suite passed **62 tests with zero failures on both macOS 15 and macOS 26** at source commit c444bdd8bbf2a2f1175a6d28b9a1725d24f6263a.

[Full run and logs](https://github.com/mnnsbstn/framecraft/actions/runs/48554518189). The macOS 15 test phase took 35.081 seconds; macOS 26 took 56.871 seconds. Both jobs also built the app, extracted its download archive, verified the extracted bundle's strict signature, compared the executable to the packaged original and launched the app successfully.

All new media fixtures are generated test content, without personal screen, microphone or camera recordings.

| Area | Evidence |
| --- | --- |
| Multi-clip editing | Split, remove an interior segment, reorder, undo, preserve original media time and metadata |
| Project storage | Save and reopen a relocated package containing source media, webcam, cursors and captions; no absolute source URLs in portable metadata |
| Storage failures | Roll back failed saves, retry successfully, reject missing media or unsupported versions while preserving the open project |
| MP4 and GIF | Verify picture order and fully decode the expected frames; check duration and monotonic MP4 frame timestamps |
| Audio | Measure generated tone frequencies after reordered cuts; per-source mute and master mute/mix |
| Composition | Compare preview/export pixels with webcam, cursor, zoom and captions enabled; camera early/late start, missing frames, visibility and rotation |
| Cursor artwork | Record AppKit text, hand and both resize cursors, deduplicate images, retain hotspots, switch at exact timestamps and check scaled rendering |
| Source geometry | Region/window bounds, negative desktop origins, covered/off-source samples and hidden clicks |
| Captions | Timing, validation, rendered pixels and original-source alignment after editing |

The fixture files and assertions are in Tests/FrameCraftTests/AcceptanceFixture.swift, TimelineAcceptanceTests.swift, RecordingMetadataTests.swift and CompositionAcceptanceTests.swift. This evidence does not imply a human has exercised every editor control.

## Defect found and corrected

Multi-clip preview and export failed while inserting source tracks, with AVFoundation error -11800 and underlying error -12780. The composition input retained tracks but released their owning assets. Apple's API declares the track-to-asset reference weak: [AVAssetTrack.asset](https://developer.apple.com/documentation/avfoundation/avassettrack/asset?language=objc).

EditedMovie.Input now retains the original video asset and optional camera asset throughout composition assembly, including optimized builds. The tests reproduce the failure on the old implementation and pass with the fix. [Initial failing run](https://github.com/mnnsbstn/framecraft/actions/runs/48551380996).

The single-source **Zoom hinzufügen** command is also disabled for multi-clip projects; previously its menu/keyboard path could create global zooms that the composed timeline did not use. Existing per-source zooms remain intact.

Small extractions let acceptance tests use the same validated project-opening, region-selection and cursor-recording paths as the app. No separate export or capture implementation is used by the tests.

## Hosted live capture

The final source commit **90eab08d914bcd808ae234b227b19cfeb7980945** passed **66 tests, zero failures and zero skips on each operating system**. [Run 48577389663](https://github.com/mnnsbstn/framecraft/actions/runs/48577389663): macOS 15 took 47.315 seconds for the test suite, macOS 26 took 58.242 seconds. Packaging, extracted-archive verification and app launch also passed in both jobs.

Four additional tests exercise the production CaptureService using actual ScreenCaptureKit recordings:

1. Record a 400 × 300 test window, move it within the virtual display, then cover it with a red window. Decoded frames retain the selected blue window content. Save the captured file, reopen the package and export an HD MP4; check its pixels.
2. Record the full display with a red window belonging to the recording process over an external blue window. The captured image contains the blue target underneath, confirming the application's exclusion filter. The red window is a test stand-in, not the actual Studio UI.
3. Record a selected 60 × 40 rectangle within a green marker. Decode the recording and verify its dimensions and color.
4. Send mouse events to the hosted test window before and after moving it. Both accepted clicks remain at normalized (0.75, 0.75), within 0.02; the covered-window click is ignored, the cursor becomes hidden and generated zooms retain the target.

The last test uses software-posted mouse events on the hosted runner, not physical mouse input. All four passed without skips on both systems. These single-screen tests do not establish physical cross-monitor behavior. [Machine-readable evidence](verification/release-1.0-acceptance.json).

## Remaining acceptance

| Issue | Confirmed scope | Still requires suitable hardware / interactive acceptance |
| --- | --- | --- |
| [SBSTN-84](https://linear.app/mnnsbstn/issue/SBSTN-84) | Historical two-display full-screen capture; current hosted moving/covered window, input and application-exclusion checks | Move a recorded window between physical monitors at different scales and inspect cursor/zoom alignment; inspect the actual Studio UI exclusion |
| [SBSTN-88](https://linear.app/mnnsbstn/issue/SBSTN-88) | Actual 60 × 40 hosted capture and region coordinate regression tests | Drag/cancel/confirm the selection UI on Retina and mixed-scale monitors; source changes/disconnection |
| [SBSTN-89](https://linear.app/mnnsbstn/issue/SBSTN-89) | AppKit artwork/hotspot storage and preview/export pixel tests | Live cursor changes from other apps, including Retina/multi-monitor transitions and absence of duplicate embedded cursors |
| [SBSTN-90](https://linear.app/mnnsbstn/issue/SBSTN-90) | Generated webcam media, offsets, composition, saving and export | Actual camera capture and synchronization, permission refusal/recovery, unplugging a camera during capture |

Both hosted runners expose one 1024 × 768 display at scale 1 and zero cameras. Their screen-capture preflight is allowed; microphone authorization reports authorized and camera authorization not determined. No permissions were requested or privacy settings changed. Hosted capability reports are preserved with the test logs.

The older [live audio acceptance](Audio-Acceptance.md), [five-minute recording](Five-Minute-Test.md) and [two-display measurements](Display-Acceptance.md) remain historical evidence for their stated versions and scope. They are not represented as fresh tests of 0.9.1. Optional REA provider setup (SBSTN-94) is unrelated to the application's 1.0 acceptance and remains deferred.

## Download and reproduction

[Download the macOS 15 Apple Silicon preview](https://github.com/mnnsbstn/framecraft/actions/runs/48577389663/artifacts/16418304790) (GitHub sign-in required). Extract the artifact and its enclosed FrameCraft-preview.zip, then open FrameCraft.app. [The same run](https://github.com/mnnsbstn/framecraft/actions/runs/48577389663) also contains a macOS 26 build and per-system test evidence. Artifacts expire on **March 10, 2027**; source and this report remain in Git.

The macOS 15 outer artifact ZIP has SHA-256 **8eaddd07b2b4330e2b0a6ffebfbe145dd2c53f9f33e93d2a2c6ed4a12f7cb572**. The remaining artifact digests and expiry timestamps are recorded in the machine-readable evidence above.

The preview is ad hoc signed, not Developer ID signed or notarized. Replacing a locally persistently signed build can require renewed macOS recording permissions. Preserve the existing signing identity when building locally if update continuity matters.

The ordinary automated suite can be run with `swift test -c release`. The live capture tests explicitly require the dedicated GitHub Actions environment and are skipped in ordinary local test runs, so running the suite does not record a developer's desktop.

CI builds its test window helper from reviewed repository source. The helper is separate from the recording process so application-exclusion behavior can be observed. Test recordings are temporary and deleted. The uploaded evidence consists of logs and capability summaries, plus the built application; no owner's recordings or signing key are uploaded.
