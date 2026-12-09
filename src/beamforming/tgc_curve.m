function C = tgc_curve(B,tz,label,ref_mm)
% TGC_CURVE  Depth-gain (time gain compensation) curve of one beamformer.
%   C = tgc_curve(B,tz)               B: B-mode image of Phantom A (make_bmode), tz: target depths (mm)
%   C = tgc_curve(B,tz,label,ref_mm)  label: 'DAS' or 'DMAS'; ref_mm: reference depth (default 30 = focus)
%
% The peak envelope amplitude of each on-axis point target is measured, normalized to the target at
% the transmit focus, and inverted:  g(z) = 1 / amplitude(z).   One curve per method (DAS, DMAS).
% Apply it with make_bmode(...,tgc_gain) or read it with tgc_gain_at(C,z_mm), which interpolates
% smoothly (pchip, in dB) between the targets.
%
% Output struct C:
%   label, tz_mm, z_peak_mm, amp (linear, relative to the image max), amp_rel_dB (re the reference
%   target), ref_mm, gain_dB (= -amp_rel_dB), gain (linear), max_gain_dB
% Note: TGC here compensates the loss of amplitude away from the focus (the simulation has no
% attenuation), which is stronger for DMAS than for DAS (Matrone et al., 2015).
if nargin<3, label = ''; end
if nargin<4 || isempty(ref_mm), ref_mm = 30; end
tz = sort(tz(:));
if numel(tz) < 2 || any(diff(tz) <= 0)
    error('tgc_curve: need at least two different target depths.');
end
[amp,zpk] = peak_amplitude(B,tz);
if any(amp <= 0), error('tgc_curve: a target has zero amplitude, cannot invert.'); end
[~,ir] = min(abs(tz-ref_mm));
rel_dB = 20*log10(amp/amp(ir));
C = struct('label',label, 'tz_mm',tz, 'z_peak_mm',zpk, 'amp',amp, 'amp_rel_dB',rel_dB, ...
           'ref_mm',tz(ir), 'gain_dB',-rel_dB, 'gain',10.^(-rel_dB/20), 'max_gain_dB',max(-rel_dB));
end
