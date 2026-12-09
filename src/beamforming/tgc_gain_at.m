function g = tgc_gain_at(C,z_mm)
% TGC_GAIN_AT  Linear TGC gain g(z) at the depths z_mm, from a tgc_curve struct.
%   g = tgc_gain_at(C,z_mm)   z_mm: depths in mm (any shape); g has the same shape.
% The gain is interpolated with pchip in dB between the target depths and is held constant
% (equal to the gain of the first / last target) outside the measured range.
zq = min(max(z_mm, C.tz_mm(1)), C.tz_mm(end));
g  = 10.^(interp1(C.tz_mm, C.gain_dB, zq, 'pchip')/20);
end
