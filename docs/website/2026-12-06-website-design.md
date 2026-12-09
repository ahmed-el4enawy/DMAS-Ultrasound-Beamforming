# Website design: interactive DMAS vs DAS walk-through

Status: draft for team approval (2026-12-06). Product truth: `website/PRODUCT.md`.

## 1. Intent

A demo website for the SBE 4120 oral discussion. The visitor lives the project in pipeline order
(Data → DAS → DMAS → Contrast & noise → Depth & TGC → Results), changes the parameters, and sees the
effect on real images computed by the team's MATLAB pipeline.

Two users, one site:
- **Presenter** (team member on a projector): steps through each stage with the arrow keys; each
  stage tells a 2–4 step story while the image on the right animates to match.
- **Explorer** (examiner, alone, afterwards): jumps to any stage and plays with the controls.

## 2. Goals, non-goals, anti-goals

Goals
- Images dominate every screen; text is one short line per step plus at most one number.
- Every parameter change updates image, profile and numbers immediately.
- Every number is real (from `results/` or computed live from exported real data).
- Works offline from the file system (double-click `index.html`) and on GitHub Pages.

Non-goals
- No full-image recomputation in the browser (full images are precomputed per combination).
- No MATLAB at runtime, no server, no build step, no framework, no chart library.
- No mobile-first design; it must not break on a phone, but the target is laptop/projector.
- Stages 4 and 5 metrics (CNR, CR, TGC curve) are not computed by the site.

Anti-goals (would make it a failure even if it works)
- "AI slop": gradients, glow, glass, decorative icons, emoji, card grids, oversized hero text,
  marketing copy, invented numbers.
- Walls of text; the explanation belongs to the presenter's voice, not the screen.
- Colour as the only difference between DAS and DMAS.

## 3. Approaches considered (decided by the team)

| Decision | Options | Chosen | Why |
|---|---|---|---|
| Computation | MATLAB live via Python engine / precomputed + live JS on a crop / precomputed only | **precomputed + live JS on a crop** | runs anywhere, numbers identical to the report, still truly interactive |
| Stack | React + Vite + Recharts / plain HTML-CSS-JS | **plain HTML/CSS/JS**, SVG charts | simplest, no build, opens from disk |
| Look | Paper / Dark / Clinical navy | **Clinical navy** (mockup C) | calm, matches the proposal's navy |
| Structure | A one screen per stage / B long scroll / C one screen per stage + step-by-step story | **C** | serves presenter (arrows) and explorer (controls always live) |

## 4. Screen anatomy (every stage)

```
┌───────────────────────────────────────────────────────────────────────────────┐
│ DMAS vs DAS   0 Intro 1 Data 2 DAS [3 DMAS] 4 Contrast 5 Depth 6 Results  3/6 │  48 px bar
├──────────────────┬────────────────────────────────────────────────────────────┤
│ Stage 3          │  [ 32  64  96 (128) ]  [ (Hann) Rect ]  [ DAS | (DMAS) ]   │  one control row
│ DMAS             │ ┌────────────┐ ┌────────────┐ ┌─────────────────────────┐  │
│                  │ │            │ │            │ │ lateral profile (SVG)   │  │
│ 1 Multiply pairs │ │   DAS      │ │   DMAS     │ │                         │  │
│ 2 Noise cancels ●│ │  (image)   │ │  (image)   │ │ FWHM  0.68 → 0.42 mm    │  │
│   0.51→0.37 mm   │ │            │ │            │ │                         │  │
│ 3 The price: N²  │ │            │ │            │ └─────────────────────────┘  │
│                  │ └────────────┘ └────────────┘                              │
│ ← →  steps       │  caption: Phantom B · 128 ch · 60 dB                       │
└──────────────────┴────────────────────────────────────────────────────────────┘
```
- Story column fixed at ~280 px. The active step shows its one detail line; the others show only
  their title. Images take the remaining height (images are about 50 mm deep × 27 mm wide, so they
  are tall; they are the largest objects on screen).
- Keyboard: → / ← next/previous step, then next/previous stage; 0–6 jump to a stage; the stage
  bar is clickable. URL hash keeps the place (`#3.2`) so a refresh does not lose it.
- Controls are always active, independent of the current step. A step may *set* controls
  (e.g. step "fewer channels" switches N to 32) but the user can change them afterwards.

## 5. Stages and their content

All visuals come from the export (section 7). "Live" means recomputed in the browser on the crop.

0. **Intro.** One full-height before/after wipe: Phantom B, DAS on the left of a draggable divider,
   DMAS on the right. Title, the five names, one sentence. This viewport is the thesis.
