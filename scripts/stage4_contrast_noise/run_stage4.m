function run_stage4(varargin)
% Stage 4 (Member 4): contrast metrics, cyst study, noise sweep.
% Uses the Stage 3 API from README_stage3: beamform_phantom, dmas_filter, make_bmode.
%   run_stage4                      defaults: 128 ch, f# 1.5, Hann, 60 dB, _fs8 data
%   run_stage4('use_fs8',false)     use the Stage 1 (4 fc) files with x2 upsampling
%   run_stage4('prefilter',true)    optional RF band-pass (0.4-1.6 fc) before beamforming
%   run_stage4('levels',{'clean'})  run only some noise levels
o = struct('use_fs8',true,'prefilter',false,'Nch',128,'fnum',1.5,'dr',60, ...
           'levels',{{'clean','snr30','snr20','snr10'}});
for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k+1}; end
L = o.levels; nL = numel(L);
snr_label = strrep(strrep(L,'snr',''),'clean','clean');
T = load(proj_path('data','targets_cysts.mat')); cy = T.cysts;         % cx, cz, r in meters
tz = [10 20 30 40 50];                                      % Phantom A on-axis targets (mm)

resA = cell(nL,2); resB = cell(nL,2); BBkeep = struct();   % {level, method}: DAS=1, DMAS=2
for li = 1:nL
    fprintf('=== level %s ===\n',L{li});
    RA = reconstruct('A',L{li},5e-3,o);   resA(li,:) = {metricsA(RA.das,tz), metricsA(RA.dmas,tz)};
    RB = reconstruct('B',L{li},12e-3,o);  resB(li,:) = {metricsB(RB.das,cy), metricsB(RB.dmas,cy)};
    if li==1 || strcmp(L{li},'snr10'), BBkeep.(L{li}) = RB; end
    clear RA RB
end

%% Acceptance check (Stage 4): DMAS narrower than DAS on clean Phantom A
fw = @(R) mean(R(:,1));
fprintf('\nAcceptance: clean Phantom A mean FWHM  DAS %.3f mm  DMAS %.3f mm  -> %s\n', ...
    fw(resA{1,1}),fw(resA{1,2}),ifelse(fw(resA{1,2})<fw(resA{1,1}),'PASS','FAIL'));

%% Print contrast table
for li = 1:nL
    for k = 1:2
        fprintf('%-6s cyst%d  DAS CNR %.2f CR %7.2f dB | DMAS CNR %.2f CR %7.2f dB\n',L{li},k, ...
            resB{li,1}(k,1),resB{li,1}(k,2),resB{li,2}(k,1),resB{li,2}(k,2));
    end
end

%% Figures
Bc = BBkeep.(L{1});
fig_cyst_images(Bc,cy);
fig_histograms(Bc,cy);
fig_noise(resA,resB,snr_label);
if isfield(BBkeep,'snr10'), fig_example(BBkeep.snr10,cy,o.dr); end

settings = o; 
save(out_path('results','stage4','results_cyst.mat'),'resB','Bc','cy','settings','L');       %#ok<*USENS>
save(out_path('results','stage4','results_noise.mat'),'resA','resB','L','snr_label','tz','cy','settings');
fprintf('Saved results/stage4/results_cyst.mat and results/stage4/results_noise.mat\n');
end

%% ---------------------------------------------------------------- reconstruction
function out = reconstruct(ph,level,zmin,o)
if o.use_fs8, f = proj_path('data',sprintf('phantom%s_%s_fs8.mat',ph,level));
else,         f = proj_path('data',sprintf('phantom%s_%s.mat',ph,level)); end
S = load(f);
if isfield(S,'rfn'), p = S.pn; fld = 'rfn'; else, p = S.param; fld = 'rf'; end
if o.prefilter, S.(fld) = prefilt(S.(fld),p); end
if o.use_fs8, fs_img = p.fs; else, fs_img = 2*p.fs; end
z = (zmin:p.c/(2*fs_img):55e-3).';
b = beamform_phantom(S,z,o.fnum,'hann',o.Nch);
out.das  = make_bmode(b.das,p.xl,z,o.dr);
out.dmas = make_bmode(dmas_filter(b.dmas,fs_img,p.fc),p.xl,z,o.dr);
end

function rf = prefilt(rf,p)
[b,a] = butter(4,[0.4 1.6]*p.fc/(p.fs/2));
sz = size(rf); rf = reshape(filtfilt(b,a,reshape(rf,sz(1),[])),sz);
end

%% ---------------------------------------------------------------- metrics
function R = metricsA(B,tz)                 % rows = targets; cols = FWHM, SLL, NF
R = zeros(numel(tz),3);
hasml = exist('sidelobe_level_ml','file')==2;
for k = 1:numel(tz)
    [p,xp] = lateral_profile(B.env,B.x_mm,B.z_mm,tz(k),0);
    w = abs(xp) <= 6;
    if hasml, sll = sidelobe_level_ml(xp(w),p(w)); else, sll = sidelobe_level(xp(w),p(w)); end
    R(k,:) = [fwhm(xp,p) sll noise_floor(xp,p,0)];
