% test_dmas.m - Stage 3 checks
%  (0) acceptance: delayed-signal array has the documented size and order
%  (1) synthetic data: dmas_slow == dmas_beamform('pairs') == dmas_beamform('fast')
%  (2) real Phantom A data near the focus: same comparison
tol = 1e-10;   % allowed relative error (floating-point round-off only)
relerr = @(a,b) max(abs(a(:)-b(:))) / max(abs(b(:)));

%% (0) acceptance check of the Stage 2 package
S = load(proj_path('data','phantomA_clean.mat')); param = S.param;
dz = param.c/(2*param.fs);
z  = (29e-3:dz:31e-3).';                       % small depth window around the 30 mm target
lines = 41:51;                                 % 11 central scan lines (x = -1.5 .. +1.5 mm)
rf = S.rf(:,:,lines); p2 = param; p2.xl = param.xl(lines);
[D,W] = delay_channels(rf,S.t,p2,z,1.5,'hann');
ok0 = isequal(size(D),[numel(z) numel(lines) param.Nelements]) && isequal(size(W),size(D));
fprintf('(0) size(D) = %s  (depth x lines x channels)  -> %s\n', mat2str(size(D)), pf(ok0));

%% (1) synthetic data
rng(1);
Ds = randn(30,4,16);
Ws = rand(30,4,16) .* (rand(30,4,16) > 0.3);   % random weights, some channels switched off
r_slow = dmas_slow(Ds,Ws);
e1 = relerr(dmas_beamform(Ds,Ws,'pairs'), r_slow);
e2 = relerr(dmas_beamform(Ds,Ws,'fast'),  r_slow);
fprintf('(1) synthetic: pairs vs slow = %.1e, fast vs slow = %.1e -> %s\n', e1, e2, pf(e1<tol && e2<tol));

%% (2) real data, 128 channels
tic; r_slow = dmas_slow(D,W);            t_slow  = toc;
tic; r_pair = dmas_beamform(D,W,'pairs'); t_pair = toc;
tic; r_fast = dmas_beamform(D,W,'fast');  t_fast = toc;
e1 = relerr(r_pair,r_slow); e2 = relerr(r_fast,r_slow);
fprintf('(2) Phantom A (%d x %d pixels, 128 ch): pairs vs slow = %.1e, fast vs slow = %.1e -> %s\n', ...
        numel(z), numel(lines), e1, e2, pf(e1<tol && e2<tol));
fprintf('    time: slow %.3f s | pairs %.3f s | fast %.4f s\n', t_slow, t_pair, t_fast);

%% (3) select_channels: 128 channels must give exactly the Stage 2 weights
[Ds,Ws,idx] = select_channels(D,p2,z,1.5,'hann',128);
ok3 = isequal(Ds,D) && max(abs(Ws(:)-W(:))) < 1e-12;
[~,W64,idx64] = select_channels(D,p2,z,1.5,'hann',64);
c = find(p2.xl==0); xc = p2.xe(idx64(c,:));
ok3b = size(W64,3)==64 && abs(mean(xc)) < 1e-12;      % centre line: 64 elements, symmetric
fprintf('(3) select_channels: 128 ch == Stage 2 -> %s | 64 ch symmetric on centre line -> %s\n', pf(ok3), pf(ok3b));

%% (4) sidelobe_level_ml: same as sidelobe_level normally, correct on a split main-lobe top
x = -3:0.3:3;
pn = exp(-x.^2/0.3) + 0.01*exp(-(abs(x)-1.8).^2/0.05);           % normal lobe + sidelobes at -40 dB
[~,i0] = min(abs(x)); ps = pn; ps(i0) = 0.7;                       % dip at the top: two equal peaks at +-0.3
ok4 = abs(sidelobe_level_ml(x,pn) - sidelobe_level(x,pn)) < 1e-12 && ...
      abs(sidelobe_level_ml(x,ps) - 20*log10(max(ps(abs(x)>1))/max(ps))) < 1e-9;
fprintf('(4) sidelobe_level_ml: normal lobe %.1f dB (Stage 1: %.1f) | split top %.1f dB (Stage 1: %.1f) -> %s\n', ...
        sidelobe_level_ml(x,pn), sidelobe_level(x,pn), sidelobe_level_ml(x,ps), sidelobe_level(x,ps), pf(ok4));

function s = pf(ok), if ok, s = 'PASS'; else, s = 'FAIL'; end, end