1. **Data (Member 1).** Steps: the phantom (scatterer map, A or B) → one focused transmit (32
   elements, focus 30 mm, simple SVG diagram) → raw channel data of the centre line (128 channels,
   the echo hyperbolas). Controls: phantom A/B, noise clean/30/20/10 dB.
2. **DAS (Member 2).** Steps: delays straighten the hyperbolas (animated crossfade raw → delayed
   channel data) → sum → the B-mode image → lateral profile and FWHM. Controls: F-number
   (live, crop), apodization Hann/Rect.
3. **DMAS (Member 3).** Steps: multiply pairs (one pixel: products at the focus are all positive,
   off-axis they cancel; small SVG) → spectrum DC + 2f₀ and the band-pass (SVG chart, filter on/off)
   → narrower main lobe (DAS vs DMAS images and profile) → the cost (timing chart, pairs vs O(N)).
   Controls: channels 32/64/96/128, method DAS/DMAS, band-pass on/off.
4. **Contrast & noise (Member 4, pending).** Real DAS/DMAS images of Phantom B at each noise level
   with the cyst and background regions outlined. Metrics area shows "Pending · Member 4" and no
   numbers. Controls: noise level.
5. **Depth & TGC (Member 5, pending).** Real DMAS image showing the darkening away from 30 mm.
   TGC switch disabled with "Pending · Member 5".
6. **Results.** The numbers card (from `docs/STUDY_GUIDE.md` §11) and three charts drawn on entry:
   FWHM per depth (DAS vs DMAS), mean FWHM vs N, run time vs N (log scale).

## 6. Visual system (Clinical navy)

- Ground `#f3f5f8`, surface `#ffffff`, text `#1b2430`, muted `#5f6b7a`, hairline `#dfe4ea`,
  accent navy `#1c3d6c` (RGB 28,61,108, the proposal colour). Image tiles sit on `#0b0e12`.
- DAS drawn in grey `#8d99a8` **dashed**; DMAS in navy **solid**. Labels on the lines themselves.
- Type: system sans (Segoe UI / -apple-system / system-ui), two sizes for text plus one for stage
  titles; numbers use tabular figures. No webfonts (offline).
- Motion: one grammar only. Line charts draw in (stroke-dashoffset, 600 ms ease-out); images
  crossfade (250 ms); nothing bounces, nothing loops. `prefers-reduced-motion` turns all of it off.
- No shadows except a 1 px hairline; corner radius 6 px; no icons except arrows.

## 7. Data pipeline (MATLAB → website)

New script `scripts/report/export_web_data.m` (uses `setup_project`, `proj_path`), writes
`website/data/`:
1. **Full images**: PNG (8-bit grey, 60 dB, lateral ×4 interpolation for display) for
   phantom {A,B} × noise {clean,30,20,10} × N {32,64,96,128} × method {DAS,DMAS} × apod {Hann,Rect},
   F-number 1.5. 128 images, about 60 KB each. Uses `dmas_beamform(...,'fast')` (identical to pairs,
   tested) to keep the export under an hour. Needs `make_noisy_fs8` first.
2. **Metrics** (`metrics.js`): FWHM, W20, W40 of the five targets and the pair dip for every Phantom A
   combination; lateral profiles at 10/30/50 mm.
3. **Live crop** (`crop_A_clean.js`, `crop_A_snr20.js`): delayed channel data `D` of Phantom A,
   lines x = −3…12 mm (51 lines), depth 27–33 mm (about 470 samples), 128 channels, int16 with a
   scale factor, base64. About 6 MB raw each. Plus element positions, scan-line positions, depths,
   fs, fc, pitch.
4. **Filter** (`filter.js`): the second-order sections and gain of `dmas_filter` for fs = 60.8 MHz.
5. **Stage visuals**: scatter maps, raw and delayed channel data of the centre line (PNG), spectrum
   curves, sweep and timing tables (from `results/stage3`).
6. **Reference** (`reference.js`): MATLAB output on the crop for four fixed settings, used by
   `check.html` to verify the JS implementation.

All data files are `.js` files that assign to `window.DMAS_DATA`, so the site works from `file://`
(no `fetch`).

## 8. Live computation (browser)

`js/beamform.js` mirrors the MATLAB functions on the crop:
- weights `W` from F-number, apodization and N exactly as `select_channels` (half-aperture
  `min(z/(2F), N·pitch/2)`, nearest N elements, Hann over the active aperture);
