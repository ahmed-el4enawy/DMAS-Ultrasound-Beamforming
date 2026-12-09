function run_stage3()
% Stage 3 (Member 3): DMAS on Phantom A.
% Part 1: DMAS on RF sampled at 8 fc (no upsampling), band-pass filter, spectrum, DAS vs DMAS images (128 ch).
% Part 2: comparison table DAS vs DMAS at 64 receive channels.
% Part 3: number-of-elements sweep (32, 64, 96, 128) -> results_elements.mat
% Part 4: Phantom B images (DAS and DMAS, 128 ch) for Stage 4.
% Timing with 5 repeats is in time_dmas_vs_das.m.
fnum = 1.5; apod = 'hann'; dr = 60;          % same settings as the Stage 2 baseline
% RF simulated directly at 8*fc = 60.8 MHz (make_datasets_fs8), so no upsampling.
% To use the original 4*fc files instead: srcA/srcB = 'data/phantom?_clean.mat' and up = 2.
srcA = proj_path('data','phantomA_clean_fs8.mat'); srcB = proj_path('data','phantomB_clean_fs8.mat');
up   = 1;                                    % upsampling factor of the RF along depth
band = [0.5 2.5];                            % band-pass edges in multiples of fc
sll_halfwidth_mm = 6;                        % same sidelobe window as Stage 2
Ncmp = 64;                                   % channel count of the comparison table
Nsweep = [32 64 96 128];                     % channel counts of the elements sweep
tz   = [10 20 30 40 50];                     % on-axis targets (mm)

%% ---- Phantom A: beamform on a 60.8 MHz depth grid, all channel counts at once
S = load(srcA); param = S.param; c = param.c; fc = param.fc;
fs_img = up*param.fs;                        % 60.8 MHz -> Nyquist 30.4 MHz > 2.5 fc = 19 MHz
fprintf('RF data: %s, fs = %.1f MHz\n', srcA, param.fs/1e6);
dz = c/(2*fs_img); z = (5e-3:dz:55e-3).';    % one depth sample per RF sample
fprintf('Sampling: RF %.1f MHz, beamformed %.1f MHz, Nyquist %.1f MHz, filter up to %.1f MHz\n', ...
        param.fs/1e6, fs_img/1e6, fs_img/2e6, band(2)*fc/1e6);

tic; out = beamform_phantom(S, z, fnum, apod, Nsweep); t_bf = toc;
fprintf('Beamforming (%d x %d pixels, %s ch): %.1f s\n', numel(z), numel(param.xl), mat2str(Nsweep), t_bf);
k128 = find(Nsweep == 128); k64 = find(Nsweep == Ncmp);
das = out(k128).das; dmas_raw = out(k128).dmas;
dmas = dmas_filter(dmas_raw, fs_img, fc, band);

%% ==== PART 1 (128 channels) ====
%% ---- Spectrum along depth (averaged over scan lines)
nz = numel(z); f = (0:nz-1).'*fs_img/nz; h = f <= fs_img/2;
spec = @(x) mean(abs(fft(x)),2);             % magnitude spectrum of every line, averaged
sp = [spec(das) spec(dmas_raw) spec(dmas)];
sp = 20*log10(sp ./ max(sp));                % each curve normalized to its own max
fh = f(h & f>1e6);
[~,i1] = max(sp(h & f>1e6,1)); [~,i3] = max(sp(h & f>1e6,3));
fprintf('Spectrum peak: DAS %.2f MHz (fc = %.1f), filtered DMAS %.2f MHz (2fc = %.1f)\n', ...
        fh(i1)/1e6, fc/1e6, fh(i3)/1e6, 2*fc/1e6);
fprintf('DMAS DC level: %.1f dB before filter, %.1f dB after\n', sp(1,2), sp(1,3));

fig = figure('Position',[100 100 800 420]);
plot(f(h)/1e6, sp(h,1), f(h)/1e6, sp(h,2), f(h)/1e6, sp(h,3), 'LineWidth',1.2); hold on
xline(fc/1e6,'k:','f_c'); xline(2*fc/1e6,'k:','2f_c');
xline(band(1)*fc/1e6,'r--'); xline(band(2)*fc/1e6,'r--','filter band');
ylim([-60 2]); grid on; xlabel('Frequency (MHz)'); ylabel('Magnitude (dB)');
legend('DAS','DMAS before filter','DMAS after filter','Location','southwest');
title('Spectrum along depth, Phantom A');
exportgraphics(fig,out_path('figures','stage3','dmas_spectrum.png'),'Resolution',150);

