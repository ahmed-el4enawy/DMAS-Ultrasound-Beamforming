function B = make_bmode(rfimg,x,z,dr,interp_fac,tgc_gain)
% rfimg: beamformed RF (nz x nLines); x,z in meters.
% dr: dynamic range in dB (default 60). interp_fac: lateral interpolation factor (default 1).
% tgc_gain (optional, default [] = OFF, so no earlier result changes): time gain compensation
%   applied to the linear envelope BEFORE normalization and log compression. Either
%     - a struct from tgc_curve (the gain is read at the image depths with tgc_gain_at), or
%     - a numeric vector with one linear gain per depth sample (nz values).
% Output struct: env (linear, normalized to max), db (clipped), x_mm, z_mm.
%   B.tgc = true is added only when a gain was applied.
if nargin<4 || isempty(dr), dr = 60; end
if nargin<5 || isempty(interp_fac), interp_fac = 1; end
if nargin<6, tgc_gain = []; end
env = abs(hilbert(rfimg));                             % along depth
x = x(:).';
if interp_fac>1
    xi = linspace(x(1),x(end),(numel(x)-1)*interp_fac+1);
    env = interp1(x,env.',xi,'linear').'; x = xi;
end
if ~isempty(tgc_gain)
    if isstruct(tgc_gain), g = tgc_gain_at(tgc_gain, z(:)*1e3);
    else,                  g = tgc_gain(:); end
    if numel(g) ~= size(env,1)
        error('make_bmode: the TGC gain has %d values but the image has %d depth samples.', numel(g), size(env,1));
    end
    env = env .* g;                                    % one gain per row (depth)
end
env = env/max(env(:));
B.env = env; B.db = max(20*log10(env+eps),-dr); B.dr = dr;
B.x_mm = x*1e3; B.z_mm = z(:)*1e3;
if ~isempty(tgc_gain), B.tgc = true; end
end
