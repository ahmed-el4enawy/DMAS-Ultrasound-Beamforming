# Complete study guide: DMAS beamforming project (SBE 4120)

This guide is meant to make every team member understand the whole project before the individual
oral discussion. Read it in order. Every number below comes from the current result files
(`results/`), not from memory.

**Contents**
0. The story in one minute
1. Physics you must understand
2. Member 1: data (simulation)
3. Member 2: DAS, image chain and metrics
4. Member 3: DMAS
5. Is it correct? (correctness review)
6. The proposals: what changed between versions
7. Member 4: contrast and noise (open)
8. Member 5: depth, TGC and integration (open)
9. The website (demo)
10. Expected discussion questions and answers
11. Numbers card (memorize it)
12. Glossary

---

## 0. The story in one minute

- An ultrasound scanner sends a pulse into the body, and every element of the probe (128 here)
  receives its own echo.
- **Beamforming** is how these 128 signals are combined into one point of the image.
- The standard method, **DAS (Delay And Sum)**, delays every channel by the right amount and adds them.
  Its problem: echoes from other directions and noise also enter the sum. The result is a wide main
  lobe, high sidelobes and a blurred image.
- The new method, **DMAS (Delay Multiply And Sum)**, from Matrone et al. 2015: instead of adding the
  channels, it multiplies every pair and sums the products. The product of two signals is large only
  when the two are **similar (coherent)**, which is the case for the echo from the point we are
  looking at. Echoes from other directions and noise are not similar, so their products cancel out.
- **Project goal**: build a complete simulation in MATLAB (with the MUST toolbox) and measure, with
  numbers, how much better DMAS is than DAS and at what computational cost.
- **Work split**:
  - Member 1: data
  - Member 2: DAS and the baseline
  - Member 3: DMAS and the comparison
  - Member 4: contrast and noise
  - Member 5: depth, TGC and final integration

```
Phantom (points + cysts)  ->  SIMUS: RF per channel  ->  Delays (dynamic focusing)
        ->  DAS  or  DMAS + band-pass  ->  Envelope (Hilbert) + log  ->  image + metrics
```

---

## 1. Physics you must understand

### 1.1 Basic probe numbers (L11-5v from MUST)
| Quantity | Value | Why it matters |
|---|---|---|
| Number of elements | 128 | number of channels |
| Pitch (element spacing) | 0.3 mm | total array width 38.4 mm |
| Centre frequency f₀ | 7.6 MHz | λ = c/f₀ = 1540/7.6e6 = **0.203 mm** |
| Bandwidth | 77% | the signal spans roughly 4.7 to 10.5 MHz |
| Speed of sound c | 1540 m/s | constant in the simulation and in the delays |

### 1.2 Focused transmit and scan lines
- In each transmit, **32 elements** around the scan line are fired, focused at **30 mm**.
- There are **91 scan lines** from -13.5 to +13.5 mm, 0.3 mm apart (one pitch).
- So the image is built **line by line**: each transmit gives one column of the image.
- Transmit F-number = 30/(32 × 0.3) = 3.1. The transmit beam is narrowest at 30 mm and widens above
  and below it. That is why our best FWHM is at 30 mm.

### 1.3 RF data
- Each transmit records 128 signals, one per element. The final array is
  **samples × channels × lines**:
  - 4f₀: 2206 × 128 × 91
  - 8f₀: 4412 × 128 × 91
- Sampling: the original RF was 4f₀ = 30.4 MHz; the final version is **8f₀ = 60.8 MHz**
  (details in 4.4).

### 1.4 Round-trip delay (the most important equation)
To form a pixel at depth z on the scan line, the signal makes two trips:
- **Transmit trip**: the wavefront reaches depth z at `t_tx(z) = (d_max + z - z_f)/c + t_off`.
  - `d_max` is the distance from the farthest active element to the focus.
  - The transmit delays are set so the whole wave reaches the focus together at time `d_max/c`.
  - Before the focus the wave has not arrived yet (`z - z_f` negative); after the focus it has
    passed (`z - z_f` positive). This is exactly the **virtual source model**, and it is exact on
    the axis of the line.
  - The difference `(d_max - z_f)/c` = **0.23 µs**; this is the "constant offset" in the proposal.
  - `t_off` is measured by the test and is practically zero (0.0002 µs at 8f₀).
- **Receive trip to element i**: `sqrt((x - x_i)² + z²)/c`.
- Total: `τ_i(z) = t_tx(z) + sqrt((x - x_i)² + z²)/c`, then the RF is interpolated at that time
  (spline).

### 1.5 Dynamic receive focusing and dynamic aperture
- **Dynamic focusing**: the delays are recomputed for every depth, so the receive is focused at
  every pixel.
- **Dynamic (expanding) aperture**: the active aperture width grows with depth so that the
  F-number stays constant, F = z/D = **1.5**.
  - At 10 mm: D = 6.7 mm (about 22 elements)
  - At 30 mm: D = 20 mm (about 67 elements)
  - At 50 mm: D = 33 mm (about 111 elements)