%% ---- B-mode images (same make_bmode, same dynamic range)
BA = make_bmode(das, param.xl, z, dr);
BD = make_bmode(dmas, param.xl, z, dr);
plot_pair(BA, BD, dr, sprintf('Phantom A, 128 ch, f# %.1f, %d dB', fnum, dr), 'das_vs_dmas_phantomA.png');

%% ---- Quick metrics + lateral profiles at 128 channels
[mA,~] = point_metrics(BA, tz, sll_halfwidth_mm);
[mD,~] = point_metrics(BD, tz, sll_halfwidth_mm);
T = table(tz.', mA(:,2), mD(:,2), mA(:,5), mD(:,5), mA(:,6), mD(:,6), mA(:,3), mD(:,3), mA(:,1), mD(:,1), 'VariableNames', ...
    {'z_mm','FWHM_DAS_mm','FWHM_DMAS_mm','W20_DAS_mm','W20_DMAS_mm','W40_DAS_mm','W40_DMAS_mm', ...
     'SLL_DAS_dB','SLL_DMAS_dB','zpk_DAS_mm','zpk_DMAS_mm'});
disp(T);
plot_profiles(BA, BD, [10 30 50], '128 ch', 'lateral_profiles_phantomA.png');

% sanity check: DAS on the 60.8 MHz grid should match the Stage 2 baseline (4 fc grid)
B2 = load(proj_path('results','stage2','results_das_baseline.mat'),'T');
fprintf('DAS FWHM, 8 fc grid vs Stage 2 baseline (max diff): %.3f mm\n', ...
        max(abs(mA(:,2) - B2.T.FWHM_mm)));

%% ==== PART 2: comparison table at 64 channels ====
das64  = out(k64).das;
dmas64 = dmas_filter(out(k64).dmas, fs_img, fc, band);
BA64 = make_bmode(das64,  param.xl, z, dr);
BD64 = make_bmode(dmas64, param.xl, z, dr);
[a,dipA] = point_metrics(BA64, tz, sll_halfwidth_mm);
[d,dipD] = point_metrics(BD64, tz, sll_halfwidth_mm);
b = [B2.T.FWHM_mm B2.T.SLL_dB B2.T.NF_dB];             % Stage 2 baseline (128 ch, Stage 2 grid)
T64 = table(tz.', b(:,1), a(:,2), d(:,2), 100*(d(:,2)-a(:,2))./a(:,2), ...
                  b(:,2), a(:,3), d(:,3), d(:,3)-a(:,3), ...
                  b(:,3), a(:,4), d(:,4), d(:,4)-a(:,4), ...
                  a(:,5), d(:,5), 100*(d(:,5)-a(:,5))./a(:,5), ...
                  a(:,6), d(:,6), 100*(d(:,6)-a(:,6))./a(:,6), 'VariableNames', ...
    {'z_mm', 'FWHM_base','FWHM_DAS','FWHM_DMAS','FWHM_change_pct', ...
             'SLL_base','SLL_DAS','SLL_DMAS','SLL_change_dB', ...
             'NF_base','NF_DAS','NF_DMAS','NF_change_dB', ...
             'W20_DAS','W20_DMAS','W20_change_pct','W40_DAS','W40_DMAS','W40_change_pct'});
fprintf('\n=== Comparison table, Phantom A, %d receive channels (base = Stage 2 DAS, 128 ch) ===\n', Ncmp);
disp(T64);
fprintf('Lateral pair at 30 mm (dip between peaks, more negative = better resolved): DAS %.1f dB, DMAS %.1f dB\n', dipA, dipD);
writetable(T64, out_path('results','stage3','comparison_64ch.csv'));
plot_pair(BA64, BD64, dr, sprintf('Phantom A, %d ch, f# %.1f, %d dB', Ncmp, fnum, dr), 'das_vs_dmas_phantomA_64ch.png');
plot_profiles(BA64, BD64, [10 30 50], sprintf('%d ch',Ncmp), 'lateral_profiles_phantomA_64ch.png');

settings = struct('fnum',fnum,'apod',apod,'dr',dr,'up',up,'fs_img',fs_img,'band',band, ...
                  'band_Hz',band*fc,'sll_halfwidth_mm',sll_halfwidth_mm,'Ncmp',Ncmp, ...
                  'normalization','sum_{i<j} sqrt(w_i w_j)', ...
                  'channels','nearest Nch elements per line, half aperture min(z/(2 fnum), Nch*pitch/2)');
