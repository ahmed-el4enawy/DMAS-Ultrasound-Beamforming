function [inMask,bgMask] = make_roi(x_mm,z_mm,cx_mm,cz_mm,r_mm,fin,fbg)
% MAKE_ROI  Cyst interior mask and background ring mask on an image grid.
%   x_mm, z_mm : image axes in mm (as returned by make_bmode: B.x_mm, B.z_mm)
%   cx_mm,cz_mm,r_mm : cyst center and radius in mm
%   fin : interior = pixels with distance <= fin*r          (default 0.65)
%   fbg : ring     = pixels with fbg(1)*r <= distance <= fbg(2)*r (default [1.2 1.8])
% Masks are logical, size numel(z_mm) x numel(x_mm). Use the SAME masks for DAS and DMAS.
if nargin<6 || isempty(fin), fin = 0.65; end
if nargin<7 || isempty(fbg), fbg = [1.2 1.8]; end
[X,Z] = meshgrid(x_mm(:).', z_mm(:));
d = hypot(X-cx_mm, Z-cz_mm);
inMask = d <= fin*r_mm;
bgMask = d >= fbg(1)*r_mm & d <= fbg(2)*r_mm;
end