- Why? So the lateral resolution (∝ λz/D) stays roughly constant with depth.

### 1.6 Apodization (Hann)
- Each element gets a weight `w = 0.5(1 + cos(π·dx/half))`: highest in the middle, falling to zero
  at the aperture edge.
- Hann strongly reduces sidelobes but widens the main lobe. This is a well-known trade-off.

### 1.7 From RF to image (image chain)
1. **Envelope**: `|hilbert(rf)|`, removes the carrier and keeps the amplitude.
2. **Normalize**: divide by the image maximum.
3. **Log compression**: `20·log10`.
4. **Clipping**: everything below -60 dB is cut (dynamic range = 60 dB).

⚠️ **All metrics are computed on the linear envelope, before the log.**

---

## 2. Member 1: data (simulation)

### Files
| File | What it does |
|---|---|
| `src/simulation/make_param.m` | all parameters in one struct: probe, `fs = 4f₀`, focus 30 mm, `Ntx = 32`, 91 lines, `maxlat = 10 mm`, timing model |
| `src/simulation/make_phantoms.m` | Phantom A (points) and Phantom B (speckle and cysts) |
| `src/simulation/generate_rf.m` | calls MUST `simus` once per line and keeps every channel separate |
| `src/simulation/add_noise.m` | adds white Gaussian noise with SNR relative to the **peak RF value**, fixed seed |
| `scripts/stage1_data/make_datasets.m` | builds the data: clean and SNR 30, 20, 10 for both phantoms |
| `tests/test_arrival_time.m` | checks that the echo arrives at 2z/c and measures `t_off` |
| `tests/test_metrics.m` | tests the metrics on synthetic data with known answers |

### Phantoms
- **Phantom A (resolution)**:
  - 5 on-axis points at 10, 20, 30, 40 and 50 mm.
  - A lateral pair at x = 8 and 10 mm, depth 30 mm, 2 mm apart.
- **Phantom B (contrast)**:
  - 107,239 random scatterers with Gaussian reflectivity (`randn`).
  - The density gives about 10 scatterers per resolution cell, i.e. **fully developed speckle**.
  - Two anechoic cysts (reflectivity = 0 inside):
    - Cyst 1: radius 2 mm at (x = -5, z = 25 mm)
    - Cyst 2: radius 3 mm at (x = +5, z = 40 mm)
  - 3,164 scatterers lie inside the cysts.

### How the simulation works
- For each of the 91 lines:
  - select the 32 elements around the line;
  - compute the transmit delays that focus at 30 mm;
  - call `simus`, which computes the echo of every scatterer at each of the 128 elements.
- **Speed-up**: only scatterers within ±10 mm of the line are simulated, because the transmit is
  focused and farther scatterers contribute negligibly.
- Phantom B took about 3 hours at 8f₀.

### Checks that passed
1. **Arrival time**: the echo of a point at 10 to 50 mm arrives at 2z/c, error below one sample.
2. **Empty cysts**: the scatterer map confirms zero reflectivity inside the cysts
   (`figures/stage1/phantomB_map.png`).
3. **Metrics**: the FWHM of a Gaussian of known width is correct, and a sidelobe placed at -20 dB
   is measured at -20 dB.

### Points you must know
- **Noise** is scaled to the **peak RF value of the whole dataset** and added to every channel
  separately (before beamforming, like a real scanner).
  - So in Phantom A the SNR is relative to a strong point echo, and in Phantom B relative to
    speckle. The same number means something slightly different in the two phantoms.
  - Seed = 100 + SNR, so anyone can rebuild the same data (`make_noisy_fs8` reproduces the files
    bit for bit).
- **No attenuation**. Any change of brightness with depth comes from focusing only.

---

## 3. Member 2: DAS, image chain and metrics

### Files
| File | What it does |
|---|---|
| `src/beamforming/delay_channels.m` | computes `D` (delayed signals) and `W` (weights), both of size **depth × lines × channels** |
| `src/beamforming/das_beamform.m` | `sum(D.*W, 3) ./ sum(W, 3)` |
| `src/beamforming/make_bmode.m` | Hilbert envelope, normalize, log, clip at 60 dB |
| `src/metrics/*.m` | `fwhm`, `sidelobe_level`, `noise_floor`, `lateral_profile` (written by Member 1) |
| `scripts/stage2_das/run_stage2.m` | baseline images and table |

### DAS equation
`y_DAS = Σ w_i·s_i(τ_i) / Σ w_i`

Dividing by `Σw` keeps the brightness constant when the number of active elements changes with
depth.

### Metrics (on the lateral profile at the depth of the target peak)
- **FWHM**: main-lobe width at half amplitude (-6 dB), linear interpolation. Smaller is better.
- **SLL**: highest local peak outside the main lobe, within ±6 mm. Lower is better.
- **Noise floor**: median of the profile farther than 3 mm from the target.
- **Pair dip**: depth of the valley between the points at 8 and 10 mm, relative to the weaker
  peak. Lower means better separated.

