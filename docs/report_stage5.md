# Stage 5 report parts (draft): depth study and TGC, summary of results

Method text is final. Every number in `[brackets]` must be copied from `results/stage5/` after `run_all`
(nothing in brackets has been measured yet).

## Depth study and time gain compensation (TGC)
*Addition taken from the discussion of Matrone et al. [1], not part of the core DAS/DMAS comparison.*

**Problem.** With a focused transmission the amplitude of an echo depends on its distance to the focus. DMAS
multiplies pairs of channel signals, so this loss is stronger than for DAS; [1] reports DMAS peaks 1 to 3 dB lower
than DAS away from the focus. The simulation has no attenuation, so the effect comes from focusing alone.

**Method.** The peak envelope amplitude of the five on-axis point targets of Phantom A (10 to 50 mm) is measured
for DAS and for DMAS (128 channels, f-number 1.5, Hann, 60 dB). Each amplitude is divided by the amplitude of the
target at the transmit focus (30 mm), and the gain curve is its inverse, g(z) = 1/a(z), one curve per method,
interpolated smoothly in dB between the targets. The linear envelope is multiplied by g(z) before normalization and
log compression. The curves are validated on point targets at 15, 25, 35 and 45 mm that were not used for the fit.

**What TGC can and cannot change.** TGC multiplies each depth row by a constant, so FWHM, W20 and W40 are identical
with and without TGC; the effects are the peak amplitude against depth, the uniformity of the speckle brightness and
any comparison between different depths. The contrast of a cyst changes only through the small variation of the gain
across the cyst and its background ring.

**Results.**
- Amplitude of the targets at 10, 20, 40, 50 mm relative to 30 mm: DAS [ ] dB, DMAS [ ] dB (`tgc_curves.csv`).
- Peak spread over 10-50 mm: DAS [ ] dB, DMAS [ ] dB without TGC; [ ] dB and [ ] dB with TGC.
- Validation on unseen targets: spread after TGC DAS [ ] dB, DMAS [ ] dB (limit 1 dB): [PASS/FAIL] (`V` in `results_depth.mat`).
- Largest change of a width caused by TGC: [ ] mm (expected 0).
- Phantom B: CNR / CR of the cysts at 25 and 40 mm, without and with TGC: [ ] (`depth_phantomB.csv`); speckle brightness
  against depth: [ ] dB between 12 and 55 mm without TGC, [ ] dB with TGC (`figures/stage5/speckle_vs_depth.png`).

Figures: `figures/stage5/tgc_curves.png`, `depth_amplitude.png`, `depth_metrics.png`, `phantomB_tgc.png`,
`speckle_vs_depth.png`, `tgc_validation.png`, `elements_contrast.png`.

## Summary of results
Table: `results/stage5/summary_dmas_vs_das.csv` (change of DMAS relative to DAS in percent or dB, for every metric and
experiment: point targets at 128 and 64 channels, number of channels, run time, noise sweep, contrast, depth).
- Main lobe (FWHM, W20, W40): [ ] % narrower at 128 channels, [ ] % at 64 channels.
- Sidelobes and lateral pair dip: [ ] dB, [ ] dB.
- Contrast (CNR, CR) against the number of channels (`elements_contrast.csv`) and the noise sweep: [ ].
- Cost: pair-wise DMAS [ ] times DAS at 128 channels; the equivalent O(N) form [ ] times.

## Abstract and conclusion (to write with the final numbers)
Cover: what DMAS does, the setup (L11-5v, focused transmit, 8 fc), the main numbers of the summary table, the price
(N^2 run time and the O(N) form), the depth loss and what TGC fixes, and the limits (simulation without attenuation,
lateral sampling of 0.3 mm, unstable sidelobe level).

[1] G. Matrone, A. S. Savoia, G. Caliano and G. Magenes, "The Delay Multiply and Sum Beamforming Algorithm in
Ultrasound B-Mode Medical Imaging," IEEE Trans. Med. Imaging, vol. 34, no. 4, pp. 940-949, 2015.
