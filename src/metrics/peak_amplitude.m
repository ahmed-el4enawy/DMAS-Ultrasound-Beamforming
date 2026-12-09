function [amp,zpk] = peak_amplitude(B,tz,xt,dz_win,dx_win)
% PEAK_AMPLITUDE  Peak of the linear envelope near each on-axis point target.
%   [amp,zpk] = peak_amplitude(B,tz)
%   B    : B-mode struct from make_bmode (B.env linear, B.x_mm, B.z_mm)
%   tz   : target depths (mm)
%   xt   : lateral position of the targets (mm), default 0
%   amp  : envelope peak of every target, relative to the image maximum (B.env is
%          normalized to its maximum, so only ratios between targets are meaningful)
%   zpk  : depth of each peak (mm)
% The search window is the same as in lateral_profile (+-1.5 mm in depth, +-1 mm laterally).
if nargin<3 || isempty(xt), xt = 0; end
if nargin<4 || isempty(dz_win), dz_win = 1.5; end
if nargin<5 || isempty(dx_win), dx_win = 1.0; end
x = B.x_mm(:).'; z = B.z_mm(:);
tz = tz(:);
amp = zeros(numel(tz),1); zpk = amp;
for k = 1:numel(tz)
    rows = find(abs(z-tz(k)) <= dz_win); cols = find(abs(x-xt) <= dx_win);
    if isempty(rows) || isempty(cols)
        error('peak_amplitude: no image pixels near the target at z = %g mm.', tz(k));
    end
    sub = B.env(rows,cols);
    [amp(k),i] = max(sub(:));
    r = mod(i-1,size(sub,1)) + 1;                       % row of the maximum inside the window
    zpk(k) = z(rows(r));
end
end