### Baseline results (4f₀, 128 ch, Hann, F 1.5)
| z (mm) | Target peak (mm) | FWHM (mm) |
|---|---|---|
| 10 | 10.015 | 0.71 |
| 20 | 19.995 | 0.77 |
| 30 | 30.025 | **0.51** (at the focus) |
| 40 | 40.005 | 0.65 |
| 50 | 50.010 | 0.75 |

- Depth error ≤ 0.025 mm, which is one sample.
- Pair dip = -52.2 dB, so the pair is resolved.
- The noise floor on clean data (-90 to -150 dB) is meaningless numerical residue. It becomes
  meaningful in the noise sweep.

### Is FWHM = 0.51 mm plausible? (quick estimate for the discussion)
- **Receive** (Hann, F 1.5): Hann main-lobe width at -6 dB ≈ 2·λ·F = 2 × 0.203 × 1.5 ≈ **0.61 mm**.
- **Transmit** (rect, 32 elements, F 3.1): ≈ 1.21·λ·F = 1.21 × 0.203 × 3.1 ≈ **0.77 mm**.
- **Two-way** = product of the two: ≈ 1/√(1/0.61² + 1/0.77²) ≈ **0.48 mm**.
- Measured 0.51 mm, very close to theory ✅.

---

## 4. Member 3: DMAS

### Files
| File | What it does |
|---|---|
| `src/beamforming/dmas_beamform.m` | DMAS two ways: `'pairs'` (O(N²)) and `'fast'` (O(N)), same output |
| `src/beamforming/dmas_filter.m` | Butterworth band-pass 0.5 to 2.5 f₀, zero-phase (`filtfilt`) |
| `src/beamforming/dmas_slow.m` | three plain loops, to verify the fast version |
| `src/beamforming/select_channels.m` | keeps the N elements nearest each line and recomputes the Hann weights |
| `src/beamforming/beamform_phantom.m` | DAS and DMAS of a whole phantom for several N, in blocks of 13 lines for memory |
| `src/metrics/width_at.m` | main-lobe width at any level (-6, -20, -40 dB) |
| `src/metrics/sidelobe_level_ml.m` | more robust SLL when the main-lobe top has a small dip |
| `scripts/stage3_dmas/run_stage3.m` | spectrum, images, 64-ch table, sweep, Phantom B |
| `scripts/stage3_dmas/time_dmas_vs_das.m` | timing (median of 5 runs) |
| `scripts/stage3_dmas/compare_sampling.m` | evidence that 4f₀ and 8f₀ give the same result |
| `scripts/stage1_data/make_datasets_fs8.m`, `make_noisy_fs8.m` | the 8f₀ data |
| `tests/test_dmas.m` | 5 tests |

### 4.1 DMAS equation
`ŝ_i = w_i·s_i(τ_i)` (apodization applied to each channel)

`y_DMAS = Σ_{i<j} sign(ŝ_i ŝ_j)·√|ŝ_i ŝ_j|  /  Σ_{i<j} √(w_i w_j)`

- **Why multiply?** The product of two signals is large and positive only when both are **in
  phase**, which is the echo from the focus. Incoherent signals (other directions, noise) give
  products that are sometimes positive and sometimes negative, so the sum cancels. DMAS therefore
  measures **spatial coherence**.
- **Why the signed square root?** The product has units of "signal²"; the root brings it back to
  signal units. This prevents the dynamic range from doubling, and the sign keeps the phase.
- **Why only i<j?** To remove the product of a channel with itself (`ŝ_i·ŝ_i = |ŝ_i|`), which is
  always positive and measures energy, not coherence.
- **Why divide by `Σ√(w_i w_j)`?** It is the DMAS counterpart of the DAS division by `Σw`, so the
  brightness does not change with the number of elements. This is our choice; the original paper
  did not do it.

### 4.2 The key idea for the discussion: DMAS ≈ "squared" DAS
With `a_i = sign(ŝ_i)·√|ŝ_i|`:

`Σ_{i<j} a_i a_j = ½[(Σ a_i)² − Σ a_i²]`

- The first term `(Σa_i)²` is the **square of a DAS** of root-compressed signals. The second term
  removes the self energy.
- **Why this matters:**
  1. **Efficiency**: `2N` multiplications instead of `N(N−1)/2`, with exactly the same image
     (difference 2×10⁻¹⁵). This is `'fast'`.
  2. **Sidelobes**: squaring roughly squares the beam pattern. A sidelobe at -20 dB becomes about
     -40 dB, and the main lobe narrows.
  3. **Spectrum**: squaring a signal at f₀ produces DC and a component at **2f₀**, because
     `cos²ωt = ½ + ½cos2ωt`. Hence the band-pass filter.
  4. **Second interpretation (co-array)**: pairwise multiplication makes the effective aperture the
     autocorrelation of the real aperture. It is twice as wide, so the main lobe is narrower.

