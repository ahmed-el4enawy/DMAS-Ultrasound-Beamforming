function make_report_figures()
% Print-quality figures for the proposal/report, made only from saved results
% (run run_stage2, run_stage3 and time_dmas_vs_das first).
% Output: ../proposal/figures  (line plots as vector PDF, images as 300 dpi PNG)
outdir = proj_path('figures','report');
if ~exist(outdir,'dir'), mkdir(outdir); end
set(groot,'defaultAxesFontSize',9,'defaultTextFontSize',9,'defaultAxesFontName','Helvetica', ...
          'defaultLineLineWidth',1.3,'defaultAxesTickDir','out','defaultAxesBox','on');
cDAS = [0 0.447 0.741]; cDMAS = [0.85 0.325 0.098]; cFAST = [0.929 0.694 0.125];
dr = 60; kx = 4;                                   % lateral interpolation x4, display only
fc = 7.6e6;

%% 1) Phantoms
A  = load(proj_path('data','targets_cysts.mat'));
PB = load(proj_path('data','phantomB_clean.mat'),'xs','zs','rc');
keep = PB.rc(:) ~= 0;                              % scatterers inside the cysts have zero reflectivity
fig = newfig(14,7.5); t = tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
nexttile; plot(1e3*A.A.x, 1e3*A.A.z, 'k+', 'MarkerSize',7, 'LineWidth',1.5);
set(gca,'YDir','reverse'); axis equal; xlim([-13.5 13.5]); ylim([5 55]); grid on; yticks(10:10:50)
xlabel('x (mm)'); ylabel('z (mm)'); title('(a) Phantom A: point targets');
nexttile; plot(1e3*PB.xs(keep), 1e3*PB.zs(keep), '.', 'Color',[0.45 0.45 0.45], 'MarkerSize',0.5); hold on
th = linspace(0,2*pi,200);
for k = 1:numel(A.cysts)
    cy = A.cysts(k); plot(1e3*(cy.cx+cy.r*cos(th)), 1e3*(cy.cz+cy.r*sin(th)), 'r-', 'LineWidth',1.5);
end
set(gca,'YDir','reverse'); axis equal; xlim([-13.5 13.5]); ylim([12 55]);
xlabel('x (mm)'); title(sprintf('(b) Phantom B: %s scatterers', addcomma(nnz(keep))));
exportgraphics(fig, fullfile(outdir,'fig_phantoms.png'), 'Resolution',300); close(fig);

%% 2) DAS baseline images (Stage 2 grid)
B2 = load(proj_path('results','stage2','results_das_baseline.mat'),'BA','BB');
fig = newfig(16,9.5); t = tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
img_tile(B2.BA, dr, kx, '(a) Phantom A', true);
img_tile(B2.BB, dr, kx, '(b) Phantom B', false);
cb = colorbar; cb.Label.String = 'dB';
exportgraphics(fig, fullfile(outdir,'fig_das_baseline.png'), 'Resolution',300); close(fig);

%% 3) DMAS spectrum
R = load(proj_path('results','stage3','results_dmas_phantomA.mat')); fs = R.settings.fs_img; band = R.settings.band;
nz = numel(R.z); f = (0:nz-1).'*fs/nz; h = f <= fs/2;
P = [mean(abs(fft(R.das)).^2,2) mean(abs(fft(R.dmas_raw)).^2,2) mean(abs(fft(R.dmas)).^2,2)];
P = movmean(P, 21);                                % 0.3 MHz smoothing, display only
P = 10*log10(P ./ max(P));
fig = newfig(16,6.5);
plot(f(h)/1e6, P(h,1), 'Color',cDAS); hold on
plot(f(h)/1e6, P(h,2), '--', 'Color',cDMAS);
plot(f(h)/1e6, P(h,3), 'Color',cDMAS);
yl = [-60 3];
patch(band([1 2 2 1])*fc/1e6, yl([1 1 2 2]), [0.5 0.5 0.5], 'FaceAlpha',0.08, 'EdgeColor','none');
xline(fc/1e6,'k:','f_0','LabelVerticalAlignment','bottom');
xline(2*fc/1e6,'k-.','2f_0 = Nyquist of the original RF','LabelVerticalAlignment','bottom','LabelHorizontalAlignment','left');
ylim(yl); xlim([0 30.4]); grid on; xlabel('Frequency (MHz)'); ylabel('Power (dB)');
legend({'DAS','DMAS before band-pass','DMAS after band-pass','pass band 0.5f_0-2.5f_0'}, ...
       'Location','northeast');
