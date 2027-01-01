# TospikPDF roadmap — V7.1.2

Goal: top-five technical quality, not an asserted market ranking. Offline-first; preserve 43 tools, Premium/test button, universal APK and validated workflows. No forced paid service. Release gates: CI, actual Office/PDF round trip, phone tests; compare same input/device against reference apps. Never equate source checks with Android execution.

## V7.0.6 performance/security (partial)
- Count: optional outer-shape matching, bounded worker, scoped cancellation, manual correction, camera zoom fallback. General detector, rotated/perspective keyboard and arbitrary objects remain open.
- Secure redaction: retain existing clean raster rebuild; add structural output checks, cancellation checkpoints, disk sync and resource accounting. Object-level redaction preserving text on unaffected regions requires independent leakage tests and remains open.
- Archive: optional preview/apply migration of historical root documents; no automatic deletion.
- Engine/task/memory telemetry: extend to count and redaction. Unified coverage of all tools and scan-session crash recovery remain open.

## Carried forward (including earlier 30/44/48-section plans)
- OCR: real Android TR/DE/EN benchmarks, RapidOCR/PaddleOCR and runtime comparisons, automatic regional OCR, confidence calibration, native text first, reading order, font/style and glyph cleanup.
- Document Engine: shared camera/PDF/gallery model, form and table geometry, photographs, independent media, actual editable DOCX/XLSX/PPTX, no loss, preserve validated Registration/Alkmene/EARTH workflows, consistent single/batch, synchronized comparison.
- Universal editor: true format-aware editing, search/replace, formatting, independent images, undo/redo, atomic save, recover drafts and scan sessions, compatibility tests.
- PDF: content-adaptive compression, lossless CCITT/JBIG2 evaluation, safe object-level redaction, signatures/forms/links/vector preservation, PDF/A validation.
- Scanner/studio: general offline counting, book dewarp, receipt/form analysis, photo enhancement, signature/watermark, QR privacy, camera controls, session recovery.
- Runtime: engine registry, task IDs and cancellation, bounded memory/cache, privacy, crash recovery, performance profiling.
- V7.1.0 Global Quality: build representative multilingual corpus, same-device competitor benchmark, P50/P95 latency, RAM, CER/WER, layout/content preservation and accessibility. Do not claim top-five before evidence.
- Publication and monetization (Google Play/AdMob): deferred until product quality gates; preserve existing configuration.

## V7.1.0 incremental quality gate
- Post-capture zoom/pan and original-image selection coordinates (pinch in every editing mode; optional one-finger navigation mode). Android gesture tests pending.
- Shape matching default enabled; real keyboard accuracy remains open. No untested semantic detector added.
- Global quality benchmark: same input, device, profiles and output validation; independent competitor/device measurements pending.

## V7.1.1 — experimental contour count
- Explicit ROI and sample-based OpenCV multi-contour proposals, manual review. Previous matcher remains default. Android compilation/device validation pending. General semantic counting, automatic routing, and same-device competitor benchmarks remain open. No new runtime or model added.

## V7.1.2 — Counting UX and asymmetric ROI
- Default automatic contour-first route, bounded fallback to original shape matching when contour returns no candidates or is unavailable; manual engines remain available. Not a learned quality router.
- Optional independently adjustable convex quadrilateral search area and exemplar; zoom/pan retains original image coordinates. Polygon center containment in native contour and fallback routes, exemplar edge lengths for geometric candidate sizes. Full perspective rectification and general duplicate reduction still open.
- Need Android gesture/routing/rotation tests, real whole-image precision/recall, repeatable 30/48/35 and tilted objects, speed/RAM, safe cancellation. No claimed competitor or Android benchmark in this release.
- Roadmap and release notes are archived by version; preserve prior root ROADMAP.md copy in V7.1.1 archive. Old root file can be removed after checking archived copy equality; ZIP extraction cannot delete it automatically.
