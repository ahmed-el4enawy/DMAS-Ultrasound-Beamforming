# Stage 2 package (Member 2)
> Files moved on 2026-12-06: see START_HERE.md (src/, scripts/stage2_*, results/stage2). Run `setup_project` first.
- delay_channels -> D, W of size nz x nLines x nChannels (depth x lines x channels). D unweighted, W = aperture weights.
- das_beamform = sum(D.*W,3)./sum(W,3). make_bmode returns env (linear), db, x_mm, z_mm.
- Baseline: f-number 1.5, Hann, 60 dB. Results in results_das_baseline.mat. Run: run_stage2
- Pair targets: reported by dip depth, not sidelobe level (neighbour is not a sidelobe).
- Known problems: (fill in)
