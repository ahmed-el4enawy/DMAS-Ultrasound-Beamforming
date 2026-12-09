function nf = noise_floor(x,p,xt,excl)
% Median level (dB re peak) of the normalized lateral profile farther than
% excl mm (default 3) from the target at xt (mm).
if nargin<4, excl = 3; end
x = x(:).'; p = p(:).'; m = abs(x-xt) > excl;
nf = median(20*log10(p(m)+eps));
end