### 4.3 The band-pass filter (F-DMAS)
- The DMAS output before filtering peaks at **0 Hz (DC)** and has a second band around **2f₀**.
- The filter removes the DC and keeps the 2f₀ band (peak after filtering 14.49 MHz). The paper
  calls this version **F-DMAS**.
- **Band**: 0.5 to 2.5 f₀ = 3.8 to 19 MHz, the same ratios as the paper (6 to 30 MHz with a 12 MHz
  pulse). In their experiments they used 8 to 25 MHz.
- **Zero-phase (`filtfilt`)**: the filter runs forward and backward, so there is no phase shift and
  the targets do not move in depth. Verified: peaks at the same place (±0.025 mm).
- ⚠️ **Detail you must know**: `butter(4, …, 'bandpass')` in MATLAB gives a band-pass filter of
  **order 8** (the prototype is order 4 and band-pass doubles it). Because `filtfilt` applies it
  twice, the attenuation in dB doubles too. The most accurate wording is "4th-order Butterworth
  prototype, applied forward–backward".
- Implemented with second-order sections (`zp2sos`) for numerical stability.

### 4.4 The sampling problem (reviewer comment 3)
- DMAS produces content up to about 2.5f₀ = 19 MHz, so Nyquist must be higher: fs > 5f₀.
- The original data were 4f₀ = 30.4 MHz, with Nyquist only 15.2 MHz = 2f₀. So 2f₀ sat exactly on
  the Nyquist limit ❌.
- **First fix**: ×2 upsampling with spline interpolation. The reviewer said this is not a fix at
  the source.
- **Final fix**: re-simulate in MUST at **fs = 8f₀ = 60.8 MHz** (`make_datasets_fs8`), same seed
  and settings.
- **Evidence** (`compare_sampling`):
  - RF energy above 15.2 MHz is **98 dB** below the total. The RF itself has nothing above 2f₀.
  - FWHM changed by ≤ 0.009 mm (DAS) and ≤ 0.002 mm (DMAS).
  - Correlation between the old and new DMAS images = 0.97.
- **Conclusion**: the old results were correct, because the problem was in the DMAS **output**,
  not in the RF. But now everything is computed on real simulated samples, with no upsampling.

### 4.5 What "N channels" means (`select_channels`)
- It means the N elements nearest the scan line, with the F-number still applied inside them.
- Active half-aperture = `min(z/(2F), N·pitch/2)`.
- With 64 ch, the F-number sets the aperture down to z = 2 × 1.5 × 9.6 = **28.8 mm**. Deeper, the 64
  channels set it, so results at 40 and 50 mm get worse.
- With 128 ch we get exactly Member 2's weights (checked in test 3).

### 4.6 Width metrics instead of SLL (important decision)
- On clean 8f₀ data, the DAS SLL came out as -104 and -117 dB, and even -Inf.
- Reason: the DAS skirt falls smoothly with no clear side peak, so a "highest local peak" metric
  finds nothing stable to measure and changes strongly with the grid.
- **Fix**: measure the main-lobe width at **-20 and -40 dB** (`width_at`), as the paper does in
  Table II. This metric is stable and captures the skirt and the near sidelobes together.

### 4.7 Final results (8f₀, clean Phantom A)
**At 128 channels:**
| z (mm) | FWHM DAS | FWHM DMAS | Change |
|---|---|---|---|
| 10 | 0.70 | 0.42 | −40% |
| 20 | 0.78 | 0.44 | −43% |
| 30 | 0.51 | 0.37 | −28% |
| 40 | 0.65 | 0.42 | −36% |
| 50 | 0.74 | 0.43 | −42% |
| **Mean** | **0.68** | **0.42** | **−38%** |

- Width at -20 dB: 1.24 → 0.98 mm (−21%).
- Width at -40 dB: 1.74 → 1.18 mm (−32%).

**At 64 channels:**
- Mean FWHM 0.81 → 0.57 mm (−29%).
- At 40 mm only −13%, because the aperture is limited.

**Pair dip** (lower is better):
| N | DAS | DMAS | Gain |
|---|---|---|---|
| 32 | −28.3 | −45.4 | 17 dB |
| 64 | −48.4 | −57.5 | 9 dB |
| 128 | −50.9 | −57.0 | 6 dB |

**Elements sweep** (mean FWHM, mm):
| N | DAS | DMAS |
|---|---|---|
| 32 | 1.24 | 0.95 |
| 64 | 0.81 | 0.57 |
| 96 | 0.70 | 0.44 |
| 128 | 0.68 | 0.42 |

- **DMAS with 64 channels (0.57 mm) is narrower than DAS with 128 (0.68 mm).**
- 96 and 128 give almost the same results at shallow and mid depths, because at 30 mm the aperture
  set by the F-number (20 mm) is already smaller than 96 elements (28.8 mm).

