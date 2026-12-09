function w = width_at(x, p, lev_dB)
% Main-lobe width (same units as x) at lev_dB below the peak, e.g. -6, -20, -40.
% Walks out from the peak to the first crossing of the level on each side
% ("first cut-off", as in Matrone et al. 2015, Table II) and interpolates linearly.
% fwhm(x,p) is the special case lev_dB = -6.
x = x(:).'; p = p(:).'; [pk,i0] = max(p); h = pk*10^(lev_dB/20); n = numel(p);
iL = i0; while iL>1 && p(iL)>h, iL = iL-1; end
iR = i0; while iR<n && p(iR)>h, iR = iR+1; end
if p(iL)>h || p(iR)>h, w = NaN; return; end
xl = x(iL) + (h-p(iL))*(x(iL+1)-x(iL))/(p(iL+1)-p(iL));
xr = x(iR-1) + (h-p(iR-1))*(x(iR)-x(iR-1))/(p(iR)-p(iR-1));
w = xr - xl;
end