pair_dip = struct('DAS',dipA,'DMAS',dipD);
save(out_path('results','stage3','results_dmas_phantomA.mat'),'das','dmas_raw','dmas','z','BA','BD','T', ...
     'BA64','BD64','T64','pair_dip','settings');

%% ==== PART 3: number-of-elements sweep ====
% Arrays: target x channel count x method (1 = DAS, 2 = DMAS)
nN = numel(Nsweep); nT = numel(tz);
FWHM = zeros(nT,nN,2); SLL = FWHM; NF = FWHM; W20 = FWHM; W40 = FWHM; DIP = zeros(nN,2); TIME = zeros(nN,2);
for k = 1:nN
    Bd = make_bmode(out(k).das, param.xl, z, dr);
    Bm = make_bmode(dmas_filter(out(k).dmas, fs_img, fc, band), param.xl, z, dr);
    [a,DIP(k,1)] = point_metrics(Bd, tz, sll_halfwidth_mm);
    [d,DIP(k,2)] = point_metrics(Bm, tz, sll_halfwidth_mm);
    FWHM(:,k,1) = a(:,2); FWHM(:,k,2) = d(:,2);
    SLL(:,k,1)  = a(:,3); SLL(:,k,2)  = d(:,3);
    NF(:,k,1)   = a(:,4); NF(:,k,2)   = d(:,4);
    W20(:,k,1)  = a(:,5); W20(:,k,2)  = d(:,5);
    W40(:,k,1)  = a(:,6); W40(:,k,2)  = d(:,6);
    TIME(k,:)   = [out(k).t_das out(k).t_dmas];   % beamforming only, whole image
end
% long table: one row per (channels, target, method)
[tt,nn,mm] = ndgrid(tz, Nsweep, 1:2); meth = {'DAS';'DMAS'};
T_el = table(nn(:), tt(:), meth(mm(:)), FWHM(:), W20(:), W40(:), SLL(:), NF(:), ...
    'VariableNames', {'Nch','z_mm','method','FWHM_mm','W20_mm','W40_mm','SLL_dB','NF_dB'});
% summary: mean over the five targets
T_sum = table(Nsweep.', mean(FWHM(:,:,1)).', mean(FWHM(:,:,2)).', ...
              mean(W20(:,:,1)).', mean(W20(:,:,2)).', mean(W40(:,:,1)).', mean(W40(:,:,2)).', DIP(:,1), DIP(:,2), ...
              TIME(:,1), TIME(:,2), TIME(:,2)./TIME(:,1), 'VariableNames', ...
    {'Nch','FWHM_DAS_mean','FWHM_DMAS_mean','W20_DAS_mean','W20_DMAS_mean','W40_DAS_mean','W40_DMAS_mean', ...
     'dip_DAS_dB','dip_DMAS_dB','t_DAS_s','t_DMAS_s','t_ratio'});
fprintf('\n=== Elements sweep, Phantom A (mean over 5 targets; time = whole image) ===\n');
disp(T_sum);
writetable(T_el, out_path('results','stage3','results_elements.csv'));

fig = figure('Position',[100 100 1150 620]);
tiledlayout(2,3,'TileSpacing','compact');
sweep_tile(Nsweep, mean(FWHM(:,:,1)), mean(FWHM(:,:,2)), 'FWHM (mm)', 'FWHM, mean of 5 targets');
sweep_tile(Nsweep, FWHM(end,:,1), FWHM(end,:,2), 'FWHM (mm)', sprintf('FWHM at %d mm', tz(end)));
sweep_tile(Nsweep, mean(W20(:,:,1)), mean(W20(:,:,2)), 'Width (mm)', 'Width at -20 dB, mean');
sweep_tile(Nsweep, mean(NF(:,:,1)), mean(NF(:,:,2)), 'NF (dB)', 'Noise floor, mean (clean data)');
sweep_tile(Nsweep, DIP(:,1), DIP(:,2), 'Dip (dB)', 'Lateral pair dip at 30 mm');
sweep_tile(Nsweep, TIME(:,1), TIME(:,2), 'Time (s)', 'Beamforming time, whole image');
set(gca,'YScale','log'); legend('DAS','DMAS','Location','northwest');
exportgraphics(fig,out_path('figures','stage3','elements_sweep.png'),'Resolution',150);

fig = figure('Position',[100 100 1250 300]);
tiledlayout(1,nT,'TileSpacing','compact');
for t = 1:nT
    sweep_tile(Nsweep, FWHM(t,:,1), FWHM(t,:,2), 'FWHM (mm)', sprintf('z = %d mm', tz(t)));
