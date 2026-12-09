function run_stage2()
% Stage 2: DAS images + baseline table (FWHM, sidelobe, noise floor) + checks
fnum = 1.5; apod = 'hann'; dr = 60;
sll_halfwidth_mm = 6;   % sidelobes measured within |x| <= 6 mm of the on-axis target
% (excludes the lateral pair at x = 8 and 10 mm at z = 30 mm)

%% ---- Phantom A
S = load(proj_path('data','phantomA_clean.mat')); param = S.param; c = param.c;
dz = c/(2*param.fs); z = (5e-3:dz:55e-3).';
[D,W] = delay_channels(S.rf,S.t,param,z,fnum,apod);
das = das_beamform(D,W);
BA = make_bmode(das,param.xl,z,dr);
tz = [10 20 30 40 50]; res = zeros(5,6);   % z_true z_peak depth_err FWHM SLL NF
sym_ok = true;
for k = 1:5
    [p,xp,zpk] = lateral_profile(BA.env,BA.x_mm,BA.z_mm,tz(k),0);
    w = abs(xp) <= sll_halfwidth_mm;       % window used only for the sidelobe level
    res(k,:) = [tz(k) zpk zpk-tz(k) fwhm(xp,p) sidelobe_level(xp(w),p(w)) noise_floor(xp,p,0)];
    m = abs(xp)<=2; sym = max(abs(p(m)-fliplr(p(m)))); sym_ok = sym_ok && sym<0.1;
end
T = array2table(res,'VariableNames',{'z_true_mm','z_peak_mm','depth_err_mm','FWHM_mm','SLL_dB','NF_dB'});
disp(T);
depth_ok = all(abs(res(:,3)) <= dz*1e3);
fprintf('Depth check (within 1 sample = %.3f mm): %d | Symmetry check: %d\n',dz*1e3,depth_ok,sym_ok);

% lateral pair at 30 mm: dip between the two peaks
[p,xp] = lateral_profile(BA.env,BA.x_mm,BA.z_mm,30,8,1.5,1.0);
a = abs(xp-8)<=0.7; b = abs(xp-10)<=0.7; [pa,~]=max(p(a)); [pb,~]=max(p(b));
btw = xp>8 & xp<10; pair_dip_dB = 20*log10(min(p(btw))/min(pa,pb));
fprintf('Pair dip = %.1f dB (more negative = better resolved)\n',pair_dip_dB);

%% ---- Phantom B
SB = load(proj_path('data','phantomB_clean.mat')); zB = (12e-3:dz:55e-3).';
[DB,WB] = delay_channels(SB.rf,SB.t,SB.param,zB,fnum,apod);
BB = make_bmode(das_beamform(DB,WB),SB.param.xl,zB,dr);

%% ---- Figures + save
figure; imagesc(BA.x_mm,BA.z_mm,BA.db,[-dr 0]); colormap gray; axis image; colorbar; title('DAS - Phantom A'); xlabel('x (mm)'); ylabel('z (mm)');
figure; imagesc(BB.x_mm,BB.z_mm,BB.db,[-dr 0]); colormap gray; axis image; colorbar; title('DAS - Phantom B'); xlabel('x (mm)'); ylabel('z (mm)');
settings = struct('fnum',fnum,'apod',apod,'dr',dr,'sll_halfwidth_mm',sll_halfwidth_mm);
save(out_path('results','stage2','results_das_baseline.mat'),'T','BA','BB','settings','pair_dip_dB','depth_ok','sym_ok');
end