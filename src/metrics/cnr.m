function [c,st] = cnr(env,inMask,bgMask)
% CNR  Contrast-to-noise ratio (Matrone et al. 2015):
%   CNR = |mu_b - mu_c| / sqrt(var_b + var_c)
% env : LINEAR envelope image (before log compression). Scale-invariant.
a = env(inMask); b = env(bgMask);
mu_c = mean(a); mu_b = mean(b);
v_c = var(a);   v_b = var(b);
c = abs(mu_b-mu_c)/sqrt(v_b+v_c);
st = struct('mu_c',mu_c,'var_c',v_c,'mu_b',mu_b,'var_b',v_b,'n_c',numel(a),'n_b',numel(b));
end