- DAS = `Σ D·W / Σ W`; DMAS fast = `((Σa)² − Σa²)/2 / ((Σ√W)² − ΣW)/2`, `a = sign(D·W)·√|D·W|`;
- band-pass: zero-phase filtering equivalent to MATLAB `filtfilt` (same edge padding and initial
  conditions), along depth;
- envelope with a Hilbert transform via FFT along depth; normalize; dB; 60 dB clip;
- FWHM with the same linear interpolation as `fwhm.m`.
Acceptance: `check.html` compares JS to `reference.js`; maximum relative envelope error below 1e‑6
for all four settings, otherwise the live panel shows "unverified".

## 9. Files

```
website/
  index.html            single page, all stages
  css/site.css
  js/app.js             navigation, steps, controls, URL hash
  js/beamform.js        live DAS/DMAS on the crop
  js/charts.js          small SVG line/bar charts with draw-in
  data/                 generated by export_web_data.m (never edited by hand)
  check.html            JS vs MATLAB verification page
  PRODUCT.md
docs/website/           this design and the direction contract (not served with the site)
```

## 10. Direction contract (impeccable)

- THESIS: the image is the argument; a quiet clinical frame around large ultrasound images, refusing
  the dashboard-of-cards and the text-heavy explainer.
- OWN-WORLD: cool white ground, black image tiles, one navy accent, grey dashed DAS vs navy solid DMAS,
  hairlines only, system sans with tabular numbers.
- STORY: the visitor sees DMAS sharpen the image, understands why (pairs, coherence, 2f₀), sees the
  cost, and reproduces a headline number with a control.
- FIRST VIEWPORT: full-height DAS|DMAS wipe of Phantom B; title and names in the left column;
  "→ start" as the primary action.
- FORM: stage-by-stage instrument with a step-by-step story (structure C, chosen by the team);
  seed: none (pinned) "C · صفحة لكل stage + قصة خطوة خطوة".
- FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the
  verdict, DESIGN.md, and every shipping raster carrying its provenance.

## 11. Decisions made after the builder check (designer's calls, team may override)

1. **Two kinds of picture, kept visibly apart.**
   - *Full images* (large tiles) respond only to precomputed controls: phantom, noise, channels N,
     apodization. F-number is fixed at 1.5 and the band-pass is always on for them.
   - *Live zoom* (a third tile, framed and labelled "Live · Phantom A, 30 mm") is the crop, enlarged,
     with its own small control group: F-number, band-pass on/off, DAS/DMAS. Only this tile and its
     profile respond to the live controls. The full image shows a thin outline of the crop region.
   - The Stage 3 "DAS | DMAS" toggle belongs to the live zoom only; the full tiles always show both.
2. **Live crop covers every noise level** of Phantom A (clean, 30, 20, 10 dB). Phantom B selections
   change the full tiles only; the live zoom stays on Phantom A and says so. To keep the size down the
   crop is depth 25–35 mm (filtering and Hilbert run on this window), displayed 28–32 mm, lines
   −3…12 mm, 128 channels, int16: about 4 MB per noise level.
3. **Live numbers are labelled "live"** and shown next to the report value for the same target
   ("live 0.37 mm · report 0.37 mm"). Exact equality is not promised; `check.html` verifies the JS
   against MATLAB run on the same crop (relative error below 1e‑6).
4. **One shared state** (phantom, noise, N, apodization, F-number, band-pass, method), restored from
   the URL hash (`#s=3.2&ph=A&snr=clean&n=128&apod=hann&f=1.5&bp=1&m=dmas`). Each stage shows only the
   controls it needs, and every image tile carries a caption with its exact settings, so a number is
   never shown next to an image it does not belong to. Point-target numbers always name Phantom A.
5. **Live controls are only those in this design** (no pairs/fast switch, fixed 60 dB). Browser timings
   are not report numbers, so cost is shown only from `results/stage3`. PRODUCT.md is updated to match.
6. **Results card sources**: values from `results/` are read by the export; values not in `results/`
   carry a source label: sampling check ("compare_sampling, saved outcome"), rect apodization
   ("proposal v2, Table 6"), paper CR/CNR ("Matrone et al. 2015").
7. **The export and the check are run by the builder** (MATLAB R2024b is available on this machine);
   `make_noisy_fs8` runs first; the export calls `delay_channels`, `select_channels`,
   `dmas_beamform(...,'fast')` directly instead of `beamform_phantom`, which hard-codes 'pairs'.

## 12. Left to the builder
- Exact step wording (one line each, English), within the content above.
- Chart axis ticks and label placement.
- Responsive fallback below 900 px: story column above the images.
