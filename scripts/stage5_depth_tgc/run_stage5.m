function R = run_stage5(varargin)
% RUN_STAGE5  Stage 5 (Member 5): depth loss, time gain compensation (TGC) and depth study.
%   R = run_stage5                  defaults: 128 ch, f-number 1.5, Hann, 60 dB (Stage 3 reconstructions)
%   R = run_stage5('validate',false)  skip the simulation of the validation targets (saves a few minutes)
%
% What it does
%   1. Loads the clean 128-channel reconstructions of Stage 3 (DAS and DMAS, Phantom A and B).
%   2. Builds one TGC curve per method from the five on-axis targets of Phantom A (tgc_curve).
%   3. Depth study, with and without TGC (compute_metrics):
%        Phantom A: FWHM, W20, W40, SLL, noise floor and peak amplitude against depth (10-50 mm)
%        Phantom B: CNR and contrast ratio of the two cysts (25 and 40 mm), and the mean speckle
%                   brightness against depth
%   4. Validates the curves on new point targets (15, 25, 35, 45 mm) not used for the fit (validate_tgc).
%   5. Saves results/stage5/results_depth.mat, CSV tables and figures/stage5/*.png.
%
% Needs: run_stage3 (results/stage3/results_dmas_phantom{A,B}.mat) and data/targets_cysts.mat. The validation
% (default) also needs data/phantomA_clean_fs8.mat; with run_stage5('validate',false) that big file is not
% needed (the probe parameters are rebuilt with make_param and fs = 8 fc).
% TGC is an addition taken from the discussion of Matrone et al. (2015), not part of the core DAS/DMAS
% comparison. It multiplies every row (depth) of the envelope by a constant, so widths (FWHM, W20, W40)
% do not change; the visible effects are the uniform brightness and the peak amplitudes across depth.
o = struct('validate',true,'dr',60,'tz',[10 20 30 40 50],'speckle_edges',12:4:56);
for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k+1}; end
dr = o.dr; tz = sort(o.tz(:)).';                                  % same (sorted) order as tgc_curve

%% 1. Inputs (Stage 3 reconstructions, 128 channels)
f8 = proj_path('data','phantomA_clean_fs8.mat');
need = {proj_path('results','stage3','results_dmas_phantomA.mat'), ...
        proj_path('results','stage3','results_dmas_phantomB.mat'), proj_path('data','targets_cysts.mat')};
if o.validate, need{end+1} = f8; end                               % validation re-simulates with the 8 fc probe
for k = 1:numel(need)
    if ~exist(need{k},'file')
        error('run_stage5: missing %s. Create the datasets and run run_stage3 first.', need{k});
    end
end
SA = load(proj_path('results','stage3','results_dmas_phantomA.mat'),'das','dmas','z','settings');
SB = load(proj_path('results','stage3','results_dmas_phantomB.mat'),'dasB','dmasB_raw','zB');
if exist(f8,'file')
    P = load(f8,'param'); param = P.param;
else                                                               % only xl, fc, fs are used without validation
    param = make_param(); param.fs = 8*param.fc;
    warning('run_stage5: %s not found, using make_param() with fs = 8 fc (validation is off).', f8);
end
T  = load(proj_path('data','targets_cysts.mat'),'cysts'); cy = T.cysts;
fs_img = SA.settings.fs_img; band = SA.settings.band; x = param.xl;
fnum = SA.settings.fnum; apod = SA.settings.apod;                  % same reconstruction as Stage 3
if abs(fs_img - param.fs) > 1                                      % Stage 3 must have used the 8 fc data
    error('run_stage5: Stage 3 images are sampled at %.1f MHz but the 8 fc data at %.1f MHz.', ...
          fs_img/1e6, param.fs/1e6);
end
zA = SA.z; zB = SB.zB;
rawA = struct('das',SA.das, 'dmas',SA.dmas);                       % DMAS already band-pass filtered
rawB = struct('das',SB.dasB,'dmas',dmas_filter(SB.dmasB_raw,fs_img,param.fc,band));

%% 2. TGC curves from the Phantom A targets
B0 = make_pair(rawA,zA,x,dr,[],[]);                                % without TGC
Cdas  = tgc_curve(B0.das, tz,'DAS');
Cdmas = tgc_curve(B0.dmas,tz,'DMAS');
B1 = make_pair(rawA,zA,x,dr,Cdas,Cdmas);                           % with TGC
fprintf('TGC curves (gain re the %g mm target):\n', Cdas.ref_mm);
fprintf('  z (mm):    %s\n', sprintf('%7.0f',Cdas.tz_mm));
fprintf('  DAS  (dB): %s\n', sprintf('%7.2f',Cdas.gain_dB));
fprintf('  DMAS (dB): %s\n', sprintf('%7.2f',Cdmas.gain_dB));

%% 3a. Depth study, Phantom A
[TA0,dip0] = compute_metrics(B0.das,B0.dmas,'A',tz);  TA0.TGC = false(height(TA0),1);
[TA1,dip1] = compute_metrics(B1.das,B1.dmas,'A',tz);  TA1.TGC = true(height(TA1),1);
TA = [TA0; TA1];
fprintf('\nPeak amplitude spread over 10-50 mm (max - min, dB):\n');
for m = ["DAS" "DMAS"]
    s0 = spread(TA0.Peak_dB(TA0.Method==m)); s1 = spread(TA1.Peak_dB(TA1.Method==m));
    fprintf('  %-4s  without TGC %.2f dB   with TGC %.2f dB\n', m, s0, s1);
end
w0 = TA0{:,{'FWHM_mm','W20_mm','W40_mm'}}; w1 = TA1{:,{'FWHM_mm','W20_mm','W40_mm'}};
fprintf('Largest change of a width caused by TGC: %.2e mm (expected ~0, TGC scales whole rows)\n', ...
        max(abs(w1(:)-w0(:))));

%% 3b. Depth study, Phantom B (contrast and speckle brightness)
BB0 = make_pair(rawB,zB,x,dr,[],[]);
BB1 = make_pair(rawB,zB,x,dr,Cdas,Cdmas);
TB0 = compute_metrics(BB0.das,BB0.dmas,'B',cy);  TB0.TGC = false(height(TB0),1);
TB1 = compute_metrics(BB1.das,BB1.dmas,'B',cy);  TB1.TGC = true(height(TB1),1);
TB = [TB0; TB1];
disp(TB(:,{'Target','Method','CNR','CR_dB','TGC'}));
sp = struct();
[zc,sp.das0]  = speckle_vs_depth(BB0.das, cy,o.speckle_edges);
[~, sp.dmas0] = speckle_vs_depth(BB0.dmas,cy,o.speckle_edges);
[~, sp.das1] = speckle_vs_depth(BB1.das, cy,o.speckle_edges);
[~, sp.dmas1] = speckle_vs_depth(BB1.dmas,cy,o.speckle_edges);
[~,ir] = min(abs(zc-30));
for f = fieldnames(sp).', sp.(f{1}) = sp.(f{1}) - sp.(f{1})(ir); end % dB re the band around the focus
sp.z_mm = zc;

%% 4. Validation on targets that were not used for the fit
V = [];
if o.validate, V = validate_tgc(Cdas,Cdmas,'band',band,'dr',dr,'fnum',fnum,'apod',apod); end

%% 5. Save
settings = struct('dr',dr,'tz',tz,'fnum',fnum,'apod',apod,'Nch',128,'band',band, ...
                  'speckle_edges',o.speckle_edges,'note','TGC fitted on Phantom A on-axis targets');
dip = struct('without_TGC',dip0,'with_TGC',dip1);
save(out_path('results','stage5','results_depth.mat'),'Cdas','Cdmas','TA','TB','dip','sp','V','settings');
writetable(TA,out_path('results','stage5','depth_phantomA.csv'));
writetable(TB,out_path('results','stage5','depth_phantomB.csv'));
writetable(table(Cdas.tz_mm,Cdas.amp_rel_dB,Cdmas.amp_rel_dB,Cdas.gain_dB,Cdmas.gain_dB, ...
    'VariableNames',{'z_mm','amp_DAS_dB','amp_DMAS_dB','gain_DAS_dB','gain_DMAS_dB'}), ...
    out_path('results','stage5','tgc_curves.csv'));

%% 6. Figures
fig_tgc_curves(Cdas,Cdmas);
fig_depth_amplitude(TA,tz);
fig_depth_metrics(TA,tz);
fig_phantomB(BB0,BB1,dr);
fig_speckle(sp);
if ~isempty(V), fig_validation(V); end
R = struct('Cdas',Cdas,'Cdmas',Cdmas,'TA',TA,'TB',TB,'dip',dip,'speckle',sp,'validation',V);
fprintf('\nStage 5 done. Results: results/stage5, figures: figures/stage5\n');
end

%% ---------------------------------------------------------------- helpers
function P = make_pair(raw,z,x,dr,Cd,Cm)
% DAS and DMAS B-mode images from beamformed RF, with optional TGC curves (struct or []).
P.das  = make_bmode(raw.das, x,z,dr,1,Cd);
P.dmas = make_bmode(raw.dmas,x,z,dr,1,Cm);
end

function s = spread(v), s = max(v) - min(v); end

function [zc,s] = speckle_vs_depth(B,cy,edges)
% Mean envelope (dB) of the speckle background in depth bands: |x| <= 10 mm, outside 2 cyst radii.
[X,Z] = meshgrid(B.x_mm,B.z_mm);
mask = abs(X) <= 10;
for k = 1:numel(cy)
    mask = mask & hypot(X-cy(k).cx*1e3, Z-cy(k).cz*1e3) > 2*cy(k).r*1e3;
end
nb = numel(edges)-1; zc = zeros(nb,1); s = nan(nb,1);
for i = 1:nb
    zc(i) = (edges(i)+edges(i+1))/2;
    m = mask & Z >= edges(i) & Z < edges(i+1);
    if any(m(:)), s(i) = 20*log10(mean(B.env(m))); end
end
end

function c = plot_colors(), c.das = [0 0.447 0.741]; c.dmas = [0.85 0.325 0.098]; end

function save_fig(fig,name)
exportgraphics(fig,out_path('figures','stage5',name),'Resolution',150); close(fig);
end

function fig_tgc_curves(Cdas,Cdmas)
c = plot_colors(); fig = figure('Position',[100 100 900 380]); tiledlayout(1,2,'TileSpacing','compact');
zz = linspace(Cdas.tz_mm(1),Cdas.tz_mm(end),200);
nexttile; hold on
plot(zz,-20*log10(tgc_gain_at(Cdas,zz)),'-','Color',c.das,'LineWidth',1.4,'DisplayName','DAS');
plot(zz,-20*log10(tgc_gain_at(Cdmas,zz)),'-','Color',c.dmas,'LineWidth',1.4,'DisplayName','DMAS');
plot(Cdas.tz_mm,Cdas.amp_rel_dB,'o','Color',c.das,'HandleVisibility','off');
plot(Cdmas.tz_mm,Cdmas.amp_rel_dB,'s','Color',c.dmas,'HandleVisibility','off');
grid on; xlabel('Depth (mm)'); ylabel('Peak amplitude re 30 mm (dB)');
title('Measured amplitude of the point targets'); legend('Location','south');
nexttile; hold on
plot(zz,20*log10(tgc_gain_at(Cdas,zz)),'-','Color',c.das,'LineWidth',1.4,'DisplayName','DAS');
plot(zz,20*log10(tgc_gain_at(Cdmas,zz)),'-','Color',c.dmas,'LineWidth',1.4,'DisplayName','DMAS');
plot(Cdas.tz_mm,Cdas.gain_dB,'o','Color',c.das,'HandleVisibility','off');
plot(Cdmas.tz_mm,Cdmas.gain_dB,'s','Color',c.dmas,'HandleVisibility','off');
grid on; xlabel('Depth (mm)'); ylabel('Gain g(z) (dB)'); title('TGC curves g(z) = 1 / amplitude(z)');
legend('Location','north');
save_fig(fig,'tgc_curves.png');
end

function fig_depth_amplitude(TA,tz)
c = plot_colors(); fig = figure('Position',[100 100 700 420]); hold on
[~,iref] = min(abs(tz-30));                                        % reference = target at the focus
for m = ["DAS" "DMAS"]
    col = c.(lower(char(m)));
    for t = [false true]
        sel = TA.Method==m & TA.TGC==t; y = TA.Peak_dB(sel); y = y - y(iref);
        if t, plot(tz,y,'--s','Color',col,'LineWidth',1.3,'DisplayName',m + " + TGC");
        else, plot(tz,y,'-o','Color',col,'LineWidth',1.3,'DisplayName',char(m)); end
    end
end
yline(0,'k:'); yline(-1,'k:'); yline(1,'k:');
grid on; xlabel('Target depth (mm)'); ylabel('Peak amplitude re 30 mm (dB)'); legend('Location','south');
title('Point-target amplitude against depth, with and without TGC');
save_fig(fig,'depth_amplitude.png');
end

function fig_depth_metrics(TA,tz)
c = plot_colors(); fig = figure('Position',[100 100 1000 650]); tiledlayout(2,2,'TileSpacing','compact');
cols = {'FWHM_mm','FWHM (mm)'; 'W20_mm','Width at -20 dB (mm)'; 'SLL_dB','Sidelobe level (dB)'; 'NF_dB','Noise floor (dB)'};
for q = 1:4
    nexttile; hold on
    for m = ["DAS" "DMAS"]
        col = c.(lower(char(m)));
        y0 = TA.(cols{q,1})(TA.Method==m & ~TA.TGC); y1 = TA.(cols{q,1})(TA.Method==m & TA.TGC);
        plot(tz,y0,'-o','Color',col,'LineWidth',1.3,'DisplayName',char(m));
        plot(tz,y1,'x','Color',col,'MarkerSize',10,'LineWidth',1.3,'DisplayName',m + " + TGC");
    end
    grid on; xlabel('Target depth (mm)'); ylabel(cols{q,2}); title(cols{q,2});
    if q == 1, legend('Location','north'); end
end
save_fig(fig,'depth_metrics.png');
end

function fig_phantomB(BB0,BB1,dr)
fig = figure('Position',[100 100 900 800]); tl = tiledlayout(2,2,'TileSpacing','compact');
items = {BB0.das,'DAS';BB0.dmas,'DMAS';BB1.das,'DAS + TGC';BB1.dmas,'DMAS + TGC'};
for q = 1:4
    nexttile; B = items{q,1};
    imagesc(B.x_mm,B.z_mm,B.db,[-dr 0]); colormap gray; axis image; title(items{q,2});
    xlabel('x (mm)'); ylabel('z (mm)');
end
cb = colorbar; cb.Layout.Tile = 'east'; cb.Label.String = 'dB';   % one colorbar for the whole layout
title(tl,'Phantom B, 128 channels: without and with TGC');
save_fig(fig,'phantomB_tgc.png');
end

function fig_speckle(sp)
c = plot_colors(); fig = figure('Position',[100 100 700 420]); hold on
plot(sp.z_mm,sp.das0,'-o','Color',c.das,'LineWidth',1.3,'DisplayName','DAS');
plot(sp.z_mm,sp.das1,'--o','Color',c.das,'LineWidth',1.3,'DisplayName','DAS + TGC');
plot(sp.z_mm,sp.dmas0,'-s','Color',c.dmas,'LineWidth',1.3,'DisplayName','DMAS');
plot(sp.z_mm,sp.dmas1,'--s','Color',c.dmas,'LineWidth',1.3,'DisplayName','DMAS + TGC');
yline(0,'k:'); grid on; xlabel('Depth (mm)'); ylabel('Mean speckle brightness re 30 mm (dB)');
title('Phantom B: speckle brightness against depth'); legend('Location','south');
save_fig(fig,'speckle_vs_depth.png');
end

function fig_validation(V)
c = plot_colors(); fig = figure('Position',[100 100 700 400]); hold on
plot(V.depths_mm,V.das.amp_dB_before,'-o','Color',c.das,'LineWidth',1.3,'DisplayName','DAS');
plot(V.depths_mm,V.das.amp_dB_after,'--o','Color',c.das,'LineWidth',1.3,'DisplayName','DAS + TGC');
plot(V.depths_mm,V.dmas.amp_dB_before,'-s','Color',c.dmas,'LineWidth',1.3,'DisplayName','DMAS');
plot(V.depths_mm,V.dmas.amp_dB_after,'--s','Color',c.dmas,'LineWidth',1.3,'DisplayName','DMAS + TGC');
yline(0,'k:'); grid on; xlabel('Validation target depth (mm)'); ylabel('Peak amplitude re first target (dB)');
title(sprintf('TGC validation on unseen targets (limit %.0f dB)',V.tol_dB)); legend('Location','south');
save_fig(fig,'tgc_validation.png');
end
