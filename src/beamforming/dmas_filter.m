function [y,sos,g] = dmas_filter(x,fs,fc,band,order)
% Band-pass filter for the DMAS output, applied along depth (each column = one scan line).
% x     : beamformed DMAS lines, nz x nLines
% fs    : sampling frequency of the lines along depth (Hz)
% fc    : probe center frequency (Hz)
% band  : [low high] cut-offs as multiples of fc. Default [0.5 2.5]:
%         the paper used 6-30 MHz for a 12 MHz probe = 0.5 fc to 2.5 fc.
% order : Butterworth order (default 4).
% The filter is run forward and backward (filtfilt), so it has zero phase:
% the targets do not move in depth.
if nargin < 4 || isempty(band), band = [0.5 2.5]; end
if nargin < 5, order = 4; end
f = band * fc;
if f(2) >= fs/2      % build step 4: sampling-frequency check
    error('dmas_filter: upper cut-off %.1f MHz >= Nyquist %.1f MHz. Upsample the RF first.', ...
          f(2)/1e6, fs/2e6);
end
[zz,pp,kk] = butter(order, f/(fs/2), 'bandpass');
[sos,g] = zp2sos(zz,pp,kk);                   % second-order sections: numerically stable
y = filtfilt(sos, g, x);
end
