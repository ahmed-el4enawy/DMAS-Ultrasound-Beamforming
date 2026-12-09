% Stage 1: synthetic tests with known answers
x = -10:0.01:10;
% FWHM of Gaussian: 2*sqrt(2 ln2)*sigma
s = 0.5; g = exp(-x.^2/(2*s^2));
assert(abs(fwhm(x,g) - 2*sqrt(2*log(2))*s) < 0.01, 'fwhm test failed');
% Sidelobe: main Gaussian + sidelobes of 0.1 (-20 dB) at +-3 mm
s = 0.3; p = exp(-x.^2/(2*s^2)) + 0.1*exp(-(abs(x)-3).^2/(2*s^2));
assert(abs(sidelobe_level(x,p) - (-20)) < 0.7, 'sidelobe test failed');
% lateral_profile: synthetic envelope with one blob
xx = -10:0.1:10; zz = (0:0.05:60)';
env = exp(-((zz-30).^2/0.5 + (xx-0).^2/0.5));
[pr,~,zp] = lateral_profile(env,xx,zz,30.4); assert(abs(zp-30)<0.06 && max(pr)==1);
% add_noise: SNR check
r = sin(2*pi*(1:1e5)/20); n = add_noise(r,20,1)-r;
assert(abs(20*log10(max(abs(r))/std(n)) - 20) < 0.2, 'add_noise test failed');
disp('All Stage 1 metric tests PASSED');
