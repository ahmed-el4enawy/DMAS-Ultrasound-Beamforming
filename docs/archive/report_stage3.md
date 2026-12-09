# Report parts - Stage 3 (Member 3)

Draft text for the final report. Figures and tables refer to files in `dmas_project/`.
Numbers come from `run_stage3` and `time_dmas_vs_das` (clean Phantom A, f-number 1.5, Hann apodization, 60 dB).

---

## 1. The DMAS beamformer

### 1.1 Principle
After the receive delays of Section [DAS], every pixel has N time-aligned channel signals s_1 ... s_N
(array `D`, depth x scan lines x channels, from `delay_channels`). DAS adds them. The Delay Multiply And Sum (DMAS)
algorithm of Matrone et al. [1] instead combines every pair of channels:

    y_DMAS = sum_{i=1}^{N-1} sum_{j=i+1}^{N} sign(s_i s_j) * sqrt(|s_i s_j|)

The product s_i s_j is large and positive when the two signals agree (echo from the pixel) and changes sign
randomly when they do not (off-axis echoes, clutter, noise), so these contributions cancel in the sum. DMAS therefore
acts as a measure of the coherence across the aperture, which narrows the main lobe and lowers the sidelobes.
The signed square root brings the result back to the units of the RF signal (V instead of V^2), so DAS and DMAS
images have the same dynamic behaviour after log compression.

The product of two signals at the centre frequency f_c contains a component at 0 Hz and one at 2 f_c
(cos(wt) cos(wt) = 1/2 + 1/2 cos(2wt)). The useful image is the 2 f_c part, so the DMAS output is band-pass filtered.

### 1.2 Implementation
- Apodization: each channel is first weighted with the same Hann weights as DAS (s_i = w_i D_i).
- Normalization: the sum is divided by sum_{i<j} sqrt(w_i w_j), the DMAS equivalent of DAS dividing by sum(w_i),
  so that brightness does not depend on the number of active elements of the dynamic aperture.
- Vectorization (`dmas_beamform`, method `'pairs'`): one loop over channel i; channel i is multiplied with all channels
  j > i at once for every pixel. It was checked against a plain triple-loop version (`dmas_slow`) on synthetic data and
  on Phantom A data around the 30 mm target with 128 channels: maximum relative difference 1.6e-15 (round-off).
- O(N) form (method `'fast'`): since sign(s_i s_j) sqrt(|s_i s_j|) = a_i a_j with a_i = sign(s_i) sqrt(|s_i|),
  the pair sum equals ((sum a_i)^2 - sum a_i^2) / 2. This gives the same image (difference 2e-15) with about 2N
  instead of N(N-1)/2 multiplications per pixel.
- Sampling: the RF was simulated at f_s = 4 f_c = 30.4 MHz, whose Nyquist frequency (15.2 MHz = 2 f_c) is below the
  DMAS band (up to 2.5 f_c = 19 MHz). The delayed signals are therefore computed on a depth grid with half the step
  (spline interpolation inside `delay_channels`), i.e. f_s = 60.8 MHz. DAS on this grid reproduces the Stage 2
  baseline (FWHM within 0.006 mm).
- Band-pass filter (`dmas_filter`): 4th-order Butterworth, 0.5 f_c to 2.5 f_c = 3.8-19 MHz (the paper's 6-30 MHz for a
  12 MHz probe, scaled), applied forward and backward (`filtfilt`) so that it has zero phase and the targets do not move
  in depth (all peaks within 0.025 mm of DAS).
- The filtered output goes through the same `make_bmode` as DAS (Hilbert envelope, normalization to its own maximum,
  20 log10, 60 dB).

### 1.3 Spectrum (Fig. `dmas_spectrum.png`)
Before the filter, the DMAS spectrum has its maximum at 0 Hz and a second band around 2 f_c (peak 14.4 MHz, -13 dB).
The filter removes the DC part completely and leaves the 2 f_c band as the maximum. Some content around f_c
(4-10 MHz, between -9 and -20 dB) remains inside the pass band; see Section 2.4.