exportgraphics(fig, fullfile(outdir,'fig_spectrum.pdf'), 'ContentType','vector'); close(fig);

%% 4) DAS vs DMAS, Phantom A, 128 ch: full and zoom
fig = newfig(16,9.5); t = tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
img_tile(R.BA, dr, kx, '(a) DAS', true);
img_tile(R.BD, dr, kx, '(b) DMAS', false);
cb = colorbar; cb.Label.String = 'dB';
exportgraphics(fig, fullfile(outdir,'fig_das_dmas_A.png'), 'Resolution',300); close(fig);

fig = newfig(16,8); t = tiledlayout(2,1,'TileSpacing','compact','Padding','compact');
img_tile(R.BA, dr, kx, '(c) DAS, zoom at 30 mm', true);  xlim([-2 12]); ylim([28.5 31.5]);
img_tile(R.BD, dr, kx, '(d) DMAS, zoom at 30 mm', true); xlim([-2 12]); ylim([28.5 31.5]);
cb = colorbar; cb.Layout.Tile = 'east'; cb.Label.String = 'dB';
exportgraphics(fig, fullfile(outdir,'fig_das_dmas_A_zoom.png'), 'Resolution',300); close(fig);

%% 5) Lateral profiles, 64 and 128 ch
fig = newfig(16,10); t = tiledlayout(2,3,'TileSpacing','compact','Padding','compact');
sets = {R.BA64, R.BD64, '64 ch'; R.BA, R.BD, '128 ch'}; dep = [10 30 50];
for r = 1:2
    for k = 1:3
        [pa,xp] = lateral_profile(sets{r,1}.env, sets{r,1}.x_mm, sets{r,1}.z_mm, dep(k), 0);
        pd      = lateral_profile(sets{r,2}.env, sets{r,2}.x_mm, sets{r,2}.z_mm, dep(k), 0);
        nexttile; plot(xp, 20*log10(pa+eps), '-', 'Color',cDAS); hold on
        plot(xp, 20*log10(pd+eps), '-', 'Color',cDMAS);
        xlim([-6 6]); ylim([-80 0]); grid on; xticks(-6:2:6);
        title(sprintf('z = %d mm, %s', dep(k), sets{r,3}));
        if k == 1, ylabel('Amplitude (dB)'); end
        if r == 2, xlabel('x (mm)'); end
        if r == 1 && k == 1
            lg = legend('DAS','DMAS','Orientation','horizontal'); lg.Layout.Tile = 'north';
        end
    end
end
exportgraphics(fig, fullfile(outdir,'fig_profiles.pdf'), 'ContentType','vector'); close(fig);

%% 6) Number of elements
E = load(proj_path('results','stage3','results_elements.mat')); N = E.Nsweep;
fig = newfig(16,10.5); t = tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
sw_tile(N, mean(E.FWHM(:,:,1)), mean(E.FWHM(:,:,2)), 'FWHM (mm)', '(a) FWHM, mean of 5 targets', cDAS, cDMAS);
legend('DAS','DMAS','Location','northeast');
sw_tile(N, E.FWHM(end,:,1), E.FWHM(end,:,2), 'FWHM (mm)', '(b) FWHM at 50 mm', cDAS, cDMAS);
sw_tile(N, mean(E.W20(:,:,1)), mean(E.W20(:,:,2)), 'Width (mm)', '(c) Width at -20 dB, mean of 5 targets', cDAS, cDMAS);
sw_tile(N, E.DIP(:,1), E.DIP(:,2), 'Dip (dB)', '(d) Lateral pair dip at 30 mm', cDAS, cDMAS);
exportgraphics(fig, fullfile(outdir,'fig_elements.pdf'), 'ContentType','vector'); close(fig);

