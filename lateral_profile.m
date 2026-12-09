function [prof,xp,zpk,xpk] = lateral_profile(env,x,z,zt,xt,dz_win,dx_win)
% env: linear envelope (rows=depth, cols=lateral); x,z in mm.
% Finds the peak near (xt,zt) and returns the lateral profile at the peak
% depth, normalized to 1 at the peak (linear amplitude).
if nargin<5 || isempty(xt), xt = 0; end
if nargin<6, dz_win = 1.5; end
if nargin<7, dx_win = 1.0; end
x = x(:).'; z = z(:);
rows = find(abs(z-zt) <= dz_win); cols = find(abs(x-xt) <= dx_win);
sub = env(rows,cols); [~,k] = max(sub(:));
[r,c] = ind2sub(size(sub),k); r = rows(r); c = cols(c);
prof = env(r,:)/env(r,c); xp = x; zpk = z(r); xpk = x(c);
end
