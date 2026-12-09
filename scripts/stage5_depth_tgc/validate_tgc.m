function V = validate_tgc(Cdas,Cdmas,varargin)
% VALIDATE_TGC  Check the TGC curves on point targets they were NOT fitted on.
%   V = validate_tgc(Cdas,Cdmas)
%   V = validate_tgc(Cdas,Cdmas,'depths_mm',[15 25 35 45],'band',[0.5 2.5],'fnum',1.5,'apod','hann','dr',60)
%
% A new Phantom with on-axis point targets at 15, 25, 35 and 45 mm is simulated with generate_rf
% (same probe, 8*fc sampling and time calibration as data/phantomA_clean_fs8.mat), beamformed with
% DAS and DMAS (128 channels, f-number 1.5, Hann) and imaged with and without TGC.
% Pass criterion (work division, Stage 5): after TGC the peak amplitudes of the targets agree
% within 1 dB (max - min). Point targets are deterministic, so no random seed is involved.
%
% V fields: depths_mm, and for 'das' and 'dmas': amp_dB_before, amp_dB_after (peak amplitude of each
% target, dB re the first target), spread_before_dB, spread_after_dB, pass; V.pass is true if both pass.
o = struct('depths_mm',[15 25 35 45],'band',[0.5 2.5],'fnum',1.5,'apod','hann','dr',60,'tol_dB',1);
for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k+1}; end

S0 = load(proj_path('data','phantomA_clean_fs8.mat'),'param'); param = S0.param;
d  = o.depths_mm(:).';
fprintf('Simulating validation targets at %s mm (generate_rf, 8 fc)...\n', mat2str(d));
tic; [rf,t,param] = generate_rf(zeros(size(d)), d*1e-3, ones(size(d)), param);
fprintf('  simulated in %.1f s\n', toc);
S = struct('rf',rf,'t',t,'param',param);

fs_img = param.fs; dz = param.c/(2*fs_img); z = (5e-3:dz:55e-3).';
out = beamform_phantom(S, z, o.fnum, o.apod, 128);
raw = struct('das',out.das, 'dmas',dmas_filter(out.dmas,fs_img,param.fc,o.band));
C   = struct('das',Cdas, 'dmas',Cdmas);

V = struct('depths_mm',d,'tol_dB',o.tol_dB);
names = {'das','dmas'};
for m = 1:2
    nm = names{m}; r = struct();
    B0 = make_bmode(raw.(nm), param.xl, z, o.dr);
    B1 = make_bmode(raw.(nm), param.xl, z, o.dr, 1, C.(nm));
    a0 = 20*log10(peak_amplitude(B0,d)); a1 = 20*log10(peak_amplitude(B1,d));
    a0 = a0 - a0(1); a1 = a1 - a1(1);                  % relative to the first target
    r.amp_dB_before = a0; r.amp_dB_after = a1;
    r.spread_before_dB = max(a0)-min(a0); r.spread_after_dB = max(a1)-min(a1);
    r.pass = r.spread_after_dB <= o.tol_dB;
    V.(nm) = r;
    fprintf('  %-4s peak spread: %.2f dB without TGC -> %.2f dB with TGC  (%s, limit %.1f dB)\n', ...
        upper(nm), r.spread_before_dB, r.spread_after_dB, ifelse(r.pass,'PASS','FAIL'), o.tol_dB);
end
V.pass = V.das.pass && V.dmas.pass;
end

function s = ifelse(c,a,b), if c, s = a; else, s = b; end, end
