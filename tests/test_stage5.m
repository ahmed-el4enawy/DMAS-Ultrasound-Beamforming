function test_stage5()
% TEST_STAGE5  Stage 5 checks. Every line ends in PASS or FAIL; the function errors if any line FAILS.
%   (0) acceptance check: every function of Stages 1-4 is called once on one dataset
%   (1) TGC: make_bmode is unchanged by default, tgc_curve / tgc_gain_at equalize synthetic targets
%   (2) compute_metrics on synthetic images with known answers
% Needs: setup_project; part (0) needs data/phantomA_clean_fs8.mat (or phantomA_clean.mat) and MUST.
ok = true;

%% (0) acceptance check of the Stage 1-4 packages
f8 = proj_path('data','phantomA_clean_fs8.mat'); f4 = proj_path('data','phantomA_clean.mat');
if     exist(f8,'file'), src = f8; elseif exist(f4,'file'), src = f4; else, src = ''; end
if isempty(src)
    fprintf('(0) SKIP  no Phantom A dataset in data/ (part 0 needs phantomA_clean_fs8.mat or phantomA_clean.mat)\n');
else
    m = matfile(src); param = m.param; t = m.t;
    lines = 41:51; rf = m.rf(:,:,lines);                    % 11 central scan lines, only these are read
    p2 = param; p2.xl = param.xl(lines);
    dz = param.c/(2*param.fs); z = (29e-3:dz:31e-3).';
    % Stage 1
    ok = chk('S1 make_param / make_phantoms', isstruct(make_param()) && isstruct(make_phantoms(param,1)), ok);
    p1 = param; p1.xl = 0; rf1 = generate_rf(0,30e-3,1,p1);
    ok = chk('S1 generate_rf (single target)', ndims(rf1) <= 3 && size(rf1,2) == param.Nelements, ok);
    ok = chk('S1 add_noise', isequal(size(add_noise(rf1,20,1)),size(rf1)), ok);
    % Stage 2
    [D,W] = delay_channels(rf,t,p2,z,1.5,'hann');
    ok = chk('S2 delay_channels size', isequal(size(D),[numel(z) numel(lines) param.Nelements]), ok);
    das = das_beamform(D,W); B = make_bmode(das,p2.xl,z,60);
    ok = chk('S2 das_beamform / make_bmode', isequal(size(das),[numel(z) numel(lines)]) && abs(max(B.env(:))-1) < 1e-12, ok);
    % Stage 3
    [Ds,Ws] = select_channels(D,p2,z,1.5,'hann',64);
    ok = chk('S3 select_channels', size(Ds,3) == 64 && isequal(size(Ws),size(Ds)), ok);
    y = dmas_beamform(Ds,Ws,'fast');
    ok = chk('S3 dmas_beamform', isequal(size(y),size(das)) && all(isfinite(y(:))), ok);
    r = rand(6,2,5); w = rand(6,2,5);
    ok = chk('S3 dmas_slow == dmas_beamform (small)', max(abs(dmas_slow(r,w)-dmas_beamform(r,w,'pairs')),[],'all') < 1e-10, ok);
    ok = chk('S3 dmas_filter', isequal(size(dmas_filter(y,8*param.fc,param.fc)),size(y)), ok);   % fs = 8 fc as in Stage 3
    S = struct('rf',rf,'t',t,'param',p2); o = beamform_phantom(S,z,1.5,'hann',32);
    ok = chk('S3 beamform_phantom', isequal(size(o.das),size(das)) && isequal(size(o.dmas),size(das)), ok);
    % metrics (Stage 1, 3)
    pr = []; xp = []; [pr,xp] = lateral_profile(B.env,B.x_mm,B.z_mm,30,0);
    ok = chk('S1 lateral_profile / fwhm / sidelobe_level / noise_floor', ...
        numel(pr) == numel(xp) && ~isempty(fwhm(xp,pr)) && ~isempty(sidelobe_level(xp,pr)) && isscalar(noise_floor(xp,pr,0)), ok);
    % fwhm cuts at exactly half the peak (-6.02 dB), so compare with width_at at -20*log10(2) dB
    wa = width_at(xp,pr,-20*log10(2)); wf = fwhm(xp,pr);
    ok = chk('S3 width_at (= fwhm at half peak) / sidelobe_level_ml', ...
        ((isnan(wa) && isnan(wf)) || abs(wa-wf) < 1e-9) && isscalar(sidelobe_level_ml(xp,pr)), ok);
    % Stage 4
    [inM,bgM] = make_roi(B.x_mm,B.z_mm,0,30,0.5);
    ok = chk('S4 make_roi / cnr / contrast_ratio', any(inM(:)) && any(bgM(:)) && isfinite(cnr(B.env,inM,bgM)) && isfinite(contrast_ratio(B.env,inM,bgM)), ok);
end

