# Our results vs the paper (Matrone et al., IEEE TMI 2015, `docs/paper.pdf`)

Two comparisons, both from real runs (2026-12-09/10). Nothing was tuned to match the paper, except one choice marked below.

1. **Replication with the paper's own setup** (`scripts/report/run_paper_replication.m`) - this is the fair comparison.
2. **The project's setup** (L11-5v, F# 1.5, Hann, Stages 3-5) - a different experiment, shown for completeness.

---

## 1. Replication with the paper's setup

Setup copied from the paper (Section II-B): 192 elements, pitch 0.2 mm, 12 MHz, 2-cycle pulse, 68 % bandwidth, transmit
32 elements focused at 15 mm, **fixed 64-element receive aperture with rectangular weights (no dynamic apodization)**,
100 MHz sampling, Tukey band-pass pre-filter 4-18 MHz, F-DMAS band-pass 6-30 MHz (Table I). All beamforming goes through the
project's own `delay_channels`, `select_channels`, `das_beamform`, `dmas_beamform` (nothing changed in Member 3's code).
Differences that remain: MUST/SIMUS instead of Field II; PSFs simulated one depth at a time; in-plane 2D scatterers
(51,813 points, 20 per resolution cell) instead of the 10 x 10 x 1 mm volume; the CR/CNR regions are the project's `make_roi`
defaults (the paper does not give them). Outputs: `results/paper_comparison/`, `figures/paper_comparison/`.

### Cyst phantom (anechoic cyst, 3 mm diameter, 15 mm, 70 dB)
| | Paper DAS | Paper F-DMAS | Ours DAS | Ours F-DMAS |
|---|---|---|---|---|
| CR (dB) | -44.4 | -60.9 | **-45.4** | **-59.6** |
| CNR | 1.8 | 1.3 | **1.75** | **1.18** |
| Background variance, DMAS / DAS | | about 1.4 | | 1.14 (absolute), 2.2 (relative to mean^2) |

CR improves by 14 dB with DMAS (paper: 16 dB) and CNR drops by about a third (paper: 28 %). Same conclusion as the paper.

### Point spread function (single point, depths 5, 15, 30, 50 mm)
| Quantity | Paper DAS / F-DMAS | Ours DAS / F-DMAS |
|---|---|---|
| -6 dB lateral width at 5 mm | 0.14 / 0.14 mm | 0.15 / 0.12 mm |
| -6 dB lateral width at 15 mm (focus) | 0.21 / 0.20 | 0.19 / 0.18 |
| -6 dB lateral width at 30 mm | 0.39 / 0.35 | 0.37 / 0.34 |
| -6 dB lateral width at 50 mm | 0.65 / 0.57 | 0.64 / 0.58 |
| -6 dB axial width (all depths) | 0.11-0.14 / 0.11-0.14 | 0.13-0.15 / 0.14-0.15 |
| Floor of the beampattern at 15 mm | about -77 / -103 dB | -76 / -104 dB (median over 1.5-3 mm) |
| Grating lobes near x = +-8-10 mm | -52 / -66 dB | -53 / -81 dB |
| Highest side lobe, 1-3 mm | not given | -66 / -85 dB |
| PSF peak relative to the focus, DMAS minus DAS | 1-3 dB lower | 5 mm: -1.5 dB, 30 mm: 0.0 dB, 50 mm: +0.5 dB |

Reading: the -6 dB widths agree with the paper to 0.02 mm at every depth (DMAS is within 5 % of DAS at the focus and 8-20 % narrower
away from it; the paper has 5 % at the focus and 0-12 % away from it); axial width is the same for both methods. The floor level matches
(note: the 1.5-3 mm window for it was chosen after looking at the plot, because the paper does not say where the floor is read).
The DAS grating lobes match (-53 vs -52 dB); our DMAS grating lobes are 15 dB lower than the paper's (-81 vs -66 dB).
The peak loss of DMAS away from the focus is smaller than the paper's 1-3 dB (only visible at 5 mm).

### Where the widths do not agree: -20 dB and below
Our `width_at` is a **first cut-off**: it walks out from the peak until the profile first drops below the level. The paper
(Table II note) adds adjacent side lobes that stay above the level to the main-lobe width. This is why the paper's -40 dB
lateral width of DAS at 5 mm is 2.16 mm and ours is 0.25 mm. At -20 dB and below the two tables are therefore **not
comparable** until `width_at` gets the same rule; the DMAS/DAS ratio goes the same way in both. The full table is in
`results/paper_comparison/table2_widths.csv` (ours and the paper's side by side).

### Not done
- Noise experiments of the paper (Fig. 4c-d, 5), the three-line amplitude test, and the in vivo carotid image.
- A 10 x 10 x 1 mm volume phantom (MUST here is 2D in-plane).
- The cyst run takes about 73 min (51,813 scatterers, 61 lines); PSFs about 5 min.

---

## 2. The project's own setup (Stages 3-5)

L11-5v probe, 128 elements, focus 30 mm, F# 1.5, Hann window. Different experiment, so only the direction is compared.

| Quantity | Paper | Ours (DAS -> DMAS) | Agreement |
|---|---|---|---|
| Main lobe at -6 dB | equal | 0.51 -> 0.37 mm at the focus (-28 %), mean -38 % | No: DMAS narrower (not seen with the paper's setup above) |
| Width at -20 / -40 dB | -24 % / -29 % at 15 mm | -18 % / -31 % at the focus | Yes |
| Noise floor, sidelobes, clean data | DMAS lower | DMAS higher: SLL -75 -> -64 dB | No (not seen with the paper's setup) |
| Noise floor, sidelobes, noisy data | DMAS better | -15 / -14 / -13 dB (SNR 30 / 20 / 10) | Yes |
| CR, clean | DMAS better by 16 dB | DMAS worse by 3-9 dB (128 ch); better by 10 dB with 32 ch | No (not seen with the paper's setup) |
| CR, noisy | | DMAS better by 12 / 10 / 5 dB (SNR 30 / 20 / 10, cyst 1) | |
| CNR | 1.8 -> 1.3 | 1.70 -> 1.17, 1.63 -> 1.03 | Yes |
| Cost | higher | 207x DAS (pairs), 4.9x (fast) | Yes |

The three "No" rows disappear when the paper's receive setup is used (section 1). That is consistent with the explanation that
our Hann window and F# 1.5 already give the DAS very low sidelobes, so the DMAS has little left to improve in clean data.
It does not isolate Hann from F#: for that, run the project's setup once with `'rect'` and once with F# 3.