end
legend('DAS','DMAS','Location','northeast');
exportgraphics(fig,out_path('figures','stage3','elements_fwhm_per_depth.png'),'Resolution',150);

settings.Nsweep = Nsweep;
save(out_path('results','stage3','results_elements.mat'),'Nsweep','tz','FWHM','W20','W40','SLL','NF','DIP','TIME','T_el','T_sum','settings');

%% ==== PART 4: Phantom B images (128 ch) for Stage 4 ====
SB = load(srcB); zB = (12e-3:dz:55e-3).';
oB = beamform_phantom(SB, zB, fnum, apod, 128);
dasB = oB.das; dmasB_raw = oB.dmas;
BB  = make_bmode(dasB, SB.param.xl, zB, dr);
BBD = make_bmode(dmas_filter(dmasB_raw, fs_img, fc, band), SB.param.xl, zB, dr);
plot_pair(BB, BBD, dr, sprintf('Phantom B, 128 ch, f# %.1f, %d dB', fnum, dr), 'das_vs_dmas_phantomB.png');
save(out_path('results','stage3','results_dmas_phantomB.mat'),'dasB','dmasB_raw','zB','BB','BBD','settings');
fprintf('Phantom B done.\n');
end

function sweep_tile(N, yDAS, yDMAS, ylab, ttl)
nexttile;
plot(N, yDAS, 'o-', N, yDMAS, 's-', 'LineWidth',1.3, 'MarkerSize',6);
grid on; xticks(N); xlim([N(1)-8 N(end)+8]);
xlabel('Receive channels N'); ylabel(ylab); title(ttl);
end

%% ---------------- local functions ----------------
function [m,dip] = point_metrics(B, tz, sllw)
% m(k,:) = [z_peak FWHM SLL NF W20 W40] of every on-axis target; dip = lateral pair dip (dB)
% W20, W40 = main-lobe width at -20 and -40 dB (width_at)
% SLL uses sidelobe_level_ml (robust to a dip at the top of the main lobe).
m = zeros(numel(tz),6);
for k = 1:numel(tz)
    [p,xp,zpk] = lateral_profile(B.env,B.x_mm,B.z_mm,tz(k),0);
    w = abs(xp) <= sllw;
    m(k,:) = [zpk fwhm(xp,p) sidelobe_level_ml(xp(w),p(w)) noise_floor(xp,p,0) width_at(xp,p,-20) width_at(xp,p,-40)];
end
[p,xp] = lateral_profile(B.env,B.x_mm,B.z_mm,30,8,1.5,1.0);          % same as Stage 2
pa = max(p(abs(xp-8)<=0.7)); pb = max(p(abs(xp-10)<=0.7));
dip = 20*log10(min(p(xp>8 & xp<10))/min(pa,pb));
end

function plot_pair(BA, BD, dr, ttl, fname)
fig = figure('Position',[100 100 900 520]);
t = tiledlayout(1,2,'TileSpacing','compact');
nexttile; imagesc(BA.x_mm,BA.z_mm,BA.db,[-dr 0]); axis image; title('DAS');
xlabel('x (mm)'); ylabel('z (mm)');
nexttile; imagesc(BD.x_mm,BD.z_mm,BD.db,[-dr 0]); axis image; title('DMAS');
xlabel('x (mm)'); colormap gray; cb = colorbar; cb.Label.String = 'dB';
title(t, ttl);
exportgraphics(fig, out_path('figures','stage3',fname), 'Resolution',150);
end

function plot_profiles(BA, BD, depths, lbl, fname)
fig = figure('Position',[100 100 1100 330]); tiledlayout(1,numel(depths),'TileSpacing','compact');
for k = 1:numel(depths)
    [pa,xp] = lateral_profile(BA.env,BA.x_mm,BA.z_mm,depths(k),0);
    pd      = lateral_profile(BD.env,BD.x_mm,BD.z_mm,depths(k),0);
    nexttile; plot(xp,20*log10(pa+eps), xp,20*log10(pd+eps), 'LineWidth',1.2);
    ylim([-80 0]); xlim([-6 6]); grid on; xlabel('x (mm)');
    if k == 1, ylabel('dB'); legend('DAS','DMAS','Location','south'); end
    title(sprintf('Lateral profile, z = %d mm, %s', depths(k), lbl));
end
exportgraphics(fig, out_path('figures','stage3',fname), 'Resolution',150);
end
