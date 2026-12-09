# Stage 1 package (Member 1)
> Files moved on 2026-12-06: see START_HERE.md (src/, scripts/stage1_data, tests/; datasets stay in data/). Run `setup_project` first.
Run order: `test_metrics` -> `test_arrival_time` (creates data/timing.mat) -> `make_datasets`.
- RF array: samples x channels x lines (128 channels, 91 lines, fs = 4*fc = 30.4 MHz); time vector t.
- Lines: param.xl (-13.5..13.5 mm, step 0.3 mm). 32 active TX elements, focus 30 mm.
- Timing model: t_tx(z) = (dmax + z - zf)/c + param.t_off ; delay_channels relies on param.dmax, param.zf, param.t_off.
- Files: data/phantom{A,B}_{clean,snr30,snr20,snr10}.mat (noisy files hold rfn, pn instead of rf, param).
- Positions: data/targets_cysts.mat. Metrics take linear envelope, axes in mm.
- Known problems: (fill in)