**Timing** (grid of 3949 × 13 = 51,337 pixels, median of 5 runs, delays excluded):
| N | DAS (s) | DMAS pairs (s) | DMAS fast (s) | pairs/DAS | fast/DAS |
|---|---|---|---|---|---|
| 16 | 0.0021 | 0.064 | 0.013 | 31× | 6× |
| 32 | 0.0059 | 0.289 | 0.024 | 49× | 4× |
| 64 | 0.0115 | 1.232 | 0.054 | 107× | 5× |
| 128 | 0.0243 | 5.04 | 0.120 | **207×** | **4.9×** |

- Whole image at 128 ch: DAS 0.19 s, DMAS 41.6 s.
- Conclusion: the large cost comes from the **pairwise formulation**, not from the method itself.
  The O(N) version gives the same image and is only 5 times slower than DAS.

**Comparison with the paper** (Hann vs rect):
- The paper found a small gain at -6 dB and a large gain at -20 and -40 dB.
- With Hann we found a large gain at -6 dB (−38%).
- With rect, as in the paper: −18% at -6 dB and −47% at -20 dB, i.e. **the same pattern as the
  paper**.
- Explanation: Hann widens the DAS main lobe much more than the DMAS one. So the improvement is real
  at every level, but its size depends on the apodization and on the level where it is measured.

### 4.8 Member 3 tests (all PASS)
- (0) Size of `D` = depth × lines × channels.
- (1) Random data: `slow` = `pairs` = `fast`, difference about 10⁻¹⁶.
- (2) Real Phantom A data: difference 1.6×10⁻¹⁵.
- (3) `select_channels` with 128 reproduces Member 2's weights exactly; with 64 the aperture is
  symmetric on the centre line.
- (4) `sidelobe_level_ml` fixes the case of a split main-lobe top.

---

## 5. Is it correct? (correctness review)

