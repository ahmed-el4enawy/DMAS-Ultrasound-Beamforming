# Stage 3 package (Member 3): DMAS, comparison with DAS, cost and number of elements

Version: final (RF simulated at 8 fc = 60.8 MHz, the `_fs8` datasets). Results and figures in this folder
match the numbers in the final proposal (`proposal/main.pdf` on the old account).

## How to run (first: `setup_project` in the dmas_project folder)
> Since the restructuring: functions are in `src/`, scripts in `scripts/stage3_dmas/`, results in `results/stage3/`, figures in `figures/stage3/`. Paths below are relative to the project root.
| Command | What it does | Time* |
|---|---|---|
| `test_dmas` | acceptance check of the Stage 2 package + all Stage 3 unit tests (every line must end in PASS) | ~5 s |
| `run_stage3` | Phantom A: spectrum, images, 64-ch comparison table, elements sweep; Phantom B images | a few min |
| `time_dmas_vs_das` | run time of DAS and DMAS for 16/32/64/128 channels, median of 5 runs | ~1 min |
| `compare_sampling` | checks that the old 4 fc data + x2 upsampling gives the same results as the 8 fc data | ~10 s |
| `make_noisy_fs8` | builds the six noisy `_fs8` files from the two clean ones (needed on MATLAB Drive, see below) | ~1 min |
| `make_datasets_fs8` | re-simulates Phantom A and B at 8 fc (only if the `_fs8` files are missing) | ~3 h (Phantom B) |

\* on the team laptop with MATLAB R2024b. Needs the Signal Processing Toolbox (`butter`, `filtfilt`, `hilbert`).

## Data: use the `_fs8` files
DMAS creates content up to about 2.5 fc = 19 MHz, so the RF must be sampled above 5 fc. The Stage 1 files are sampled
at 4 fc = 30.4 MHz (Nyquist 15.2 MHz = 2 fc), which is too low. `make_datasets_fs8.m` re-simulates the same phantoms
(same seed, probe and transmit settings) at 8 fc = 60.8 MHz and writes NEW files; the Stage 1 files are not touched:

| File | Variables | RF size (samples x channels x lines) |
|---|---|---|
| `data/phantomA_clean_fs8.mat` | `rf`, `t`, `param`, `xs`, `zs`, `rc` | 4412 x 128 x 91 |
| `data/phantomA_snr{30,20,10}_fs8.mat` | `rfn`, `t`, `pn`, `xs`, `zs`, `rc` | 4412 x 128 x 91 |
| `data/phantomB_clean_fs8.mat` | `rf`, `t`, `param`, `xs`, `zs`, `rc` | 5332 x 128 x 91 |
| `data/phantomB_snr{30,20,10}_fs8.mat` | `rfn`, `t`, `pn`, `xs`, `zs`, `rc` | 5332 x 128 x 91 |

`param.fs` = 60.8 MHz and `param.t_off` (time-origin calibration at 8 fc) are stored in each file.

**On the shared MATLAB Drive only the two clean `_fs8` files are uploaded** (the noisy ones are ~2.6 GB and the
upload kept failing). Run `make_noisy_fs8` once (a few seconds): it rebuilds the six `snr` files from the clean ones
with the same `add_noise` call and seeds, and the result is bit-identical to the original files (checked with `isequal`).

**If the `_fs8` files are not available** (they total ~3 GB), use the Stage 1 files with x2 upsampling: in
`run_stage3.m` set `srcA/srcB = 'data/phantom?_clean.mat'` and `up = 2` (same in `time_dmas_vs_das.m`).
`compare_sampling` shows the difference is negligible: FWHM changes by at most 0.009 mm (DAS) and 0.002 mm (DMAS),
DMAS image correlation 0.97, and the RF power above 15.2 MHz is -98 dB of the total.

