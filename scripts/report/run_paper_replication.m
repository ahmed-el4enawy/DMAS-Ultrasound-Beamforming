function run_paper_replication(varargin)
% RUN_PAPER_REPLICATION  Re-creates the simulation setup of Matrone et al., IEEE TMI 2015 (docs/paper.pdf)
% with the project's own functions and compares DAS and F-DMAS with the paper's numbers.
%
%   run_paper_replication                 full run (about 10-30 min)
%   run_paper_replication('quick',true)   coarse lines, low density: only to check that the script works
%   run_paper_replication('dens_cell',20) scatterers per resolution cell in the cyst phantom (paper: ~20)
%
% Setup copied from the paper (Section II-B), everything else is the project's code (src/):
%   probe        192 elements, pitch 0.2 mm (width 0.17, kerf 0.03, height 3 mm, elevation focus 15 mm)
%   transmit     32 elements, focus 15 mm, Gaussian 2-cycle pulse at 12 MHz, bandwidth 68 %
%   receive      FIXED 64-element aperture centred on each line, rectangular weights (no dynamic apodization),
%                dynamic receive focusing
%   RF           100 MHz sampling, band-pass pre-filter 4-18 MHz (Tukey window alpha = 0.5) before beamforming
%   F-DMAS       sum of signed-sqrt products, then band-pass 6-30 MHz (Tukey alpha = 0.5) -> Table I of the paper
%   PSF          single point at x = 0, depths 5, 15, 30, 50 mm, lines every pitch/8 near the axis (denser than
%                the paper's pitch/4 step), 129-line coverage +-12.8 mm kept with coarser steps
%   cyst phantom Gaussian reflectivity, 10 x 10 mm area centred at (0, 15) mm, anechoic cyst of 3 mm diameter at
%                (0, 15) mm, 70 dB display. 2D in-plane scatterers (MUST), not the paper's 10 x 10 x 1 mm volume.
% Differences from the paper that cannot be avoided: Field II is replaced by MUST/SIMUS; the PSFs are simulated
% one depth at a time; the CR/CNR ROIs (not given in the paper) are the project's make_roi defaults.
% Outputs: results/paper_comparison/*, figures/paper_comparison/*.
o = struct('quick',false,'dens_cell',20,'depths_mm',[5 15 30 50]);
for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k+1}; end
T0 = tic;
p = paper_param();
p.t_off = calibrate_toff(p);
fprintf('Paper probe: %d elements, pitch %.2f mm, fc %.0f MHz, fs %.0f MHz, t_off = %.3f us\n', ...
    p.Nelements, p.pitch*1e3, p.fc/1e6, p.fs/1e6, p.t_off*1e6);

%% 1. Point spread functions at 5, 15, 30, 50 mm
if o.quick
    xl = (-6:0.5:6)*1e-3;
else
    a = -0.8:0.025:0.8; b = [-3:0.1:-0.8, 0.8:0.1:3]; c = [-12.75:0.25:-3, 3:0.25:12.75];
    xl = unique(round([a b c]*1e4)/1e4)*1e-3;
end
p.xl = xl;
levels = [-6 -20 -40 -60 -80];
P = struct();
for k = 1:numel(o.depths_mm)
    fprintf('\n--- PSF at z = %g mm (%d lines) ---\n', o.depths_mm(k), numel(xl));
    P(k).z0 = o.depths_mm(k);
    t1 = tic; P(k).r = psf_run(p, o.depths_mm(k)*1e-3, levels); fprintf('   done in %.1f s\n', toc(t1));
end

%% 2. Table II comparison
Tab = paper_table2();                                  % depth, level, latDAS latDMAS axDAS axDMAS (paper)
rows = zeros(0,10);
for k = 1:numel(P)
    for L = 1:numel(levels)
        r = P(k).r;
        pap = Tab(Tab(:,1)==P(k).z0 & Tab(:,2)==levels(L), 3:6);
        if isempty(pap), pap = nan(1,4); end
        rows(end+1,:) = [P(k).z0 levels(L) r.lat(L,1) r.lat(L,2) r.ax(L,1) r.ax(L,2) pap]; %#ok<AGROW>
    end
end
hdr = {'z_mm','level_dB','lat_DAS','lat_DMAS','ax_DAS','ax_DMAS','paper_lat_DAS','paper_lat_DMAS','paper_ax_DAS','paper_ax_DMAS'};
fprintf('\nTable II (widths in mm, NaN = not defined). First four value columns ours, last four paper:\n');
fprintf('%5s %6s | %7s %7s %7s %7s | %7s %7s %7s %7s\n','z','level','latDAS','latDMAS','axDAS','axDMAS','latDAS','latDMAS','axDAS','axDMAS');
for i = 1:size(rows,1), fprintf('%5g %6g | %7.2f %7.2f %7.2f %7.2f | %7.2f %7.2f %7.2f %7.2f\n', rows(i,:)); end
writetable(array2table(rows,'VariableNames',hdr), out_path('results','paper_comparison','table2_widths.csv'));

% peak amplitude relative to the focus (paper: DMAS 1-3 dB lower than DAS away from the focus)
kf = find([P.z0] == 15);
fprintf('\nPSF peak relative to the 15 mm focus (dB):  z   DAS   DMAS   DMAS-DAS\n');
pk = zeros(numel(P),3);
for k = 1:numel(P)
    d = 20*log10(P(k).r.peak ./ P(kf).r.peak); pk(k,:) = [d(1) d(2) d(2)-d(1)];
    fprintf('                                          %2g  %5.2f %5.2f  %5.2f\n', P(k).z0, pk(k,:));
end

% floor and grating lobes at the focus (paper Fig. 3c: floor -103 vs -77 dB, grating lobes at +-10 mm -66 vs -52 dB)
rf_ = P(kf).r; xm = rf_.xp;
fl = zeros(1,2); gl = zeros(1,2); sl = zeros(1,2);
for m = 1:2
    pr = 20*log10(rf_.prof(:,m).' + eps);
    fl(m) = median(pr(abs(xm) > 1.5 & abs(xm) <= 3));   % floor plateau between 1.5 and 3 mm (paper Fig. 3c: -77 / -103 dB)
    sl(m) = rmax(pr, abs(xm) > 1 & abs(xm) <= 3, @max);% highest side lobe between 1 and 3 mm
    gl(m) = rmax(pr, abs(xm) >= 8 & abs(xm) <= 12, @max); % grating-lobe region (NaN if no lines there)
end
fprintf('\nBeampattern at 15 mm:           DAS     DMAS    (paper DAS / DMAS)\n');
fprintf('  lowest level, |x| > 3 mm   %7.1f %7.1f    (-77 / -103 dB)\n', fl);
fprintf('  highest side lobe 1-3 mm   %7.1f %7.1f\n', sl);
fprintf('  grating lobes 8-12 mm      %7.1f %7.1f    (-52 / -66 dB)\n', gl);

%% 3. Cyst phantom: CR and CNR
fprintf('\n--- Cyst phantom (%d scatterers per resolution cell) ---\n', o.dens_cell);
t1 = tic; C = cyst_run(p, o); fprintf('   done in %.1f s\n', toc(t1));
fprintf('Cyst (3 mm diameter, anechoic) at 15 mm:           DAS      DMAS     (paper DAS / DMAS)\n');
fprintf('  CR  (dB)                                    %8.2f %8.2f     (-44.4 / -60.9)\n', C.CR);
fprintf('  CNR                                         %8.2f %8.2f     (1.8 / 1.3)\n', C.CNR);
fprintf('  background variance ratio DMAS/DAS (linear env, normalised to each mean^2): %.2f  (paper: ~1.4, absolute)\n', ...
    (C.st(2).var_b/C.st(2).mu_b^2) / (C.st(1).var_b/C.st(1).mu_b^2));
fprintf('  background variance ratio DMAS/DAS (absolute, same normalisation as paper)  : %.2f\n', C.st(2).var_b/C.st(1).var_b);

%% 4. Save and plot
save(out_path('results','paper_comparison','paper_replication.mat'),'P','C','rows','hdr','pk','fl','sl','gl','o','p');
fig_psf(P, kf);
fig_cyst(C);
fprintf('\nrun_paper_replication finished in %.1f min. Results: results/paper_comparison, figures/paper_comparison\n', toc(T0)/60);
end

function v = rmax(pr, mask, fn)
if any(mask), v = fn(pr(mask)); else, v = NaN; end
end

%% ------------------------------------------------------------------ setup
function p = paper_param()
p = getparam('L11-5v');                        % start from the MUST probe struct, then overwrite
p.Nelements = 192; p.pitch = 0.2e-3; p.width = 0.17e-3; p.kerf = 0.03e-3;
p.height = 3e-3;   p.focus = 15e-3;            % elevation height and elevation focus
p.fc = 12e6;       p.bandwidth = 68;           % -6 dB fractional bandwidth 68 %
p.TXfreq = 12e6;   p.TXnow = 2;                % 2-cycle burst at 12 MHz
p.c = 1540;        p.fs = 100e6;  p.attenuation = 0;
p.zf = 15e-3;      p.Ntx = 32;                 % transmit focus and active transmit elements
p.xe = ((1:p.Nelements) - (p.Nelements+1)/2) * p.pitch;
p.maxlat = 13e-3;  p.snr_db = Inf;
p.dmax = sqrt(p.zf^2 + ((p.Ntx-1)/2*p.pitch)^2);
p.tau_ref = (p.dmax - p.zf)/p.c;
p.t_off = 0;
end

function t_off = calibrate_toff(p)             % same method as tests/test_arrival_time.m
p.xl = 0; p.t_off = 0;
[~,ch] = min(abs(p.xe));
[rf,t] = generate_rf(0, p.zf, 1, p);
[~,i] = max(abs(hilbert(rf(:,ch,1))));
pred = (p.dmax + p.zf - p.zf)/p.c + sqrt(p.zf^2 + p.xe(ch)^2)/p.c;
t_off = t(i) - pred;
end

%% ------------------------------------------------------------------ beamforming (project functions, fixed aperture)
function [das,dmas] = beamform_fixed(rfblk,t,pb,z,fp)
% Pre-filter, delay (dynamic receive focusing), keep the 64 elements nearest each line with rectangular weights.
% fnum = 0.01 makes delay_channels / select_channels apply no f-number limit: only the 64-element aperture remains.
rfblk = tukey_bp(rfblk, pb.fs, fp.pre(1), fp.pre(2));
D = delay_channels(rfblk, t, pb, z, 0.01, 'rect');
[Ds,Ws] = select_channels(D, pb, z, 0.01, 'rect', 64);
das  = das_beamform(Ds, Ws);
dmas = dmas_beamform(Ds, Ws, 'fast');          % identical to 'pairs' (checked in test_dmas)
end

function R = psf_run(p, zt, levels)
fp = struct('pre',[4e6 18e6],'post',[6e6 30e6]);
dz = p.c/(2*p.fs);
z = (max(zt-5e-3,1e-3) : dz : zt+5e-3).';
nL = numel(p.xl); nz = numel(z);
das = zeros(nz,nL); dmas = zeros(nz,nL);
blk = 8;
for l0 = 1:blk:nL
    L = l0:min(l0+blk-1,nL);
    pb = p; pb.xl = p.xl(L);
    [rf,t] = generate_rf(0, zt, 1, pb);
    [das(:,L), dmas(:,L)] = beamform_fixed(rf, t, pb, z, fp);
end
dmas = tukey_bp(dmas, p.fs, fp.post(1), fp.post(2));
E = {abs(hilbert(das)), abs(hilbert(dmas))};
xmm = p.xl*1e3; zmm = z*1e3; zt_mm = zt*1e3;
R.x_mm = xmm; R.z_mm = zmm; R.env = E;
R.lat = nan(numel(levels),2); R.ax = nan(numel(levels),2);
R.peak = zeros(1,2); R.prof = zeros(nL,2);
[~,c0] = min(abs(xmm));
for m = 1:2
    [pr,xp] = lateral_profile(E{m}, xmm, zmm, zt_mm, 0, 1.5, 0.5);
    R.prof(:,m) = pr(:);  R.xp = xp;
    ax = E{m}(:,c0); ax = ax/max(ax);
    for L = 1:numel(levels)
        R.lat(L,m) = width_at(xp, pr, levels(L));
        R.ax(L,m)  = width_at(zmm, ax, levels(L));
    end
    rows = abs(zmm-zt_mm) <= 1.5; cols = abs(xmm) <= 0.5;
    sub = E{m}(rows,cols); R.peak(m) = max(sub(:));
end
fprintf('   -6 dB lateral width: DAS %.3f  DMAS %.3f mm | axial: DAS %.3f DMAS %.3f mm\n', R.lat(1,:), R.ax(1,:));
end

function C = cyst_run(p, o)
fp = struct('pre',[4e6 18e6],'post',[6e6 30e6]);
rng(7);
lam = p.c/p.fc; latres = lam*p.zf/(p.Ntx*p.pitch); axres = lam;
dens = o.dens_cell/(latres*axres);                     % scatterers per m^2
xr = [-5e-3 5e-3]; zr = [10e-3 20e-3];
if o.quick, dens = dens/10; end
Ns = round(dens*diff(xr)*diff(zr));
xs = xr(1) + diff(xr)*rand(1,Ns); zs = zr(1) + diff(zr)*rand(1,Ns); rc = randn(1,Ns);
cx = 0; cz = 15e-3; r = 1.5e-3;                        % 3 mm diameter anechoic cyst
rc((xs-cx).^2 + (zs-cz).^2 < r^2) = 0;
fprintf('   %d scatterers (%.0f per cell), cyst r = %.1f mm at (0, 15) mm\n', Ns, o.dens_cell, r*1e3);
p.xl = (-30:30)*p.pitch; p.maxlat = 4e-3;              % 61 lines, one per pitch, +-6 mm
dz = p.c/(2*p.fs); z = (zr(1):dz:zr(2)).';
nL = numel(p.xl); das = zeros(numel(z),nL); dmas = das; blk = 8;
for l0 = 1:blk:nL
    L = l0:min(l0+blk-1,nL);
    pb = p; pb.xl = p.xl(L);
    [rf,t] = generate_rf(xs, zs, rc, pb);
    [das(:,L), dmas(:,L)] = beamform_fixed(rf, t, pb, z, fp);
    fprintf('   lines %d-%d of %d\n', L(1), L(end), nL);
end
dmas = tukey_bp(dmas, p.fs, fp.post(1), fp.post(2));
C.B = {make_bmode(das,p.xl,z,70), make_bmode(dmas,p.xl,z,70)};
[inM,bgM] = make_roi(C.B{1}.x_mm, C.B{1}.z_mm, cx*1e3, cz*1e3, r*1e3);
C.CR = zeros(1,2); C.CNR = zeros(1,2); C.st = struct('mu_c',{0,0},'var_c',0,'mu_b',0,'var_b',0,'n_c',0,'n_b',0);
for m = 1:2
    [C.CNR(m), C.st(m)] = cnr(C.B{m}.env, inM, bgM);
    C.CR(m) = contrast_ratio(C.B{m}.env, inM, bgM);
end
C.cyst = [cx cz r]*1e3; C.dens_cell = o.dens_cell;
end

%% ------------------------------------------------------------------ Tukey-window band-pass (as in the paper)
function y = tukey_bp(x, fs, f1, f2)
% Ideal band-pass with a Tukey (alpha = 0.5) window over [f1 f2] in the frequency domain, along dim 1.
% Zero phase. Used for the RF pre-filter and for the F-DMAS band-pass (Table I of the paper).
n = size(x,1); nfft = 2^nextpow2(2*n);
k = (0:nfft-1).'; f = min(k, nfft-k)*fs/nfft;
inb = f >= f1 & f <= f2;
m = zeros(nfft,1);
ip = find(inb & k <= nfft/2); in_ = find(inb & k > nfft/2);
m(ip) = tukeywin(numel(ip), 0.5); m(in_) = tukeywin(numel(in_), 0.5);
Y = fft(x, nfft, 1) .* m;
y = real(ifft(Y, nfft, 1)); y = y(1:n, :, :);
end

%% ------------------------------------------------------------------ paper values (Table II of Matrone et al. 2015)
function T = paper_table2()
% columns: z_mm, level_dB, lateral DAS, lateral F-DMAS, axial DAS, axial F-DMAS (mm), NaN = "n.d."
n = NaN;
T = [ ...
  5  -6  .14 .14 .14 .14;   5 -20 .39 .33 .34 .35;   5 -40 2.16 .83 .8 .65;   5 -60 n n 2.3 1.02;   5 -80 n n 3.58 2.7;
 15  -6  .21 .2  .13 .13;  15 -20 .38 .29 .25 .22;  15 -40 .97 .69 .62 .63;  15 -60 n 1.41 1.2 .95;  15 -80 n n 2.25 1.84;
 30  -6  .39 .35 .12 .13;  30 -20 1.33 .54 .22 .25; 30 -40 n 1.7 .59 .55;    30 -60 n n 1.2 .98;    30 -80 n n 2.1 2.29;
 50  -6  .65 .57 .11 .11;  50 -20 1.92 .93 .26 .26; 50 -40 n n .64 .5;       50 -60 n n 1 .91;      50 -80 n n 2.23 2.22];
end

%% ------------------------------------------------------------------ figures
function fig_psf(P, kf)
f = figure('Position',[50 50 1100 450]);
r = P(kf).r; xp = r.xp;
subplot(1,2,1); hold on
plot(xp, 20*log10(r.prof(:,1)+eps), 'Color',[.5 .5 .5], 'LineWidth',1.2, 'DisplayName','DAS');
plot(xp, 20*log10(r.prof(:,2)+eps), 'k', 'LineWidth',1.2, 'DisplayName','F-DMAS');
ylim([-120 0]); xlim([-12.8 12.8]); grid on; legend('Location','south'); xlabel('x (mm)'); ylabel('dB');
title('Two-way lateral beampattern at 15 mm (cf. paper Fig. 3c)');
subplot(1,2,2); hold on
cols = lines(numel(P));
for k = 1:numel(P)
    rr = P(k).r;
    plot(rr.xp, 20*log10(rr.prof(:,1)+eps), '--', 'Color',cols(k,:), 'DisplayName',sprintf('DAS %g mm',P(k).z0));
    plot(rr.xp, 20*log10(rr.prof(:,2)+eps), '-',  'Color',cols(k,:), 'DisplayName',sprintf('DMAS %g mm',P(k).z0));
end
ylim([-100 0]); xlim([-6 6]); grid on; legend('Location','south','NumColumns',2); xlabel('x (mm)'); ylabel('dB');
title('Lateral PSF profiles at 5, 15, 30, 50 mm (dashed DAS, solid DMAS)');
saveas(f, out_path('figures','paper_comparison','psf_profiles.png'));
end

function fig_cyst(C)
f = figure('Position',[50 50 1100 800]); nm = {'DAS','F-DMAS'};
for m = 1:2
    subplot(2,2,m); B = C.B{m};
    imagesc(B.x_mm, B.z_mm, B.db, [-70 0]); colormap gray; axis image; colorbar
    hold on; t = linspace(0,2*pi,100);
    plot(C.cyst(1)+C.cyst(3)*cos(t), C.cyst(2)+C.cyst(3)*sin(t), 'g--');
    title(sprintf('%s, 70 dB   CR %.1f dB, CNR %.2f', nm{m}, C.CR(m), C.CNR(m))); xlabel('x (mm)'); ylabel('z (mm)');
end
subplot(2,1,2); hold on
[~,row] = min(abs(C.B{1}.z_mm - C.cyst(2)));
for m = 1:2
    plot(C.B{m}.x_mm, C.B{m}.db(row,:), 'DisplayName', nm{m}, 'LineWidth',1.2);
end
legend; grid on; xlabel('x (mm)'); ylabel('dB'); title('Lateral cut through the cyst centre (cf. paper Fig. 6c)');
saveas(f, out_path('figures','paper_comparison','cyst_images.png'));
end