%% (1) TGC
rng(2);
x = (-10:0.3:10)*1e-3; z = (12e-3:0.05e-3:30e-3).'; rfimg = randn(numel(z),numel(x));
B0 = make_bmode(rfimg,x,z,60);
B1 = make_bmode(rfimg,x,z,60,1,[]);
ok = chk('make_bmode: TGC off by default (same result, no B.tgc field)', isequal(B0.env,B1.env) && ~isfield(B0,'tgc'), ok);
B2 = make_bmode(rfimg,x,z,60,1,3*ones(numel(z),1));
ok = chk('make_bmode: constant gain changes nothing (image is normalized)', max(abs(B2.env(:)-B0.env(:))) < 1e-12 && isfield(B2,'tgc'), ok);
g = linspace(1,4,numel(z)).'; B3 = make_bmode(rfimg,x,z,60,1,g);
e0 = abs(hilbert(rfimg)).*g; e0 = e0/max(e0(:));
ok = chk('make_bmode: gain vector multiplies every depth row', max(abs(B3.env(:)-e0(:))) < 1e-12, ok);

tz = [10 20 30 40 50]; a = [0.5 0.8 1.0 0.6 0.4];             % synthetic target amplitudes
Bs.x_mm = -10:0.05:10; Bs.z_mm = (5:0.05:55).'; [X,Z] = meshgrid(Bs.x_mm,Bs.z_mm);
env = zeros(size(X)); for k = 1:5, env = env + a(k)*exp(-((Z-tz(k)).^2 + X.^2)/(2*0.3^2)); end
Bs.env = env/max(env(:));
C = tgc_curve(Bs,tz,'test');
ok = chk('tgc_curve: gain is 0 dB at the focus and 1/amplitude elsewhere', ...
    abs(C.gain_dB(3)) < 1e-9 && max(abs(C.gain_dB(:) + 20*log10(a(:)/a(3)))) < 0.01, ok);
ok = chk('tgc_gain_at: equals the node gains and stays between them', ...
    max(abs(20*log10(tgc_gain_at(C,tz)) - C.gain_dB(:).')) < 1e-9 && ...
    all(tgc_gain_at(C,[15 25 35]) >= min(C.gain) & tgc_gain_at(C,[15 25 35]) <= max(C.gain)), ok);
amp_after = peak_amplitude(Bs,tz) .* tgc_gain_at(C,tz(:));
ok = chk('TGC equalizes the targets within 1 dB (synthetic)', 20*log10(max(amp_after)/min(amp_after)) < 1, ok);

%% (2) compute_metrics on synthetic images
sig = [0.30 0.20];                                               % lateral sigma of DAS and DMAS blobs (mm)
xs = -12:0.02:12; zs = (5:0.05:55).'; [X,Z] = meshgrid(xs,zs);
Bm = cell(1,2);
for m = 1:2
    e = zeros(size(X));
    for tzk = tz, e = e + exp(-((Z-tzk).^2/(2*0.3^2) + X.^2/(2*sig(m)^2))); end
    for xk = [8 10], e = e + exp(-((Z-30).^2/(2*0.3^2) + (X-xk).^2/(2*sig(m)^2))); end
    Bm{m} = struct('env',e/max(e(:)),'x_mm',xs,'z_mm',zs);
end
[T,dip] = compute_metrics(Bm{1},Bm{2},'A',tz);
fw = 2*sqrt(2*log(2))*sig;
okw = abs(T.FWHM_mm(T.Method=="DAS")  - fw(1)) < 0.02*fw(1) & abs(T.FWHM_mm(T.Method=="DMAS") - fw(2)) < 0.02*fw(2);
ok = chk('compute_metrics A: FWHM of Gaussian blobs, 10 rows (5 targets x 2 methods)', height(T) == 10 && all(okw), ok);
ok = chk('compute_metrics A: peak amplitude (all 0 dB) and pair dip (narrower blobs -> deeper dip)', ...
    all(abs(T.Peak_dB) < 1e-3) && isfinite(dip.DAS) && dip.DMAS < dip.DAS, ok);

rng(1); xb = -15:0.1:15; zb = (12:0.1:55).'; [Xb,Zb] = meshgrid(xb,zb);
cy = struct('cx',{-5e-3,5e-3},'cz',{25e-3,40e-3},'r',{2e-3,3e-3});
sp = abs(randn(size(Xb)) + 1i*randn(size(Xb))); Bb = cell(1,2); fac = [0.1 0.03];
for m = 1:2
    e = sp;
    for k = 1:2
        inside = hypot(Xb-cy(k).cx*1e3, Zb-cy(k).cz*1e3) <= cy(k).r*1e3;
        e(inside) = fac(m)*sp(inside);                           % cyst = fac x the speckle
    end
    Bb{m} = struct('env',e/max(e(:)),'x_mm',xb,'z_mm',zb);
end
TB = compute_metrics(Bb{1},Bb{2},'B',cy);
[inM,bgM] = make_roi(xb,zb,cy(1).cx*1e3,cy(1).cz*1e3,cy(1).r*1e3);
ok = chk('compute_metrics B: 4 rows, CNR equals cnr()', height(TB) == 4 && abs(TB.CNR(1) - cnr(Bb{1}.env,inM,bgM)) < 1e-12, ok);
ok = chk('compute_metrics B: darker cyst gives lower CR (DMAS factor 0.03 < DAS factor 0.1)', all(TB.CR_dB(TB.Method=="DMAS") < TB.CR_dB(TB.Method=="DAS")), ok);

if ~ok, error('test_stage5: some checks FAILED.'); end
fprintf('test_stage5: all checks PASSED\n');
end

function ok = chk(name,cond,ok)
if all(cond(:)), s = 'PASS'; else, s = 'FAIL'; ok = false; end
fprintf('%-84s %s\n',name,s);
end
