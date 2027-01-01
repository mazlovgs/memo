# TospikPDF roadmap — V7.1.3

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


## V7.1.3 — Global Quality & Benchmark (partial)
- User phone feedback: V7.1.2 automatic counting with asymmetric area 97 proposals, positive UX; exact recall/precision unmeasured. Preserve it; no count algorithm changes in V713.
- Empty-primary oversized (>7M pixels) OCR rescue: bounded working raster under existing isolated Tesseract limits, mapping word coordinates back, cancellation/ownership tests. Ordinary successful results unchanged. New helper is not another OCR engine. Android validation pending.
- Fixed local multilingual corpus, SHA-256, 36 desktop OCR trials, 42 CLI calls, plus six real reference crop CLI calls. Same-device scorer verifies fixture identity, includes failures, no competitor ranking. RapidOCR/PaddleOCR/ML Kit Android measurements unavailable; do not claim new OCR model or general quality gain. Preserve conservative routing, benchmark models/runtimes and ordinary low-confidence rescue before deployment.
- P0 carried: actual Android OCR comparison TR/DE/EN, automatic evidence-gated routing, shared Document Engine, text/photo partition, regressions. P1 carried: font/style and old glyphs, actual PDF object editing, safe object redaction, Universal Editor, receipt/form analysis, photo enhancement, synchronized comparison, engine/task/memory lifecycle, crash recovery, atomic save, cache, real cancellation. Global Quality: same-device CamScanner, iLovePDF, Adobe, Foxit, Smallpdf trials, completion/error rates, matched coverage and central report. No claim of top-five market position.
- V7.1.4 Professional PDF Editor: investigate true text and image objects without destroying searchable text, forms, vectors or signatures; safe fallback. V7.1.5 Advanced Document Engine: general forms/tables/fonts and mixed documents. V7.1.6 Performance & Reliability: lifecycle, memory, security, recovery. V7.2.0 Global Professional Edition: independent quality and release readiness. Prior 30/44/48/27 task inventory remains in scope; stages are not completed solely by a version bump.
- All new release notes, including this ROADMAP, live in docs/archive/V7.1.3. No auto-deletion of earlier docs. Preserve offline-first, 43 tools, Premium/test button and universal APK; publication/AdMob deferred per user.

## V7.1.4
Reviewed scan recovery implemented; Android verification pending. Existing editor, OCR routing and counting unchanged. Remaining: real RapidOCR/PaddleOCR inference, font integration audit, competitor same-input benchmarks, full regression, live capture recovery. Do not mark these complete.

## V7.1.5 — Reviewed scan workflow correction
V7.1.4 phone feedback: other tests positive; page-editor return may exit scan, decorations missing, editor save unclear, delete notice persists. V7.1.5 adds guarded single route completion, separate page confirmation/document export, visible signature/watermark/text tools, shared native raster decorations, one-second inline deletion notice and last-delete undo in both review/list. Existing snapshot schema and storage unchanged. Native preview/export and navigation need Android device verification. Basic text/watermark marks only, not full independent image insertion or advanced PDF editor embedding. No OCR engine change; real model/competitor benchmarks, font/style audit, memory and general document analysis remain open. No new dependency or root documentation files.

## Fixed release closure plan (user-approved)
V7.1.5 phone feedback: all tests successful. V7.1.6 closes existing style integration gap, not new features. Rich OCR DOCX uses existing generic raster font hints; auto Excel OCR final cells receive conservative unique exact-word style matches only; PDF native font/form path preserved. Generic approximation, no exact font identity. V7.1.7 performance/lifecycle/memory/stability; V7.1.8 actual same-input competitor benchmark; V7.1.9 critical fixes and release readiness; V7.2.0 release candidate only if gates met. No new feature names or scope expansion. Prior open inventory retained as backlog; RapidOCR/PaddleOCR optional only if measured benefit and deployment viability. No inference/runtime added here; Android and actual competitor benchmarks still open. No market ranking claim.

## V7.1.7 — bounded preview queues and tool counter
V7.1.6 phone feedback: all successful. Preserve all existing 42 cards + scanner tab (43 total). Single localized total on unfiltered tools screen; filtered count remains actual visible cards. Bounded PDF full (1 worker, 8 pending), thumbnail (1,32), device thumbnail (2,32); explicit rejection and retry for full PDF viewer, null thumbnails, OOM response, graceful executor shutdown. No running work cancellation or global memory manager overhaul; other queues untouched. Actual Android latency/RAM and saturation UX remain unmeasured. V7.1.8 same-input competitor benchmark; V7.1.9 critical fixes/release readiness; V7.2.0 candidate only if gates met. No new features. RapidOCR/PaddleOCR and earlier open items retained as backlog, not claimed complete.

## V7.1.8 — final viewer corrections and benchmark gate
User confirmed other V7.1.7 tests successful. Correction: tools tab contains 42 cards; scanner is separate, not included in the displayed count. No removed tool. One-finger horizontal swipe at fit scale in PDF reader, workspace preview and edited-output preview; pinch/zoom remains separate. Edited-output dialog requests one page at a time with previous/next, count and retry; existing native temporary PDF generation per selected page unchanged. Android/Flutter execution still required. Six fixture identities checked; zero competitor device runs. V7.1.9 release-critical fixes and final readiness, V7.2.0 candidate only if gates met. No new features. No ranking or performance claim without evidence.

## V7.1.9 — final critical fixes (release gates remain)
V7.1.8 user phone tests positive except PDF-to-DOCX opens externally / offers external app, and slow preview page loading. Actual failed DOCX not provided, so exact file-specific cause unconfirmed. Normal open routes converge on the existing internal Office/PDF/text/image editors. Explicit external action stays separate; archive names preserve actual Office extension, type detection uses stored path and falls back to display name/MIME, completion paths have a file-backed fallback. Office error screen offers retry before optional external open. No new editor, conversion engine, dependency, Premium change or tool addition. The tools tab remains 42 cards plus separate scanner.
PDF output and file preview use a session-local LRU encoded-page cache (3 pages, 8 MiB retained, up to 4 distinct in-flight requests), deduplicated requests, sequential adjacent page prefetch, retry on failures and disposal/document-switch invalidation. Unedited pages in the canvas output preview use direct source rendering; edited pages still use the existing native temporary PDF path. Snapshot frozen for dialog lifetime; actual export and validation unchanged. No promise of zero spinner, no measured Android speed/RAM improvement, no new global memory manager.
V7.2.0 remains release candidate only after phone regression, full CI/APK and publication gates. Competitor same-input device benchmarks, RapidOCR/PaddleOCR inference, advanced engine tasks and earlier noncritical open items retained as backlog; no new pre-release scope unless critical. Market ranking not established. All technical docs archived by version; no old file deletion. User requested closeout rather than further feature expansion.

## V7.1.9.1 — Office repair before release
V7.1.9 phone: same Registration Form PDF opens in Excel, but Word and PPTX show no editable text. Source confirms image-only defaults and rejection of empty text even with valid media. Default editable text in UI and native routes; keep explicit preserve-appearance mode and smart Word mode; support our raster DOCX/PPTX visual previews without pretending images are editable text. Excel conversion unchanged. Phone validation with exact PDF remains mandatory, as does release readiness. V7.2.0 is a release candidate only after blockers resolved. No new features. No ranking claim. Earlier open backlog preserved.
