# START HERE: DMAS beamforming project (SBE 4120)

Simulation study: Delay Multiply and Sum (DMAS) vs Delay and Sum (DAS) beamforming,
MATLAB + MUST toolbox. Stages 1-5 are delivered. All four test scripts pass and `run_stage4`, `run_stage5`, `run_elements_contrast` and
`make_summary` have been run in MATLAB R2024b (2026-12-09); `run_all` has not been run end to end yet.
Comparison with the paper: `docs/comparison_with_paper.md`.
One command runs everything: `run_all` (see its header for the options).

Full explanation of the whole project (for the oral discussion): `docs/STUDY_GUIDE.md`.

## 1. Every MATLAB session
```matlab
cd dmas_project        % or the full path of this folder
setup_project          % adds must/, src/, scripts/, tests/ to the path and cd's to the root
```
All code finds files through `proj_path(...)`, so it does not matter which folder MATLAB is in afterwards.

First time only (MATLAB Online / a fresh copy):
```matlab
make_noisy_fs8         % builds the 6 noisy _fs8 datasets from the 2 clean ones (~1 min)
test_metrics           % Stage 1 tests  -> "PASSED"
test_dmas              % Stage 3 tests  -> every line ends in PASS
```

## 2. Folder structure
| Folder | Content | Who |
|---|---|---|
| `setup_project.m` | adds the paths, run first | - |
| `must/` | MUST toolbox (simus, getparam, pfield, ...), third party, do not edit | D. Garcia |
| `src/simulation/` | `make_param`, `make_phantoms`, `generate_rf`, `add_noise` | Member 1 |
| `src/beamforming/` | `delay_channels`, `das_beamform`, `make_bmode` (optional `tgc_gain` input added by Member 5) | Member 2 |
| | `tgc_curve`, `tgc_gain_at` | Member 5 |
| | `dmas_beamform`, `dmas_filter`, `dmas_slow`, `select_channels`, `beamform_phantom` | Member 3 |
| `src/metrics/` | `fwhm`, `sidelobe_level`, `noise_floor`, `lateral_profile` | Member 1 |
| | `width_at`, `sidelobe_level_ml` | Member 3 |
| | `make_roi`, `cnr`, `contrast_ratio` | Member 4 |
| | `compute_metrics`, `peak_amplitude` | Member 5 |
| `src/utils/` | `proj_path`, `out_path` (paths relative to the project root) | - |
| `scripts/stage1_data/` | `make_datasets` (4 fc), `make_datasets_fs8`, `make_noisy_fs8` (8 fc) | Members 1, 3 |
| `scripts/stage2_das/` | `run_stage2` (DAS baseline) | Member 2 |
| `scripts/stage3_dmas/` | `run_stage3`, `time_dmas_vs_das`, `compare_sampling` | Member 3 |
| `scripts/stage4_contrast_noise/` | `run_stage4` (CNR, CR, speckle statistics, noise sweep) | Member 4 |
| `scripts/stage5_depth_tgc/` | `run_stage5` (depth study, TGC), `validate_tgc`, `run_elements_contrast`, `make_summary` | Member 5 |
| `run_all.m` | master script: datasets, tests, Stages 2-5, report figures, summary | Member 5 |
| `scripts/report/` | `make_report_figures` (print figures -> `figures/report/`) | Member 3 |
| `tests/` | `test_metrics`, `test_arrival_time`, `test_dmas`, `test_contrast`, `test_stage5` | Members 1, 3, 4, 5 |
| `data/` | RF datasets (`.mat`, large, not in the code folders) | Members 1, 3 |
| `results/stageN/` | saved results (`.mat`, `.csv`) of each stage | all |
| `figures/stageN/` | figures of each stage (`.png`); `figures/report/` = proposal figures | all |
| `docs/` | stage READMEs, study guide, proposals, archive | all |

Rule: a stage writes only into its own `results/stageN` and `figures/stageN` (use `out_path`).