## Functions handed over
- `dmas_beamform(D,W,method)`: DMAS from the Stage 2 delayed signals `D`, weights `W` (nz x nLines x nChannels).
  - `'pairs'` (default): loop over channel i, multiply with all j > i at once, signed sqrt sign(p)sqrt|p|, sum.
  - `'fast'`: same result in O(N): sum_{i<j} a_i a_j = ((sum a)^2 - sum a^2)/2 with a = sign(s)sqrt|s|.
  - Channels are apodized first (s_i = w_i D_i). Output divided by sum_{i<j} sqrt(w_i w_j) (DMAS version of DAS
    dividing by sum(W)), so brightness does not change with the number of active elements.
  - Output is NOT filtered: always call `dmas_filter` next, then `make_bmode`.
- `dmas_filter(x,fs,fc,band)`: zero-phase Butterworth band-pass along depth (order 4, filtfilt).
  Default band [0.5 2.5] fc = 3.8-19 MHz (paper: 6-30 MHz for 12 MHz). Stops with an error if the upper edge is above Nyquist.
- `select_channels(D,param,z,fnum,apod,Nch)`: keeps the Nch elements nearest to each scan line and recomputes the
  Hann weights over the active half-aperture min(z/(2 fnum), Nch*pitch/2). Nch = 128 gives exactly the Stage 2 W.
- `beamform_phantom(S,z,fnum,apod,Nlist)`: DAS + unfiltered DMAS of a whole dataset for several channel counts.
  Delays computed once; blocks of 13 scan lines (exact, lines are independent) to keep memory below ~0.5 GB.
- `width_at(x,p,lev_dB)`: main-lobe width at `lev_dB` below the peak (first crossing on each side, linear
  interpolation), as in Matrone et al. 2015, Table II. `width_at(x,p,-6)` = `fwhm(x,p)`. Used for W20 and W40.
- `sidelobe_level_ml(x,p)`: same as Stage 1 `sidelobe_level`, but the main lobe is first taken as the region above
  -6 dB and then extended to the first minimum. Identical results except when the main-lobe top has a small dip
  (DMAS, 32 ch, 40-50 mm), where `sidelobe_level` reports the other half of the main lobe as a 0 dB "sidelobe".
- `dmas_slow(D,W)`: triple-loop reference (small data only). `test_dmas`: the tests.

### Typical use (Stage 4 / Stage 5): reconstruct a phantom with DAS and DMAS
```matlab
S = load(proj_path('data','phantomB_snr20_fs8.mat')); p = S.pn;                  % noisy files: rfn/pn, clean files: rf/param
fs_img = p.fs; dz = p.c/(2*fs_img); z = (12e-3:dz:55e-3).';         % one depth sample per RF sample (60.8 MHz)
o = beamform_phantom(S, z, 1.5, 'hann', 128);                       % o.das, o.dmas (unfiltered)
Bdas  = make_bmode(o.das, p.xl, z, 60);                             % .env (linear), .db, .x_mm, .z_mm
Bdmas = make_bmode(dmas_filter(o.dmas, fs_img, p.fc), p.xl, z, 60);
```
With the Stage 1 (4 fc) files use `fs_img = 2*p.fs` instead (x2 upsampling on the depth grid).

### Ready-made reconstructions (clean data, 128 ch, 60 dB)
No need to re-run if only the clean images are needed: load the B-mode structs directly.
```matlab
R = load(proj_path('results','stage3','results_dmas_phantomB.mat'));   % R.BB = DAS, R.BBD = DMAS  (3396 x 91, depth 12-55 mm)
R = load(proj_path('results','stage3','results_dmas_phantomA.mat'));   % R.BA = DAS, R.BD = DMAS  (3949 x 91, depth 5-55 mm); R.BA64/R.BD64 at 64 ch
imagesc(R.BB.x_mm, R.BB.z_mm, R.BB.db, [-60 0]); colormap gray; axis image
```
Each struct has `env` (linear envelope, normalized to its max: use this for metrics), `db`, `dr`, `x_mm`, `z_mm`.

