# Stage 5 (Member 5): depth study, TGC, summary
`run_stage5.m` (depth study with and without TGC), `validate_tgc.m` (TGC curves on unseen targets) and
`run_elements_contrast.m` (elements sweep with contrast metrics) and `make_summary.m` (DMAS vs DAS summary table). Functions: `src/beamforming/tgc_curve.m`, `tgc_gain_at.m`,
`src/metrics/compute_metrics.m`, `peak_amplitude.m`. Test: `tests/test_stage5.m`. Master script: `run_all.m`
in the project root. Results go to `results/stage5/` and `figures/stage5/`.
Hand-over notes: `docs/README_stage5.md`.