## 3. Which data to use
Use the `_fs8` files (RF sampled at 8 fc = 60.8 MHz). The Stage 1 files (4 fc = 30.4 MHz) are kept for
Stage 2 and the tests, but are too low for DMAS (it produces content up to about 2.5 fc).

| File | Content |
|---|---|
| `data/phantomA_clean_fs8.mat` | point targets, clean (`rf`, `t`, `param`, `xs`, `zs`, `rc`) |
| `data/phantomB_clean_fs8.mat` | cyst phantom, clean (`rf`, `t`, `param`, ...) |
| `data/phantom{A,B}_snr{30,20,10}_fs8.mat` | noisy versions (`rfn`, `pn` instead of `rf`, `param`), made by `make_noisy_fs8` |
| `data/targets_cysts.mat` | true target positions `A` and cysts `cysts` (cx, cz, r in m) |

## 4. Reconstruct an image with DAS and DMAS
```matlab
S = load(proj_path('data','phantomB_snr20_fs8.mat')); p = S.pn;   % clean files: p = S.param
dz = p.c/(2*p.fs); z = (12e-3:dz:55e-3).';                        % depth grid, 12-55 mm
o = beamform_phantom(S, z, 1.5, 'hann', 128);                     % f-number 1.5, Hann, 128 channels
Bdas  = make_bmode(o.das, p.xl, z, 60);                           % DAS image
Bdmas = make_bmode(dmas_filter(o.dmas, p.fs, p.fc), p.xl, z, 60); % DMAS: always band-pass first
imagesc(Bdmas.x_mm, Bdmas.z_mm, Bdmas.db, [-60 0]); colormap gray; axis image
```
Each B-mode struct has `env` (linear, use it for all metrics), `db`, `dr`, `x_mm`, `z_mm`.

Ready-made clean images (no need to re-run):
```matlab
R = load(proj_path('results','stage3','results_dmas_phantomB.mat'));   % R.BB = DAS, R.BBD = DMAS
R = load(proj_path('results','stage3','results_dmas_phantomA.mat'));   % R.BA = DAS, R.BD = DMAS
```

## 5. Stage 4 (Member 4): contrast and noise
- Cyst 1: centre (x = -5 mm, z = 25 mm), radius 2 mm. Cyst 2: centre (x = 5 mm, z = 40 mm), radius 3 mm.
- CNR = |mu_b - mu_c| / sqrt(sigma_b^2 + sigma_c^2); CR = 20 log10(mu_c / mu_b) (linear envelope, before log).
- Speckle statistics (mean, variance, histogram, mu/sigma) of the background for DAS and DMAS.
- Noise sweep: clean, SNR 30, 20, 10 dB: CNR/CR (Phantom B), FWHM, W20 and `noise_floor` (Phantom A).
- Settings: f-number 1.5, Hann, 128 channels, 60 dB. Save to `results/stage4`, `figures/stage4`.

## 6. Stage 5 (Member 5): depth, TGC and the master script
Delivered: see `docs/README_stage5.md` (how to run, outputs, design decisions).
```matlab
test_stage5       % acceptance check of Stages 1-4 + Stage 5 tests
run_stage5        % TGC curves (one per method), depth study with and without TGC, validation
run_elements_contrast % CNR / CR of both cysts for 32-128 channels (Phantom B)
make_summary      % DMAS vs DAS change for every metric and experiment -> results/stage5/summary_dmas_vs_das.csv
run_all           % everything in order
```
- TGC uses the optional `tgc_gain` input of `make_bmode` (off by default). It does not change widths (FWHM, W20, W40).
- First full run done (2026-12-09). Open: the TGC validation on unseen targets (2.3-2.5 dB spread, limit 1 dB), `run_all` end to end, final report, abstract, conclusion, presentation (draft: `docs/report_stage5.md`).

## 7. Rules for the shared Drive
- Do not overwrite or delete other members' files; new files go into your stage folders.
- Big generated files (noisy data) are rebuilt with scripts, not uploaded.
- "N channels" = the N elements nearest each scan line (f-number still applied inside them).