### ✅ What I verified myself (run on 2026-12-06)
1. `test_metrics` and `test_dmas` run on MATLAB R2024b, all PASS.
2. After moving the files into the new structure, I re-ran `run_stage2` and `run_stage3` from an
   unrelated folder (`C:\`) to check the paths.
   - All tables and images matched the saved ones (difference ≤ 10⁻¹⁶).
   - The only exception is the clean-data noise floor (about −150 dB, numerical residue), which
     moved by 0.1 dB.
   - I restored the original result files so the timing numbers stay as in the proposal.
   - Numbers printed during the run:
     - DAS spectrum peak = **5.70 MHz**.
     - DMAS peak after filtering = **14.49 MHz** (close to 2f₀ = 15.2).
     - DMAS DC level drops from 0 to −311 dB after the filter.
     - Energy above 15.2 MHz = **−97.8 dB**.
3. **Equations**:
   - The delay is the virtual source model on the line axis, which is exact.
   - DAS is normalized correctly.
   - DMAS matches Matrone's equation.
   - The O(N) identity is mathematically correct.
   - The DMAS normalization = `((Σ√w)² − Σw)/2` = `Σ_{i<j}√(w_i w_j)`, which is correct.
4. The DAS FWHM at the focus (0.51) is close to the theoretical estimate (0.48).
5. DMAS peaks are at the same depth as DAS peaks, so the zero-phase filter works.

### ⚠️ Not wrong, but you must know them and say them precisely
| Point | Clarification |
|---|---|
| "4th-order Butterworth" | that is the prototype order. The actual band-pass is order 8 and is applied twice (`filtfilt`) |
| Lateral sampling = 0.3 mm | the DMAS main lobe (about 0.4 mm) is measured on only 2 to 3 points, so the **ratio** (−38%) is more reliable than the absolute value |
| SNR | relative to the peak RF value, not a physical receiver noise. Its meaning differs between Phantom A and Phantom B |
| Edge lines | at the edges the aperture is cut by the array edge, so it is not symmetric. Metrics were measured on the axis (x = 0), so no problem |
| Hann instead of rect | deliberate, so DAS and DMAS use the same aperture. The paper used no apodization, and we showed both cases |
| Definition of "N channels" | our definition (nearest N elements). The team must agree on it, because the 64-ch results depend on it |
| Timing | depends on the machine, so we compare **ratios**, not seconds |
| `compare_sampling` part (b) | needs the folder `results/stage3_4fc_backup`, which is not on this account. The script now prints the saved numbers instead of stopping with an error |
| Different numbers across proposal versions | e.g. 240× in one version, 207× in another. **The numbers in the tables above are final (8f₀)** |

### ❌ Things that were wrong and were already fixed (in case you are asked)
- **"DAS spectrum peaks at f₀"**: correct is **5.7 MHz**, below f₀ = 7.6 MHz. This comes from the
  two-way pulse shape in SIMUS and the wide probe band (77%).
- **SLL**: dropped as the main metric and replaced with W20 and W40 (reason in 4.6).
- **Upsampling**: replaced by re-simulation at 8f₀.

---

## 6. The proposals: what changed

The versions are in `docs/proposals/`:

| Version | File | Content |
|---|---|---|
| v1 (12 pages) | `proposal_v1_first_full.pdf` | first full proposal: theory, pipeline, results of Members 1, 2 and 3. On 4f₀ + upsampling, SLL as a metric, "240×", and a "Conclusion" |
| v2 (17 pages) | `proposal_v2_with_assumptions.pdf` | added Tools and Parameters tables, an Assumptions section, Section 7.3 comparing with the paper (Hann vs rect), a remaining-work table with expectations, and "Summary and Outlook" |
| v3 final (15 pages) | `proposal/main.pdf` (on the old account, **not here**) | answers the reviewer's comments: (1) Assumptions, (2) **Research Hypothesis H1 to H4** + null hypothesis, (3) re-simulation at 8f₀ with all numbers redone. Also W20 and W40 instead of SLL |

**The hypotheses (H1 to H4), memorize them:**
- **H1**: DMAS gives a narrower main lobe than DAS ✅ (confirmed).
- **H2**: DMAS gives lower sidelobes and skirt ✅ (W20, W40 and the dip).
- **H3**: DMAS improves the contrast ratio of the cysts ⏳ (Member 4). **We do not assume the CNR
  improves**, because the paper found the CNR decreases (1.3 vs 1.8) as the speckle variance grows.
- **H4**: DMAS cost grows with N² ✅.
- **Null hypothesis**: no difference between DAS and DMAS in the metrics.

📌 **To do**: copy the final `main.tex` and `main.pdf` from the old account into `docs/proposals/`,
so the official version is here too.

---

## 7. Member 4: contrast and noise (open)

**Goal**: answer H3 and see how DMAS behaves with noise.

### Tasks
1. **`make_roi.m`**: masks on the image (in mm):
   - **Inside the cyst**: a circle of radius 0.8r, to stay away from the blurred edges.
   - **Background**: two regions at the **same depth** left and right of the cyst (e.g. from 1.5r to
     3.5r from the centre), with about the same area.
     - Why the same depth? DMAS darkens away from the focus, so a background from another depth
       would make the comparison wrong.
   - ⚠️ Cyst 2 is at x = +5 mm, so its right background would reach 15.5 mm, outside the image
     (which ends at 13.5 mm). Use more of the left side, or a smaller region.
2. **On the linear envelope** (`B.env`):
   - `CNR = |μ_b − μ_c| / sqrt(σ_b² + σ_c²)`
   - `CR = 20·log10(μ_c/μ_b)`
3. **Speckle statistics** of the background: mean, variance, histogram and **μ/σ**.
   - For DAS on fully developed speckle, μ/σ should be about **1.91** (Rayleigh). This is an
     excellent check that the phantom is right.
   - DMAS will give a lower μ/σ, i.e. higher speckle variance, which explains why the CNR may drop.
4. **Noise sweep**: clean, SNR 30, 20 and 10:
   - Phantom B: CNR and CR.
   - Phantom A: FWHM, W20 and `noise_floor`.
   - A grid figure: two rows (DAS and DMAS) by four columns (SNR levels).
5. Save to `results/stage4` and `figures/stage4`.

### Starter code
```matlab
setup_project
R = load(proj_path('results','stage3','results_dmas_phantomB.mat'));   % R.BB (DAS), R.BBD (DMAS)
C = load(proj_path('data','targets_cysts.mat'));
[X,Z] = meshgrid(R.BB.x_mm, R.BB.z_mm);
cy = C.cysts(1); cx = cy.cx*1e3; cz = cy.cz*1e3; r = cy.r*1e3;
in = (X-cx).^2 + (Z-cz).^2 <= (0.8*r)^2;
bg = abs(Z-cz) <= 0.8*r & abs(X-cx) >= 1.5*r & abs(X-cx) <= 3.5*r & abs(X) <= 13;
for B = {R.BB, R.BBD}
    e = B{1}.env; mc = mean(e(in)); mb = mean(e(bg));
    CNR = abs(mb-mc)/sqrt(var(e(in))+var(e(bg))); CR = 20*log10(mc/mb);
    fprintf('CNR %.2f  CR %.1f dB  speckle mu/sigma %.2f\n', CNR, CR, mb/std(e(bg)));
end
```
**Noisy data**: run `make_noisy_fs8` first, then `beamform_phantom` on `phantomB_snr20_fs8.mat`,
and so on.

### Expected (from the paper)
- DMAS CR is better and the cyst is darker inside. Paper: −60.9 vs −44.4 dB.
- CNR may decrease. Paper: 1.3 vs 1.8.
- With noise everything degrades, but DMAS should keep its advantage, because noise is not coherent
  across channels. A pre-filter on the RF may be needed, as in the paper.

---

## 8. Member 5: depth, TGC and integration (open)

**Goal**: DMAS darkens away from the focus (visible at the top and bottom of the Phantom B image).
We want to measure this, compensate it with TGC, and then put the whole project together.

### Tasks
1. **Amplitude vs depth**: measure the envelope peak of the 5 points, before the global normalization
   or with the same normalization, for DAS and DMAS. Also measure the mean speckle brightness per
   depth in Phantom B.
2. **TGC curve** g(z):
   - fit the speckle brightness vs depth (smooth polynomial or spline in dB), then
     `g(z) = 1/fit(z)`;
   - multiply the envelope by it before the log;
   - check on the Phantom A points that the peaks are equal within **1 dB**.
3. **Depth study**: metrics vs depth, with and without TGC.
4. **`run_all.m`** in the root: `setup_project`, tests, `run_stage2`, `run_stage3`,
   `time_dmas_vs_das`, stage 4, stage 5, `make_report_figures`.
5. Final report, abstract and conclusion.

### A subtle point the whole team must understand
**TGC multiplies each row (depth) by a constant, so it does not change the FWHM, W20, W40, or a CNR
measured at a single depth.** What changes is the look of the image (uniform brightness) and any
comparison between different depths. So the depth study with and without TGC will give **the same
widths**. This is expected, not a bug, and it must be stated explicitly in the report.

Also: **there is no attenuation in the simulation**. So TGC here does not compensate attenuation as
in a real scanner. It compensates the darkening caused by focusing (stronger in DMAS because it is a
"square"). The paper found DMAS peaks 1 to 3 dB lower than DAS.

---

## 9. The website (demo)

### The problem
The code is MATLAB, and a browser cannot run MATLAB.

### Options
| Option | Idea | Pros | Cons |
|---|---|---|---|
| **A. MATLAB Web App Server / App Designer** | build an app in MATLAB and run it on a server | same code | needs a Web App Server licence and a server running during the discussion; hard and costly |
| **B. Python backend** | port the pipeline to Python (NumPy/SciPy) and run a server (Streamlit or FastAPI) | full images live | two code bases that must be checked to give the same numbers; needs a server |
| **C. Static site (HTML/JS) + data exported from MATLAB** ⭐ | MATLAB computes and exports everything as PNG and JSON, the browser displays it; a small part is computed live in JavaScript | no server, works offline on the laptop, free on GitHub Pages, **numbers are exactly the report numbers** | the live part must be limited to a small region (crop) |

### Recommendation: C, in two parts
**1) Interactive gallery (from MATLAB results):**
- A script `scripts/report/export_web_data.m` that produces:
  - B-mode PNGs for every combination: phantom (A or B) × SNR (clean, 30, 20, 10) × N (32, 64, 96,
    128) × method (DAS or DMAS). That is 64 images of about 50 KB each.
  - JSON files with the metrics and lateral profiles.
- On the site: sliders and buttons that switch the image instantly, interactive plots (Plotly) for
  the profiles, and tables.

**2) Playground (real computation in the browser):**
- MATLAB exports `D`, the delayed signals, for a small region, e.g. around the 30 mm point and the
  pair: about 31 lines × 128 ch × 1000 samples as int16, about 8 MB.
- **Key idea**: `D` does not depend on the F-number, the apodization or N. Those only affect the
  weights `W`, which have a simple formula. So JavaScript can change **F-number, apodization, N,
  DAS or DMAS (pairs or fast), the filter and the dynamic range** live, and show the image, the
  profile and the FWHM instantly.
- JavaScript does: the weights, DAS or DMAS, the band-pass (coefficients exported from MATLAB),
  Hilbert via FFT, and the log.
- **Test**: compare the JS output with MATLAB on the same region; the difference must be below
  10⁻⁶. Then we can tell the examiner the computation is verified.

**Suggested pages:**
1. **Home**: the problem, the pipeline (animation), the team.
2. **How it works**: for one pixel, show the 128 delayed signals at the focus (aligned) and
   off-axis (not aligned), and the pair products. This explains DMAS in 10 seconds.
3. **Playground**: the live computation.
4. **Results**: all tables and figures (Members 1 to 5), updated when Members 4 and 5 finish.
5. **References**.

**Implementation steps:**
1. `export_web_data.m` in MATLAB.
2. The site: plain HTML, CSS and JS, or Vite. No heavy framework.
3. Test JS against MATLAB.
4. Deploy on GitHub Pages and keep an offline copy on the laptop for the discussion.

---

## 10. Expected discussion questions and answers

**General**
1. **DAS vs DMAS in one sentence?** DAS adds the channels after the delay. DMAS multiplies every pair
   and sums, so it measures the coherence between channels and suppresses incoherent signals.
2. **Why does DMAS give a narrower main lobe?** Because it is roughly a squared DAS, and squaring
   narrows the beam pattern. Also, the effective co-array is twice as wide.
3. **Why is a band-pass needed after DMAS?** Multiplying two signals at f₀ produces DC and a
   component at 2f₀. We keep 2f₀ and remove the DC.
4. **Why the signed square root?** To bring the units back to signal units and keep the dynamic
   range and the sign.
5. **Why not multiply a channel with itself?** Its product is always positive, so it does not
   measure coherence; it is just energy that adds a background.
6. **Cost?** Pairwise products: N(N−1)/2 = 8128 per pixel at 128 ch. The identity reduces it to
   about 2N with the same image.

**Data**
7. **Why 8f₀?** DMAS produces up to 2.5f₀, and Nyquist must be higher: fs > 5f₀.
8. **So were the old results wrong?** No. RF energy above 15.2 MHz is 98 dB down, and FWHM changed by
   ≤ 0.009 mm.
9. **How did you verify the simulation?** Arrival time = 2z/c (within one sample), empty cysts, and
   metrics tested on a known Gaussian.
10. **Why only scatterers within ±10 mm?** The transmit is focused, so the beam barely reaches
    farther scatterers. This saves a lot of time.
11. **Where is the noise added?** On the RF of each channel before beamforming, white Gaussian,
    relative to the peak RF value, fixed seed.

**Beamforming**
12. **Dynamic focusing?** The delays are recomputed for every depth.
13. **Dynamic aperture?** The aperture grows with depth so that F = z/D = 1.5 stays constant.
14. **Why Hann?** It reduces sidelobes. We applied it to both methods so the comparison is fair.
15. **Why is FWHM best at 30 mm?** That is the transmit focus.
16. **Why divide by Σw?** So the brightness does not change with the number of active elements.

**Results**
17. **Why is your gain at -6 dB larger than the paper's?** Because of Hann. With rect we got −18% at
    -6 dB and −47% at -20 dB, the same pattern as the paper.
18. **Why did you drop the SLL?** It is unstable on clean data (−117 dB and −Inf). We used W20 and
    W40, as in Table II of the paper.
19. **Why are 96 and 128 so close?** The F-number sets the aperture down to mid depths, so the extra
    channels are not used.
20. **Most important result?** DMAS with 64 channels beats DAS with 128: FWHM 0.57 vs 0.68 mm, dip
    −57.5 vs −50.9 dB.
21. **Drawbacks of DMAS?** Higher computational cost (5 times slower even with O(N)), the image
    darkens away from the focus, the CNR may drop because speckle variance grows, and a higher
    sampling rate is needed.
22. **Why is the lateral sampling a problem?** Lines are 0.3 mm apart and the DMAS main lobe is about
    0.4 mm, so only 2 to 3 points. That is why the ratio is more reliable than the absolute value.

**Questions that may be asked about Members 4 and 5**
23. **Does TGC change the FWHM?** No, because it multiplies the whole row by a constant.
24. **Why must the background be at the same depth as the cyst?** Because DMAS brightness changes
    with depth.
25. **What does μ/σ = 1.91 mean?** It is the Rayleigh distribution of fully developed speckle; we use
    it to check that the phantom is right.

---

## 11. Numbers card (memorize it)
| Quantity | Number |
|---|---|
| λ | 0.203 mm (f₀ = 7.6 MHz, c = 1540) |
| Probe | L11-5v, 128 elements, pitch 0.3 mm |
| Transmit | 32 elements, focus 30 mm, 91 lines ±13.5 mm |
| RF | 8f₀ = 60.8 MHz, 4412 × 128 × 91 (Phantom A) |
| Receive | F 1.5, Hann |
| Phantom B | 107,239 scatterers; cysts r = 2 mm @ 25 mm and r = 3 mm @ 40 mm |
| FWHM 128 ch | DAS 0.68 → DMAS 0.42 mm (−38%, range −28 to −43%) |
| W20 / W40 | −21% / −32% |
| 64 ch | 0.81 → 0.57 mm (−29%) |
| Pair dip | 32 ch: −28 → −45 dB; 64 ch: −48 → −58 dB |
| Timing 128 ch | pairs 207× DAS, fast 4.9× DAS |
| Sampling | energy above 15.2 MHz = −98 dB; ΔFWHM ≤ 0.009 mm |
| Paper | CR −60.9 vs −44.4 dB; CNR 1.3 vs 1.8 |

## 12. Glossary
- **RF**: the raw signal including the carrier.
- **Envelope**: the amplitude only.
- **Apodization**: element weights.
- **Aperture**: the active elements.
- **F-number**: depth divided by aperture width.
- **Main lobe / Sidelobe**: the main peak / side peaks of the beam pattern.
- **Coherence**: how similar the signals are in phase.
- **Speckle**: granular pattern from the interference of many echoes.
- **Anechoic**: returns no echo.
- **CNR / CR**: Contrast-to-Noise Ratio / Contrast Ratio.
- **TGC**: Time Gain Compensation, gain that increases with depth.
- **Nyquist**: half the sampling frequency.
- **Zero-phase filter**: a filter with no delay, because it is applied forward and backward.