---

## 2. DMAS versus DAS on point targets (Phantom A)

### 2.1 Images (Figs. `das_vs_dmas_phantomA.png`, `das_vs_dmas_phantomA_64ch.png`)
All five on-axis targets and the lateral pair appear at the same positions with both methods. With DMAS the targets
are visibly smaller, and the weak arc artefacts on both sides of the 10 mm target in the DAS image disappear.

### 2.2 Comparison table, 64 receive channels (`comparison_64ch.csv`)
"64 channels" means the 64 elements nearest to each scan line, with the f-number 1.5 still applied inside them.
The active aperture is therefore limited by the f-number down to 28.8 mm and by the 64 channels below that.

| z (mm) | FWHM DAS (mm) | FWHM DMAS (mm) | change | SLL DAS (dB) | SLL DMAS (dB) | change (dB) |
|---|---|---|---|---|---|---|
| 10 | 0.71 | 0.42 | -40 % | -47.1 | -50.2 | -3.1 |
| 20 | 0.77 | 0.44 | -42 % | -47.3 | -67.7 | -20.4 |
| 30 | 0.53 | 0.38 | -27 % | -71.8 | -76.0 | -4.2 |
| 40 | 0.84 | 0.72 | -13 % | -68.4 | -63.1 | +5.3 |
| 50 | 1.23 | 0.90 | -27 % | -44.5 | -47.9 | -3.3 |

Lateral pair at 30 mm (x = 8 and 10 mm): the dip between the two peaks is -47.8 dB with DAS and -57.9 dB with DMAS,
so DMAS separates the two targets more clearly.
The Stage 2 DAS baseline (128 channels) is included in the csv file for reference. On this clean phantom the noise floor
is only numerical residue (-90 to -160 dB) and is not interpreted here; it is studied with noise in Stage 4.

### 2.3 Full aperture (128 channels)
| z (mm) | 10 | 20 | 30 | 40 | 50 |
|---|---|---|---|---|---|
| FWHM DAS (mm) | 0.71 | 0.77 | 0.51 | 0.65 | 0.75 |
| FWHM DMAS (mm) | 0.42 | 0.44 | 0.37 | 0.42 | 0.44 |
| SLL DAS (dB) | -47.1 | -47.3 | -72.2 | -78.7 | -52.6 |
| SLL DMAS (dB) | -50.2 | -67.7 | -77.0 | -69.1 | -61.0 |

DMAS reduces the FWHM by 28-42 % at every depth (mean 0.68 -> 0.42 mm, -38 %).

### 2.4 Discussion and limitations
- The main lobe is narrower with DMAS at every depth and every channel count. The sidelobe level is lower with DMAS
  at 4 of 5 depths; the exception is 40 mm, where DAS is lower by 5-10 dB.
- The sidelobe level is very sensitive to the depth row on which the lateral profile is taken: moving from the Stage 2
  depth grid to the upsampled grid changes the DAS value at 40 mm from -52.5 to -78.7 dB, while FWHM changes by less
  than 0.01 mm. The 40 mm exception should be read with this in mind; the lateral profiles
  (`lateral_profiles_phantomA*.png`) show lower DMAS sidelobes over most of the range.
- With few channels and far from the focus, the top of the DMAS main lobe has a small dip. The Stage 1 function
  `sidelobe_level` then reports the second half of the main lobe as a 0 dB sidelobe. All SLL values in this section use
  `sidelobe_level_ml`, which first takes the region above -6 dB as main lobe; it gives identical values in every other case.
- Filter band: a band of 1-2.5 f_c instead of 0.5-2.5 f_c removes the residual f_c content and lowers the DMAS
  sidelobes at 40 and 50 mm (128 ch: -78 and -80 dB instead of -69 and -61 dB) without changing the FWHM.
- The scan lines are 0.3 mm apart, so the DMAS main lobe (about 0.4 mm) is sampled by only 2-3 points and the FWHM
  values are coarse; the relative improvement is more reliable than the absolute width.

---

## 3. Computational cost (`time_dmas_vs_das`, Fig. `timing_vs_channels.png`)

