# Stage 5 package (Member 5): TGC, depth study, metric table, master script

Run `setup_project` first. Needs the Stage 3 results (`run_stage3`) and `data/phantomA_clean_fs8.mat`.
One command runs the whole project: `run_all` (see below).

## What was built
| File | Content |
|---|---|
| `src/metrics/peak_amplitude.m` | peak of the linear envelope near each on-axis target (same search window as `lateral_profile`) |
| `src/beamforming/tgc_curve.m` | TGC curve of one method: `g(z) = 1/amplitude(z)`, amplitudes of the five Phantom A targets normalized to the 30 mm target |
| `src/beamforming/tgc_gain_at.m` | gain at any depth (pchip in dB between the targets, constant outside 10-50 mm) |
| `src/beamforming/make_bmode.m` | new optional 6th input `tgc_gain` (a `tgc_curve` struct or a gain vector). **Off by default**: without it the output is identical to before and has no `tgc` field |
| `src/metrics/compute_metrics.m` | FWHM, W20, W40, SLL, noise floor, peak amplitude, CNR and contrast ratio of a DAS and a DMAS image in one table (Phantom A or B) |
| `scripts/stage5_depth_tgc/run_stage5.m` | depth study with and without TGC, validation, figures |
| `scripts/stage5_depth_tgc/validate_tgc.m` | simulates new targets at 15, 25, 35, 45 mm and checks the TGC curves on them |
| `scripts/stage5_depth_tgc/run_elements_contrast.m` | elements sweep (32, 64, 96, 128 channels) on Phantom B with CNR and contrast ratio through `compute_metrics` (work division: "elements sweep with contrast metrics") |
| `scripts/stage5_depth_tgc/make_summary.m` | one table: change of DMAS relative to DAS for every metric and experiment |
| `tests/test_stage5.m` | acceptance check of Stages 1-4 (every function called once) + synthetic tests of Stage 5 |
| `run_all.m` (project root) | master script: datasets, tests, Stages 2-5, report figures, summary |

The TGC input of `make_bmode` is called `tgc_gain` (not `tgc`) so that it does not hide the MUST function `tgc.m`.

## How to run
```matlab
setup_project
test_stage5                      % acceptance check + Stage 5 tests (every line PASS)
run_stage5                       % depth study (~ a few minutes; 'validate',false skips the simulation)
run_elements_contrast            % CNR and contrast ratio against the number of channels (Phantom B, a few minutes)
make_summary                     % summary table of DMAS vs DAS
run_all                          % everything, in order (see the header of run_all.m for the options)
```

## Outputs
| Path | Content |
|---|---|
| `results/stage5/results_depth.mat` | `Cdas`, `Cdmas` (TGC curves), `TA` / `TB` (metrics tables, `TGC` column true/false), `dip`, `sp` (speckle vs depth), `V` (validation), `settings` |
| `results/stage5/depth_phantomA.csv`, `depth_phantomB.csv`, `tgc_curves.csv` | the same tables as CSV |
| `results/stage5/results_elements_contrast.mat`, `elements_contrast.csv` | `Tc`: N, Target (cyst), Method, CNR, CR_dB for 32, 64, 96, 128 channels |
| `results/stage5/summary_dmas_vs_das.csv` / `.mat` | columns Experiment, Condition, Metric, DAS, DMAS, Change, Unit |
| `figures/stage5/` | `tgc_curves`, `depth_amplitude`, `depth_metrics`, `phantomB_tgc`, `speckle_vs_depth`, `tgc_validation`, `elements_contrast` (.png) |

## Design decisions
- **Source images of the TGC curves:** the 128-channel DAS and DMAS images of Stage 3 (both on the same 8 fc depth
  grid, same aperture, apodization and image chain), instead of the 4 fc DAS image of Stage 2, so that both curves
  come from identical reconstructions. `run_stage5` reads f-number, apodization and filter band from the Stage 3
  settings, stops if Stage 3 was not run on the 8 fc data, and passes the same settings to `validate_tgc`;
  `run_elements_contrast` also takes them from Stage 3.
- **TGC curve:** one per method, from the five on-axis Phantom A targets (10 to 50 mm), normalized to the focal
  depth (30 mm), `g = 1/amplitude`, interpolated smoothly (pchip in dB). It is applied to the linear envelope
  before the normalization and the log compression.
- **TGC does not change widths.** It multiplies every row by a constant, so FWHM, W20 and W40 are the same with and
  without TGC (`run_stage5` prints the largest difference; it must be ~0). What changes is the peak amplitude across
  depth and the brightness of the image. Contrast (CNR, CR) of a cyst changes only through the small gain
  variation across the cyst and its ring. This is expected, not a bug (see `docs/STUDY_GUIDE.md`, section 8).
- **No attenuation in the simulation.** TGC here compensates the loss of amplitude away from the focus
  (stronger for DMAS, as reported by Matrone et al. 2015), not tissue attenuation. In the report it is labelled
  as an addition taken from the discussion of the paper.
- **Validation:** point targets are deterministic, so the "other seed" of the work division does not change them;
  the validation targets are at new depths (15, 25, 35, 45 mm). Pass criterion: peak amplitudes agree within 1 dB
  (max - min) after TGC. The scale of each image is its own maximum, so only the spread is compared.
- **Speckle brightness vs depth** (Phantom B): mean envelope in 4 mm depth bands, |x| <= 10 mm, outside two cyst
  radii, relative to the band at the focus. This is an independent check of the curve fitted on the points.
- **Metrics** use the Stage 3 conventions: `sidelobe_level_ml` in a +-6 mm window, `width_at` for W20 and W40.
  The sidelobe level is unstable on this data (see `README_stage3.md`), so widths and the pair dip carry the comparison.

## Known problems / status
- The code of this stage was written without access to MATLAB in the environment where it was prepared:
  **run `test_stage5` and then `run_stage5` first**, and fix anything that fails before using the numbers.
- `run_stage4` writes `results/stage4/results_noise.mat` (used by `make_summary`). The `stage4_*.mat` files delivered
  by Member 4 have other names and are not read by this stage.
- The final report, abstract, conclusion and presentation need the numbers produced by `run_all`; the draft of the
  Stage 5 report parts is in `docs/report_stage5.md`.
