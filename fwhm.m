function w = fwhm(x,p)
% Main-lobe width (mm) at half of the peak amplitude (-6 dB), linear interpolation.
x = x(:).'; p = p(:).'; [pk,i0] = max(p); h = pk/2; n = numel(p);
iL = i0; while iL>1 && p(iL)>h, iL = iL-1; end
iR = i0; while iR<n && p(iR)>h, iR = iR+1; end
if p(iL)>h || p(iR)>h, w = NaN; return; end
xl = x(iL) + (h-p(iL))*(x(iL+1)-x(iL))/(p(iL+1)-p(iL));
xr = x(iR-1) + (h-p(iR-1))*(x(iR)-x(iR-1))/(p(iR)-p(iR-1));
w = xr - xl;
end