Run time of the beamforming step only (the delay step is the same for both methods and is not timed), on the same
grid of 3949 x 13 = 51,337 pixels, median of 5 runs after one warm-up run, MATLAB R2024b on a laptop.

| N | DAS (s) | DMAS (s) | DMAS / DAS | DMAS fast (s) | multiplications/pixel, DAS | DMAS N(N-1)/2 |
|---|---|---|---|---|---|---|
| 16 | 0.0020 | 0.051 | 25 | 0.0095 | 0 | 120 |
| 32 | 0.0039 | 0.217 | 56 | 0.022 | 0 | 496 |
| 64 | 0.0076 | 0.972 | 127 | 0.039 | 0 | 2016 |
| 128 | 0.0171 | 4.035 | 236 | 0.081 | 0 | 8128 |

- DAS only adds the N signals; its time grows about linearly with N (x8.5 from 16 to 128 channels).
- DMAS performs N(N-1)/2 multiplications and square roots per pixel; its time grows with the square of N
  (x79 from 16 to 128 channels, against x68 for N(N-1)/2). At 128 channels it is about 240 times slower than DAS;
  for the whole Phantom A image (3949 x 91 pixels) this is about 33 s against 0.15 s.
- Using the identity of Section 1.2, the same DMAS image is obtained in O(N): at 128 channels it is about 50 times faster
  than the pair-wise implementation and only about 5 times slower than DAS. The cost of DMAS is therefore mainly a
  property of the direct pair-wise formulation and not of the result itself.

---

## 4. Number of receive elements (`results_elements.mat`, Figs. `elements_sweep.png`, `elements_fwhm_per_depth.png`)

Phantom A was beamformed with 32, 64, 96 and 128 receive channels (nearest elements, f-number 1.5). Mean over the
five targets:

| N | FWHM DAS (mm) | FWHM DMAS (mm) | SLL DAS (dB) | SLL DMAS (dB) | pair dip DAS (dB) | pair dip DMAS (dB) | time DAS (s) | time DMAS (s) |
|---|---|---|---|---|---|---|---|---|
| 32 | 1.24 | 0.95 | -57.2 | -65.5 | -28.3 | -45.5 | 0.06 | 2.0 |
| 64 | 0.81 | 0.58 | -55.8 | -61.0 | -47.8 | -57.9 | 0.08 | 8.2 |
| 96 | 0.70 | 0.44 | -64.5 | -66.0 | -50.2 | -57.5 | 0.10 | 18.1 |
| 128 | 0.68 | 0.42 | -59.6 | -65.0 | -50.2 | -57.5 | 0.15 | 32.6 |

(Times: whole image, beamforming only, single run inside the sweep; see Section 3 for the repeated measurement.)

- Both methods improve with more channels, because the aperture becomes larger at depth (FWHM ~ lambda z / aperture).
  The effect is strongest at 50 mm (DAS 2.43 -> 0.75 mm, DMAS 1.64 -> 0.44 mm). At 10-20 mm the f-number already limits
  the aperture, so adding channels changes nothing there.
- DMAS is narrower than DAS for every N (by 23 % at 32 channels up to 38 % at 128) and has a lower mean sidelobe level for every N.
- DMAS with 64 channels (0.58 mm) is narrower than DAS with 128 channels (0.68 mm), and the lateral pair is better
  resolved with DMAS at 64 channels (-57.9 dB) than with DAS at 128 (-50.2 dB). In this sense DMAS can trade receive
  channels for image quality, at a higher computational cost.
- Above 96 channels the lateral pair and the 10-30 mm targets do not change, because the f-number aperture at 30 mm
  (20 mm) is smaller than 96 elements (28.8 mm).

---

## Reference
[1] G. Matrone, A. S. Savoia, G. Caliano, G. Magenes, "The Delay Multiply and Sum Beamforming Algorithm in Ultrasound
B-Mode Medical Imaging," IEEE Transactions on Medical Imaging, vol. 34, no. 4, pp. 940-949, 2015.
