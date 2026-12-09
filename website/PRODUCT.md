# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Stack
Static HTML/CSS/JS, no framework and no build step (team decision, 2026-12-06). Charts drawn as inline SVG
(no chart library; Recharts was considered and dropped because it needs React). Opens from the file
system or any static host (GitHub Pages); must work offline on the presentation laptop.

## Users
1. The team (5 students, SBE 4120 Medical Imaging I) presenting the project live in the oral discussion,
   driving the site on a projector or laptop while each member explains their stage.
2. The examiner, during the discussion and afterwards alone, exploring the stages and changing the
   parameters to check that the claims hold.

## Product Purpose
An interactive walk-through of a simulation study that compares Delay Multiply and Sum (DMAS) with
Delay and Sum (DAS) ultrasound beamforming. The visitor lives the whole pipeline in order: data
(Stage 1), DAS (Stage 2), DMAS (Stage 3), contrast and noise (Stage 4), depth and TGC (Stage 5), final
results. Success: after a few minutes the visitor can say, in their own words, why multiplying channel
pairs narrows the main lobe, what it costs, and can reproduce a headline number by moving a control.

## Positioning
Every image and number comes from the team's own MATLAB pipeline (MUST/SIMUS simulation, 128-element
L11-5v probe), not from illustrations. The live part recomputes DAS and DMAS in the browser on real
delayed channel data exported from MATLAB, and is checked against MATLAB output.

## Operating Context
- Shown in a university oral exam, likely on a projector; each member presents their own stage.
- The examiner may later open it alone, without the team, on an ordinary laptop browser.
- MATLAB is not available in the browser; MATLAB exports results and a small cropped dataset once.

## Capabilities and Constraints
- Precomputed results (images, metrics, profiles) for every stage, exported from MATLAB.
- Live in-browser recomputation on a cropped region of Phantom A (30 mm target and the lateral pair):
  receive channels N, apodization (Hann/Rect), F-number, method (DAS / DMAS), band-pass on/off,
  at a fixed 60 dB dynamic range. Live values are labelled "live".
- Stages 4 and 5 are not done yet (Members 4 and 5); their sections must show honest "pending" states
  until results exist, and must never show invented numbers.
- Final numbers are the 8 fc results in `../results/` and `../docs/STUDY_GUIDE.md` section 11.

## Brand Commitments
- Visual direction pinned by the team: "Clinical navy" (cool white ground, the proposal's navy
  RGB 28,61,108 as the one accent, sans-serif only), chosen 2026-12-06 from three mockups.
- Explicit anti-goals from the team: no "AI slop", nothing flashy or glowing, calm colours that are easy
  on the eyes, simplicity first, good user experience.
- Language of the site: English (the course and the report are in English).

## Evidence on Hand
- B-mode images and metrics: `../results/stage2`, `../results/stage3`; figures in `../figures/`.
- Proposals: `../docs/proposals/` (v1, v2). Final numbers card: `../docs/STUDY_GUIDE.md` section 11.
- Absent and must not be fabricated: CNR/CR, noise-sweep and TGC results (Stages 4 and 5).

## Product Principles
1. Show the mechanism, then the number: every claim sits next to the control that reproduces it.
2. One idea per stage; the order of the site is the order of the pipeline.
3. Real data only; pending work is labelled pending.
4. Works for a presenter (big, sequential) and for a lone explorer (self-explanatory, free navigation).

## Accessibility & Inclusion
Readable on a projector: large type, high contrast for text, never colour alone to separate DAS and DMAS
(line style or labels as well). Keyboard navigation between stages (arrow keys) for the presenter.