end
end

function R = metricsB(B,cy)                 % rows = cysts; cols = CNR, CR, mu_b, var_b, mu_c, var_c
R = zeros(numel(cy),6);
for k = 1:numel(cy)
    [inM,bgM] = make_roi(B.x_mm,B.z_mm,cy(k).cx*1e3,cy(k).cz*1e3,cy(k).r*1e3);
    [c,st] = cnr(B.env,inM,bgM);
    R(k,:) = [c contrast_ratio(B.env,inM,bgM) st.mu_b st.var_b st.mu_c st.var_c];
end
end

%% ---------------------------------------------------------------- figures
function fig_cyst_images(Bc,cy)
f = figure('Position',[50 50 1100 900]); names = {'DAS','DMAS'}; drs = [60 70]; t = linspace(0,2*pi,100);
for m = 1:2, for d = 1:2
    subplot(2,2,(d-1)*2+m); B = Bc.(lower(names{m}));
    imagesc(B.x_mm,B.z_mm,max(20*log10(B.env+eps),-drs(d)),[-drs(d) 0]); colormap gray; axis image; hold on
    for k = 1:numel(cy)
        c = [cy(k).cx cy(k).cz]*1e3; r = cy(k).r*1e3;
        plot(c(1)+0.65*r*cos(t),c(2)+0.65*r*sin(t),'g--'); 
        plot(c(1)+1.2*r*cos(t),c(2)+1.2*r*sin(t),'r--'); plot(c(1)+1.8*r*cos(t),c(2)+1.8*r*sin(t),'r--');
    end
    title(sprintf('%s, %d dB',names{m},drs(d))); xlabel('x (mm)'); ylabel('z (mm)'); colorbar
end, end
saveas(f,out_path('figures','stage4','cyst_images_60_70dB.png'));
end

function fig_histograms(Bc,cy)
f = figure('Position',[50 50 1000 400]); 
for k = 1:numel(cy)
    subplot(1,numel(cy),k); hold on
    for m = {'das','dmas'}
        B = Bc.(m{1}); [~,bgM] = make_roi(B.x_mm,B.z_mm,cy(k).cx*1e3,cy(k).cz*1e3,cy(k).r*1e3);
        v = B.env(bgM); mu = mean(v); sd = std(v);
        histogram(v/mu,40,'Normalization','pdf','FaceAlpha',0.5,'DisplayName', ...
            sprintf('%s: mean %.3g, var %.3g, mean/std %.2f',upper(m{1}),mu,sd^2,mu/sd));
    end
    xlabel('envelope / mean background'); ylabel('pdf'); title(sprintf('Background ring, cyst %d',k)); legend('Location','northeast');
end
saveas(f,out_path('figures','stage4','speckle_histograms.png'));
end

function fig_noise(resA,resB,lab)
n = size(resA,1); x = 1:n; col = {'b-o','r-s'}; nm = {'DAS','DMAS'};
f = figure('Position',[50 50 1200 700]);
sp = {'Phantom A: mean FWHM (mm)',1; 'Phantom A: mean SLL (dB)',2; 'Phantom A: mean noise floor (dB)',3};
for s = 1:3
    subplot(2,3,s); hold on
    for m = 1:2, y = cellfun(@(R) mean(R(:,sp{s,2})),resA(:,m)); plot(x,y,col{m},'DisplayName',nm{m}); end
    title(sp{s,1}); set(gca,'XTick',x,'XTickLabel',lab); xlabel('SNR (dB)'); legend
end
for k = 1:2
    subplot(2,3,3+k); hold on
    for m = 1:2, y = cellfun(@(R) R(k,1),resB(:,m)); plot(x,y,col{m},'DisplayName',nm{m}); end
    title(sprintf('Cyst %d: CNR',k)); set(gca,'XTick',x,'XTickLabel',lab); xlabel('SNR (dB)'); legend
end
subplot(2,3,6); hold on
for k = 1:2, for m = 1:2
    y = cellfun(@(R) R(k,2),resB(:,m)); plot(x,y,[ifelse(m==1,'b','r') ifelse(k==1,'-','--') 'o'],'DisplayName',sprintf('%s cyst %d',nm{m},k));
end, end
title('Contrast ratio (dB)'); set(gca,'XTick',x,'XTickLabel',lab); xlabel('SNR (dB)'); legend
saveas(f,out_path('figures','stage4','noise_sweep.png'));
end

function fig_example(B,cy,dr)
f = figure('Position',[50 50 1000 500]); nm = {'das','dmas'};
for m = 1:2
    subplot(1,2,m); imagesc(B.(nm{m}).x_mm,B.(nm{m}).z_mm,B.(nm{m}).db,[-dr 0]); colormap gray; axis image; colorbar
    title(sprintf('%s, Phantom B, SNR 10 dB',upper(nm{m}))); xlabel('x (mm)'); ylabel('z (mm)');
end
saveas(f,out_path('figures','stage4','example_snr10.png'));
end

function s = ifelse(c,a,b), if c, s = a; else, s = b; end, end
