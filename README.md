# DMAS-Ultrasound-Beamforming

Simulation of **Delay Multiply and Sum (DMAS)** beamforming versus conventional
**Delay and Sum (DAS)** for ultrasound B-mode imaging. Medical Imaging I (SBE 4120), Team 11.

DMAS (Matrone et al., *IEEE Trans. Med. Imaging*, 2015) multiplies the delayed channel
signals in pairs before summing them. This measures their spatial coherence and suppresses
off-axis and incoherent echoes, which gives a narrower main lobe, lower sidelobes and better
contrast. The project simulates raw RF channel data with the MUST toolbox, reconstructs
images with both beamformers on the same data, and compares them.

## Pipeline

```
Phantoms  ->  RF channel data  ->  Delays + focusing  ->  DAS / DMAS  ->  Envelope + log  ->  Images + metrics
(points,      (MUST SIMUS,         (dynamic receive,      (DMAS adds       (Hilbert, 60 dB)    (FWHM, SLL, noise floor,
 cysts)        focused transmit)    f-number 1.5, Hann)    band-pass)                           CNR, contrast ratio)
```

Setup: L11-5v linear array (128 elements, 0.3 mm pitch, 7.6 MHz), focused transmit at 30 mm
with 32 active elements, 91 scan lines, RF sampled at 4·f0 = 30.4 MHz.

## Project status

| Stage | Content | In this repository |
|-------|---------|--------------------|
| 1 | Phantoms, RF simulation, noise, resolution metrics | yes |
| 2 | Delays, DAS, image chain, DAS baseline | yes |
| 3 | DMAS and its band-pass filter, elements sweep, run time | not added yet |
| 4 | Contrast metrics (CNR, contrast ratio), cyst study, noise sweep | not added yet |
| 5 | TGC, depth study, `compute_metrics`, master script `run_all` | not added yet |

Stages 3 to 5 are added as each stage is handed over. See `README_stage1.md` and
`README_stage2.md` for the hand-over notes of the stages that are present.

## Requirements

- MATLAB (developed on R2024b) with the Signal Processing Toolbox (`hilbert`, `butter`, `filtfilt`).
- The MUST toolbox functions are already included in this repository (see below).
- The Parallel Computing Toolbox is optional; the simulator uses it when available.

## How to run

Run from the repository root, in this order:

```matlab
test_metrics          % synthetic tests of FWHM, sidelobe level, lateral profile, add_noise
test_arrival_time     % checks the echo arrival time and creates data/timing.mat
make_datasets         % simulates Phantoms A and B, clean and at SNR 30/20/10 dB (slow)
run_stage2            % DAS images and baseline table -> results_das_baseline.mat
```

The simulated datasets are **not stored in git** (each file is 45 to 230 MB). They are fully
reproducible with `make_datasets`, which writes `data/phantom{A,B}_{clean,snr30,snr20,snr10}.mat`.
The two small files `data/timing.mat` and `data/targets_cysts.mat` are tracked.

### Data conventions

- RF data: `samples x channels x scan lines`, with a time vector `t` (seconds).
- Delayed signals (`delay_channels`): `depth x scan lines x channels`, plus weights `W` of the same size.
- Images: depth along rows, lateral position along columns, with axes in millimetres.
- All metric functions take the **linear envelope** (before log compression).

## Repository contents

**Project code (this team)**

| File | Purpose |
|------|---------|
| `make_param.m` | Probe and imaging parameters (`param` structure) |
| `make_phantoms.m` | Phantom A (points, lateral pair) and Phantom B (speckle, two anechoic cysts) |
| `generate_rf.m` | Focused-transmit RF simulation, one transmit per scan line, all channels kept |
| `add_noise.m` | White Gaussian noise at a given SNR, fixed seed |
| `make_datasets.m` | Builds and saves all datasets in `data/` |
| `delay_channels.m` | Round-trip delays, dynamic receive focusing, aperture weights |
| `das_beamform.m` | Weighted sum over channels (DAS) |
| `make_bmode.m` | Hilbert envelope, normalisation, log compression, dynamic range |
| `lateral_profile.m`, `fwhm.m`, `sidelobe_level.m`, `noise_floor.m` | Point-target metrics |
| `test_metrics.m`, `test_arrival_time.m` | Validation of the metrics and of the simulation timing |
| `run_stage2.m` | DAS baseline: images, metric table, checks |
| `results_das_baseline.mat`, `das_phantomA.png`, `das_phantomB.png`, `phantomB_map.png` | Stage 2 outputs |

**MUST toolbox (third party)**

`simus`, `pfield`, `getparam`, `getpulse`, `txdelay`, `das`, `dasmtx`, `rf2iq`, `bmode`,
`tgc` and the other functions of the MUST toolbox by Damien Garcia, with its user guide
(`MUST user guide.pdf`), example data (`LVscat.mat`, `PWI_disk.mat`, `RFsignal@20MHz.mat`)
and change log (`updates.txt`). MUST is distributed under the LGPL-3.0-or-later; the licence
text is in `COPYING.LESSER.txt`. Website: <https://www.biomecardio.com/MUST>.

## References

1. G. Matrone, A. S. Savoia, G. Caliano and G. Magenes, "The Delay Multiply and Sum Beamforming
   Algorithm in Ultrasound B-Mode Medical Imaging," *IEEE Trans. Med. Imaging*, vol. 34, no. 4,
   pp. 940-949, 2015.
2. D. Garcia, "SIMUS: An open-source simulator for medical ultrasound imaging. Part I: Theory &
   examples," *Comput. Methods Programs Biomed.*, vol. 218, p. 106726, 2022.
3. D. Garcia, "MUST: Matlab UltraSound Toolbox," <https://www.biomecardio.com/MUST>.
