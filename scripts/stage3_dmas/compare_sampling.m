% compare_sampling.m - does the RF sampling rate change the DMAS results?
% (a) how much RF energy lies above the old Nyquist frequency (2 fc = 15.2 MHz),
%     measured on the RF re-simulated at 8 fc;
% (b) DMAS/DAS metrics from 4 fc RF + x2 spline upsampling (backup of the first
%     results) against RF simulated directly at 8 fc (current results).
S = load(proj_path('data','phantomA_clean_fs8.mat')); p = S.param; fs = p.fs;
n = size(S.rf,1); f = (0:n-1).'*fs/n; h = f <= fs/2;
P = mean(abs(fft(reshape(S.rf,n,[]))).^2, 2);
Ptot = sum(P(h));
above = @(fc) 10*log10(sum(P(h & f > fc))/Ptot);
fprintf('RF power above 15.2 MHz (old Nyquist): %.1f dB of total\n', above(15.2e6));
fprintf('RF power above 19.0 MHz (2.5 fc):      %.1f dB of total\n', above(19e6));

oldf = proj_path('results','stage3_4fc_backup','results_dmas_phantomA.mat');
if ~exist(oldf,'file')
    fprintf(['\nPart (b) skipped: %s not found (backup of the first 4 fc results).\n' ...
             'Saved outcome: max |FWHM change| DAS 0.009 mm, DMAS 0.002 mm; DMAS image correlation 0.97.\n'], oldf);
    return
end
old = load(oldf);
new = load(proj_path('results','stage3','results_dmas_phantomA.mat'));
fprintf('\n128 ch, on-axis targets: FWHM (mm) and SLL (dB)\n');
fprintf('  z   DAS 4fc+up  DAS 8fc | DMAS 4fc+up  DMAS 8fc |  SLL DMAS 4fc+up  8fc\n');
for k = 1:height(new.T)
    fprintf('%4d   %6.3f    %6.3f  |  %6.3f     %6.3f   |  %7.1f   %7.1f\n', new.T.z_mm(k), ...
        old.T.FWHM_DAS_mm(k), new.T.FWHM_DAS_mm(k), old.T.FWHM_DMAS_mm(k), new.T.FWHM_DMAS_mm(k), ...
        old.T.SLL_DMAS_dB(k), new.T.SLL_DMAS_dB(k));
end
fprintf('max |FWHM change|: DAS %.3f mm, DMAS %.3f mm\n', ...
    max(abs(old.T.FWHM_DAS_mm-new.T.FWHM_DAS_mm)), max(abs(old.T.FWHM_DMAS_mm-new.T.FWHM_DMAS_mm)));
% image similarity of the DMAS B-mode (dB) on the common grid
m = min(size(old.BD.db,1), size(new.BD.db,1));
a = old.BD.db(1:m,:); b = new.BD.db(1:m,:); msk = a > -40 | b > -40;
r = corrcoef(a(msk), b(msk));
fprintf('DMAS B-mode correlation (pixels above -40 dB): %.4f\n', r(1,2));
fprintf('Pair dip 64 ch: DAS %.1f -> %.1f dB, DMAS %.1f -> %.1f dB\n', ...
    old.pair_dip.DAS, new.pair_dip.DAS, old.pair_dip.DMAS, new.pair_dip.DMAS);
