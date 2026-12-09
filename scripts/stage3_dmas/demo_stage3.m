%% demo_stage3.m - short live demo of Stage 3 (Member 3) for the team meeting
% Run section by section with Ctrl+Enter (or the whole file with F5).
% Nothing is saved: results/ and figures/ are not touched.
% Needs: setup_project first, and data/phantomA_clean_fs8.mat (+ phantomA_clean.mat for test_dmas).
%
% Change these and run again to try other settings live:
Nch  = 128;        % receive channels: 32, 64, 96 or 128
fnum = 1.5;        % f-number
apod = 'hann';     % 'hann' or 'rect'
dr   = 60;         % dynamic range of the images (dB)

%% 1. Tests: DMAS implementations agree (every line must end in PASS)
t0 = tic; test_dmas; fprintf('\n[1] test_dmas: %.1f s\n\n', toc(t0));

%% 2. Live beamforming on Phantom A: region around the 30 mm target and the lateral pair
t0 = tic;
S = load(proj_path('data','phantomA_clean_fs8.mat')); p = S.param;
fprintf('[2] Load data: %.1f s  (fs = %.1f MHz)\n', toc(t0), p.fs/1e6);

L  = find(p.xl >= -3.05e-3 & p.xl <= 12.05e-3);          % scan lines x = -3 .. 12 mm
dz = p.c/(2*p.fs); z = (20e-3:dz:40e-3).';                % depth 20 .. 40 mm
p.xl = S.param.xl(L);
fprintf('    Region: %d depths x %d lines = %d pixels\n', numel(z), numel(L), numel(z)*numel(L));

t0 = tic; [D,W] = delay_channels(S.rf(:,:,L), S.t, p, z, fnum, apod); t_delay = toc(t0);
[Ds,Ws] = select_channels(D, p, z, fnum, apod, Nch);

t0 = tic; das       = das_beamform(Ds,Ws);           t_das  = toc(t0);
t0 = tic; dmas_pair = dmas_beamform(Ds,Ws,'pairs');  t_pair = toc(t0);
t0 = tic; dmas_fast = dmas_beamform(Ds,Ws,'fast');   t_fast = toc(t0);
dmas = dmas_filter(dmas_pair, p.fs, p.fc);                 % DMAS is always band-passed

fprintf('    Delays (shared by DAS and DMAS): %.2f s\n', t_delay);
fprintf('    DAS          : %.3f s\n', t_das);
fprintf('    DMAS pairs   : %.3f s  (%.0fx DAS)\n', t_pair, t_pair/t_das);
fprintf('    DMAS fast    : %.3f s  (%.1fx DAS)\n', t_fast, t_fast/t_das);
fprintf('    pairs vs fast, max relative difference: %.1e\n', ...
        max(abs(dmas_pair(:)-dmas_fast(:)))/max(abs(dmas_pair(:))));

%% 3. Images: DAS vs DMAS (same data, same delays, same dynamic range)
BA = make_bmode(das,  p.xl, z, dr);
BD = make_bmode(dmas, p.xl, z, dr);
figure('Name','Stage 3 demo: images','Position',[80 120 900 480]);
tiledlayout(1,2,'TileSpacing','compact');
nexttile; imagesc(BA.x_mm,BA.z_mm,BA.db,[-dr 0]); axis image; colormap gray;
title(sprintf('DAS, %d ch', Nch)); xlabel('x (mm)'); ylabel('z (mm)');
nexttile; imagesc(BD.x_mm,BD.z_mm,BD.db,[-dr 0]); axis image; colormap gray;
title(sprintf('DMAS (filtered), %d ch', Nch)); xlabel('x (mm)'); colorbar;

%% 4. Lateral profile at 30 mm: the target at x = 0 and the pair at x = 8 and 10 mm
[pa,xp] = lateral_profile(BA.env, BA.x_mm, BA.z_mm, 30, 0);
pd      = lateral_profile(BD.env, BD.x_mm, BD.z_mm, 30, 0);
c = abs(xp) <= 2;                                          % main lobe of the 30 mm target only
fw  = [fwhm(xp(c),pa(c)) fwhm(xp(c),pd(c))];
w20 = [width_at(xp(c),pa(c),-20) width_at(xp(c),pd(c),-20)];
dip = [pair_dip(BA) pair_dip(BD)];

figure('Name','Stage 3 demo: profile','Position',[1000 120 620 420]);
plot(xp, 20*log10(pa+eps), '--', 'LineWidth',1.4); hold on;
plot(xp, 20*log10(pd+eps), '-',  'LineWidth',1.6); grid on;
ylim([-dr 3]); xlabel('x (mm)'); ylabel('dB');
legend('DAS','DMAS','Location','south'); title(sprintf('Lateral profile at 30 mm, %d ch', Nch));

fprintf('\n[4] At 30 mm, %d channels:\n', Nch);
fprintf('    FWHM       DAS %.2f mm   DMAS %.2f mm\n', fw);
fprintf('    Width -20  DAS %.2f mm   DMAS %.2f mm\n', w20);
fprintf('    Pair dip   DAS %.1f dB   DMAS %.1f dB  (more negative = better separated)\n', dip);

%% 5. Full images from run_stage3 (saved, no computation)
R = load(proj_path('results','stage3','results_dmas_phantomA.mat'), 'BA','BD');
Q = load(proj_path('results','stage3','results_dmas_phantomB.mat'), 'BB','BBD');
figure('Name','Stage 3: full images (saved)','Position',[80 80 1300 520]);
tiledlayout(1,4,'TileSpacing','compact');
im = {R.BA,'A: DAS'; R.BD,'A: DMAS'; Q.BB,'B: DAS'; Q.BBD,'B: DMAS'};
for k = 1:4
    nexttile; B = im{k,1};
    imagesc(B.x_mm,B.z_mm,B.db,[-B.dr 0]); axis image; colormap gray; title(im{k,2}); xlabel('x (mm)');
end

%% Local function (same pair-dip definition as run_stage3 and Stage 2)
function dip = pair_dip(B)
[p,xp] = lateral_profile(B.env,B.x_mm,B.z_mm,30,8,1.5,1.0);   % row through the pair
pa = max(p(abs(xp-8)<=0.7)); pb = max(p(abs(xp-10)<=0.7));
dip = 20*log10(min(p(xp>8 & xp<10))/min(pa,pb));               % valley below the weaker peak
end
