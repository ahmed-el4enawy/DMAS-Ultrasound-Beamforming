# DMAS-Ultrasound-Beamforming

Simulation of **Delay Multiply and Sum (DMAS)** beamforming versus conventional
**Delay and Sum (DAS)** for ultrasound B-mode imaging. Medical Imaging I (SBE 4120), Team 11.

DMAS (Matrone et al., *IEEE Trans. Med. Imaging*, 2015) multiplies the delayed channel
signals in pairs before summing them. This measures their spatial coherence and suppresses
off-axis and incoherent echoes, which gives a narrower main lobe, lower sidelobes and better
contrast. The project simulates raw RF channel data with the MUST toolbox, reconstructs
images with both beamformers on the same data, and compares them.

> **New here? Read [`START_HERE.md`](START_HERE.md)** (how to start, data files, how to reconstruct an
> image). The full explanation of the project is in [`docs/STUDY_GUIDE.md`](docs/STUDY_GUIDE.md).

## Pipeline

```
Phantoms  ->  RF channel data  ->  Delays + focusing  ->  DAS / DMAS  ->  Envelope + log  ->  Images + metrics
(points,      (MUST SIMUS,         (dynamic receive,      (DMAS adds       (Hilbert, 60 dB)    (FWHM, SLL, noise floor,
 cysts)        focused transmit)    f-number 1.5, Hann)    band-pass)                           CNR, contrast ratio)
```

Setup: L11-5v linear array (128 elements, 0.3 mm pitch, 7.6 MHz), focused transmit at 30 mm
with 32 active elements, 91 scan lines. DMAS uses RF sampled at 8·f0 = 60.8 MHz (`_fs8` datasets).

## Project status

| Stage | Content | Status |
|-------|---------|--------|
| 1 | Phantoms, RF simulation, noise, resolution metrics | done |
| 2 | Delays, DAS, image chain, DAS baseline | done |
| 3 | DMAS and its band-pass filter, comparison with DAS, elements sweep, run time | done |
| 4 | Contrast metrics (CNR, contrast ratio), cyst study, noise sweep | delivered (`scripts/stage4_contrast_noise/`, `results/stage4/`) |
| 5 | TGC, depth study, `compute_metrics`, master script `run_all` | run in MATLAB R2024b on 2026-12-09: `test_stage5` and `run_stage5`, `run_elements_contrast`, `make_summary` pass (results in `results/stage5/`). The TGC check on unseen targets (15-45 mm) leaves a 2.3-2.5 dB peak spread against the 1 dB limit. `run_all` has not been run end to end |

Comparison with the paper (Matrone et al. 2015): `docs/comparison_with_paper.md`; the paper's own setup is
re-created by `scripts/report/run_paper_replication.m` (results in `results/paper_comparison/`).

## Quick start

Requirements: MATLAB (developed on R2024b) with the Signal Processing Toolbox. The MUST toolbox
is included in `must/`.

```matlab
cd <path to this folder>
setup_project      % adds must/, src/, scripts/, tests/ to the path
make_noisy_fs8     % first time only: builds the noisy _fs8 datasets from the clean ones
test_metrics       % Stage 1 tests
test_dmas          % Stage 3 tests
test_contrast      % Stage 4 tests
test_stage5        % Stage 5 tests + acceptance check of Stages 1-4
run_all            % reproduces every result, figure and table (see the header of run_all.m)
```

Stage 5 alone (needs the Stage 3 results and the `_fs8` datasets):
```matlab
run_stage5             % TGC curves, depth study with and without TGC, validation on unseen targets
run_elements_contrast  % CNR and contrast ratio for 32, 64, 96, 128 receive channels (Phantom B)
make_summary           % one table: change of DMAS relative to DAS -> results/stage5/summary_dmas_vs_das.csv
```

## Folder structure

| Folder | Content |
|--------|---------|
| `must/` | MUST toolbox by D. Garcia (third party, LGPL-3.0-or-later, unchanged) |
| `src/` | project functions: `simulation/`, `beamforming/`, `metrics/`, `utils/` |
| `scripts/` | stage scripts `stage1_data/` ... `stage5_depth_tgc/`, and `report/` |
| `run_all.m` | master script: runs the whole chain and reproduces every figure and table |
| `tests/` | `test_metrics`, `test_arrival_time`, `test_dmas`, `test_contrast`, `test_stage5` |
| `data/` | RF datasets (large, **not in git**); only `timing.mat` and `targets_cysts.mat` are tracked |
| `results/` | saved results of each stage (`stageN/`) |
| `figures/` | figures of each stage (`stageN/`) and the report figures (`report/`) |
| `docs/` | stage READMEs, study guide, archive |
| `resources/`, `Dmas_project.prj` | MATLAB Project files |

The RF datasets (45 to 230 MB each) are rebuilt with the scripts in `scripts/stage1_data/`
(`make_datasets`, `make_datasets_fs8`, `make_noisy_fs8`); they are not uploaded to GitHub.

## References

1. G. Matrone, A. S. Savoia, G. Caliano and G. Magenes, "The Delay Multiply and Sum Beamforming
   Algorithm in Ultrasound B-Mode Medical Imaging," *IEEE Trans. Med. Imaging*, vol. 34, no. 4,
   pp. 940-949, 2015.
2. D. Garcia, "SIMUS: An open-source simulator for medical ultrasound imaging. Part I: Theory &
   examples," *Comput. Methods Programs Biomed.*, vol. 218, p. 106726, 2022.
3. D. Garcia, "MUST: Matlab UltraSound Toolbox," <https://www.biomecardio.com/MUST>.