%% 7) Computational cost
T = load(proj_path('results','stage3','results_timing.mat')); Tt = T.Tt; N = Tt.N;
fig = newfig(16,6.5); t = tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
nexttile;
loglog(N, Tt.t_DAS_s, 'o-', 'Color',cDAS); hold on
loglog(N, Tt.t_DMAS_s, 's-', 'Color',cDMAS);
loglog(N, Tt.t_DMASfast_s, 'd-', 'Color',cFAST);
loglog(N, Tt.t_DMAS_s(end)*(N/N(end)).^2, 'k:', 'LineWidth',1);
loglog(N, Tt.t_DAS_s(end)*(N/N(end)), 'k--', 'LineWidth',1);
grid on; xticks(N); xlim([12 170]); xlabel('Receive channels N'); ylabel('Time (s)');
legend({'DAS','DMAS (pairs)','DMAS (O(N) form)','\propto N^2','\propto N'}, 'Location','northwest','FontSize',7);
title(sprintf('(a) Run time, %s pixels', addcomma(T.npix)));
nexttile;
semilogy(N, N.*(N-1)/2, 's-', 'Color',cDMAS); hold on
semilogy(N, 2*N, 'd-', 'Color',cFAST); grid on; xticks(N); xlim([8 136]);
xlabel('Receive channels N'); ylabel('Multiplications per pixel');
legend({'DMAS: N(N-1)/2','O(N) form: about 2N'}, 'Location','northwest','FontSize',7);
title('(b) Signal multiplications (DAS: none)');
exportgraphics(fig, fullfile(outdir,'fig_timing.pdf'), 'ContentType','vector'); close(fig);

%% 8) Phantom B preview (input for Stage 4)
RB = load(proj_path('results','stage3','results_dmas_phantomB.mat'));
fig = newfig(16,9.5); t = tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
img_tile(RB.BB,  dr, kx, '(a) DAS', true);
img_tile(RB.BBD, dr, kx, '(b) DMAS', false);
cb = colorbar; cb.Label.String = 'dB';
exportgraphics(fig, fullfile(outdir,'fig_das_dmas_B.png'), 'Resolution',300); close(fig);

fprintf('Figures written to %s\n', outdir);
end

%% ---------------- helpers ----------------
function fig = newfig(wcm, hcm)
fig = figure('Units','centimeters','Position',[2 2 wcm hcm],'Color','w','Visible','off');
end

function img_tile(B, dr, kx, ttl, ylab)
% B-mode tile; envelope interpolated laterally by kx for display only
x = B.x_mm(:).'; xi = linspace(x(1), x(end), (numel(x)-1)*kx+1);
env = interp1(x, B.env.', xi, 'linear').';
db = max(20*log10(env/max(env(:)) + eps), -dr);
nexttile; hi = imagesc(xi, B.z_mm, db, [-dr 0]); axis image; colormap(gray);
hi.Interpolation = 'bilinear';                    % smooth rendering (R2023b+)
xlabel('x (mm)'); if ylab, ylabel('z (mm)'); end; title(ttl);
end

function sw_tile(N, yA, yD, ylab, ttl, cA, cD)
nexttile; plot(N, yA, 'o-', 'Color',cA, 'MarkerFaceColor',cA, 'MarkerSize',4); hold on
plot(N, yD, 's-', 'Color',cD, 'MarkerFaceColor',cD, 'MarkerSize',4);
grid on; xticks(N); xlim([N(1)-8 N(end)+8]); xlabel('Receive channels N'); ylabel(ylab); title(ttl);
end

function s = addcomma(n)
s = regexprep(sprintf('%d',n), '(\d)(?=(\d{3})+$)', '$1,');
end