## Results saved
| File | Content |
|---|---|
| `results/stage3/results_dmas_phantomA.mat` | 128 ch: `das`, `dmas_raw`, `dmas`, `z`, `BA`, `BD`, `T`; 64 ch: `BA64`, `BD64`, `T64`, `pair_dip`; `settings` |
| `results/stage3/comparison_64ch.csv` | the comparison table at 64 ch (DAS baseline, DAS 64, DMAS 64): FWHM, SLL, NF, W20, W40 per target |
| `results/stage3/results_elements.mat` / `.csv` | sweep 32/64/96/128: `FWHM`, `W20`, `W40`, `SLL`, `NF` (target x N x method), `DIP`, `TIME`, `T_el`, `T_sum` |
| `results/stage3/results_timing.mat`, `timing_dmas_vs_das.csv` | timing table `Tt` (median of 5) + multiplication counts |
| `results/stage3/results_dmas_phantomB.mat` | Phantom B, 128 ch: `dasB`, `dmasB_raw`, `zB`, `BB` (DAS), `BBD` (DMAS), `settings` |
| Figures (`figures/stage3/`) | `dmas_spectrum`, `das_vs_dmas_phantomA(_64ch)`, `lateral_profiles_phantomA(_64ch)`, `elements_sweep`, `elements_fwhm_per_depth`, `timing_vs_channels`, `das_vs_dmas_phantomB` (.png) |

## Main results (Phantom A, clean)
- 128 ch: DMAS FWHM 0.37-0.44 mm vs DAS 0.51-0.78 mm (28-43 % narrower). Width at -40 dB about one third smaller.
- Lateral pair at 30 mm (64 ch): dip DAS -48.4 dB, DMAS -57.5 dB.
- Timing, 128 ch: DAS 0.024 s, DMAS (pairs) 5.0 s (~210x), DMAS (fast, O(N)) 0.12 s (~5x).

## Decisions
- RF at 8 fc (`_fs8` files), so no upsampling is needed (`up = 1`). DAS on this grid matches the Stage 2 baseline
  (FWHM within 0.010 mm).
- Same settings as the DAS baseline: f-number 1.5, Hann, 60 dB, sidelobe window |x| <= 6 mm.
- "N receive channels" = the N elements nearest to the scan line, f-number still applied inside them.
  At 64 ch the f-number limits the aperture down to z = 2*1.5*9.6 mm = 28.8 mm; deeper, the 64 channels limit it.
  **The team should confirm this definition** (Stages 4 and 5 reuse it).
- Main-lobe width at -20 and -40 dB (`width_at`) is reported next to the sidelobe level, because the sidelobe level
  is unstable on this data (see below).
- Timing: only the beamforming step is timed (delays/selection are shared by both methods), grid 3949 x 13 pixels,
  1 warm-up + 5 runs, median.

## Known problems / notes for the report
- Lateral sampling = 0.3 mm (one scan line per pitch). The DMAS main lobe (~0.4 mm) covers only 2-3 lines, so FWHM is coarse.
- The sidelobe level depends strongly on which depth row holds the peak (e.g. DAS at 30-40 mm gives -104 / -117 dB at
  128 ch, and -Inf at 40 mm with 64 ch when no local maximum exists in the window). FWHM, W20 and W40 are stable, so
  the "lower sidelobes" criterion is shown with W20/W40 and the pair dip rather than with the sidelobe level alone.
- With band [0.5 2.5] fc some content around fc remains after the filter. Band [1 2.5] fc removes it and lowers the
  DMAS sidelobes at 40-50 mm; FWHM unchanged.
- Noise floor on the clean phantom (-90 to -160 dB) is numerical residue; it becomes meaningful on the noisy datasets (Stage 4).
- Phantom B: DMAS darkens away from the focus (top and bottom of the image), as reported in the paper -> Stage 5 TGC.
- `docs/archive/report_stage3.md` still holds the first (4 fc + upsampling) numbers; the final numbers are in `proposal/main.pdf`.
