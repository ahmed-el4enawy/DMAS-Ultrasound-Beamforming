function R = run_elements_contrast(varargin)
% RUN_ELEMENTS_CONTRAST  Contrast metrics (CNR, contrast ratio) against the number of receive channels.
%   R = run_elements_contrast                    N = 32, 64, 96, 128 on clean Phantom B
%   R = run_elements_contrast('Nlist',[64 128])
%
% The work division asks that the elements sweep of Stage 3 (Phantom A, resolution metrics) is repeated
% "with contrast metrics added through compute_metrics.m". This script does that on Phantom B:
% DAS and DMAS (Hann, f-number 1.5, 60 dB, DMAS band 0.5-2.5 fc) for every channel count, then
% compute_metrics(...,'B') gives CNR and contrast ratio of the two cysts (4 mm at 25 mm, 6 mm at 40 mm).
%
% Needs data/phantomB_clean_fs8.mat (RF at 8 fc, no upsampling) and the cyst list data/targets_cysts.mat.
% Output: results/stage5/results_elements_contrast.mat (+ .csv), figures/stage5/elements_contrast.png
% Run time: a few minutes (the pair-wise DMAS is run once for each channel count).
o = struct('Nlist',[32 64 96 128],'fnum',1.5,'apod','hann','dr',60,'band',[0.5 2.5]);
f3 = proj_path('results','stage3','results_dmas_phantomA.mat');       % use the Stage 3 settings if present
if exist(f3,'file')
    s3 = load(f3,'settings'); s3 = s3.settings;
    o.fnum = s3.fnum; o.apod = s3.apod; o.dr = s3.dr; o.band = s3.band;
end
for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k+1}; end    % explicit options win

src = proj_path('data','phantomB_clean_fs8.mat');
if ~exist(src,'file')
    error('run_elements_contrast: missing %s. Create the 8 fc datasets first (make_datasets_fs8).', src);
end
S = load(src); param = S.param;
fs_img = param.fs; dz = param.c/(2*fs_img); z = (12e-3:dz:55e-3).';     % same grid as Stage 3 Phantom B
fprintf('Phantom B, channels %s: beamforming %d x %d pixels...\n', mat2str(o.Nlist), numel(z), numel(param.xl));
out = beamform_phantom(S, z, o.fnum, o.apod, o.Nlist);
clear S

parts = cell(1,numel(o.Nlist));
for k = 1:numel(o.Nlist)
    Bd = make_bmode(out(k).das, param.xl, z, o.dr);
    Bm = make_bmode(dmas_filter(out(k).dmas, fs_img, param.fc, o.band), param.xl, z, o.dr);
    T  = compute_metrics(Bd, Bm, 'B');                                 % 4 rows: 2 cysts x (DAS, DMAS)
    T  = [table(repmat(o.Nlist(k),height(T),1),'VariableNames',{'N'}), T(:,{'Target','Method','CNR','CR_dB'})];
    parts{k} = T;
end
Tc = vertcat(parts{:});
disp(Tc);
settings = struct('Nlist',o.Nlist,'fnum',o.fnum,'apod',o.apod,'dr',o.dr,'band',o.band);
save(out_path('results','stage5','results_elements_contrast.mat'),'Tc','settings');
writetable(Tc, out_path('results','stage5','elements_contrast.csv'));

fig_elements_contrast(Tc, o.Nlist);
R = struct('Tc',Tc,'settings',settings);
fprintf('Elements sweep with contrast metrics done. Results: results/stage5, figure: figures/stage5/elements_contrast.png\n');
end

function fig_elements_contrast(Tc, Nlist)
col = struct('DAS',[0 0.447 0.741],'DMAS',[0.85 0.325 0.098]);
fig = figure('Position',[100 100 900 380]); tiledlayout(1,2,'TileSpacing','compact');
q = {'CNR','CNR (-)'; 'CR_dB','Contrast ratio (dB)'};
for p = 1:2
    nexttile; hold on
    for m = ["DAS" "DMAS"]
        for c = 1:2
            sel = Tc.Method == m & Tc.Target == c;
            ls = '-'; if c == 2, ls = '--'; end
            plot(Nlist, Tc.(q{p,1})(sel), [ls 'o'], 'Color', col.(char(m)), 'LineWidth', 1.3, ...
                 'DisplayName', sprintf('%s, cyst %d', char(m), c));
        end
    end
    grid on; xlabel('Receive channels N'); ylabel(q{p,2}); xticks(Nlist);
    if p == 1, legend('Location','best'); end
end
exportgraphics(fig, out_path('figures','stage5','elements_contrast.png'), 'Resolution', 150); close(fig);
end
