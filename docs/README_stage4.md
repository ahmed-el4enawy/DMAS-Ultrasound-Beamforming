# Stage 4 package (Member 4): contrast metrics, cyst study, noise sweep
> Files placed in the project structure (see START_HERE.md): functions in `src/metrics/`, test in `tests/`,
> script in `scripts/stage4_contrast_noise/`, results in `results/stage4/`, figures in `figures/stage4/`.
> Run `setup_project` first.

Run order: `test_contrast` (all lines PASS) -> `run_stage4` (needs Stage 3 functions + `data/*_fs8.mat`).
- `make_roi(x_mm,z_mm,cx_mm,cz_mm,r_mm[,fin,fbg])` -> logical masks (interior 0.65 r; ring 1.2-1.8 r), size nz x nx.
- `cnr(env,inMask,bgMask)` -> |mu_b-mu_c|/sqrt(var_b+var_c), linear envelope. Second output: mean/var/count.
- `contrast_ratio(env,inMask,bgMask)` -> 20log10(mu_c/mu_b) dB.
- `run_stage4` options: 'use_fs8' (true), 'prefilter' (false), 'Nch' (128), 'levels'.
- Cysts read from `data/targets_cysts.mat`: (-5,25) mm r=2 mm and (+5,40) mm r=3 mm.
- `run_stage4` writes `results/stage4/results_cyst.mat` and `results/stage4/results_noise.mat`
  (resA{level,method}: 5x3 [FWHM SLL NF]; resB{level,method}: 2x6 [CNR CR mu_b var_b mu_c var_c];
  method 1 = DAS, 2 = DMAS) and the figures `figures/stage4/cyst_images_60_70dB.png`,
  `speckle_histograms.png`, `noise_sweep.png`, `example_snr10.png`.

## Delivered result files (as received from Member 4)
| File | Note |
|---|---|
| `results/stage4/stage4_metrics_verified.mat` | verified metrics (2.6 KB) |
| `results/stage4/stage4_cyst_images.mat` | cyst B-mode images (9 MB) |
| `figures/stage4/*.png` | the four figures listed above |

These two `.mat` files were produced after the last edit of `run_stage4.m` and have different names from the
files the script writes (`results_cyst.mat`, `results_noise.mat`). Checked on 2026-12-09: `stage4_metrics_verified.mat`
has the same variables as `results_noise.mat` and was made with `use_fs8 = false` (4 fc data, x2 upsampling). Re-running
`run_stage4` on the 8 fc data reproduces its numbers (clean FWHM 0.677 / 0.417 mm; cyst 1: CNR within 0.04, CR within 1.3 dB at every noise level).

## Known problems
- Not filled in by the author.
- `run_stage4` writes its own `results_noise.mat`/`results_cyst.mat` in addition to the delivered `stage4_*.mat`.
