function test_contrast()
% Stage 4 synthetic tests: every line must end in PASS.
rng(1);
x = -10:0.05:10; z = 10:0.05:40; r = 3; cx = 0; cz = 25;
[inM,bgM] = make_roi(x,z,cx,cz,r);
pa = 0.05^2;                                         % pixel area mm^2
chk('ROI interior area',  nnz(inM)*pa, pi*(0.65*r)^2,       0.03);
chk('ROI ring area',      nnz(bgM)*pa, pi*((1.8*r)^2-(1.2*r)^2), 0.03);
chk('ROI no overlap',     nnz(inM & bgM), 0, 0.5);
[X,Z] = meshgrid(x,z); disc = hypot(X-cx,Z-cz) <= r;
% Test 1: Gaussian background 1+-0.1, dark disc 0.2+-0.1 -> CNR = 0.8/sqrt(0.02), CR = 20log10(0.2)
env = 1 + 0.1*randn(size(X)); env(disc) = 0.2 + 0.1*randn(nnz(disc),1);
chk('CNR  gaussian disc', cnr(env,inM,bgM), 0.8/sqrt(0.02), 0.05);
chk('CR   gaussian disc', contrast_ratio(env,inM,bgM), 20*log10(0.2), 0.3, true);
% Test 2: Rayleigh speckle, cyst = 0.1 * speckle -> CR = -20 dB, CNR = 0.9*m/sqrt(v*1.01)
sp = abs(randn(size(X)) + 1i*randn(size(X)));
env = sp; env(disc) = 0.1*sp(disc);
m = sqrt(pi/2); v = 2 - pi/2;
chk('CNR  speckle disc',  cnr(env,inM,bgM), 0.9*m/sqrt(v*1.01), 0.05);
chk('CR   speckle disc',  contrast_ratio(env,inM,bgM), -20, 0.3, true);
% Test 3: scale invariance
chk('CNR scale invariance', cnr(7*env,inM,bgM), cnr(env,inM,bgM), 1e-9);
end

function chk(name,got,want,tol,absTol)
if nargin<5, absTol = false; end
if absTol, ok = abs(got-want) <= tol; else, ok = abs(got-want) <= tol*max(abs(want),eps); end
fprintf('%-24s got %9.4f  want %9.4f  %s\n',name,got,want,ifelse(ok,'PASS','FAIL'));
end
function s = ifelse(c,a,b), if c, s = a; else, s = b; end, end
