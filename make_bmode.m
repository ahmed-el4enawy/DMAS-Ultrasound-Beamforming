function B = make_bmode(rfimg,x,z,dr,interp_fac)
% rfimg: beamformed RF (nz x nLines); x,z in meters.
% Output struct: env (linear, normalized to max), db (clipped), x_mm, z_mm.
if nargin<4, dr = 60; end
if nargin<5, interp_fac = 1; end
env = abs(hilbert(rfimg));                             % along depth
x = x(:).';
if interp_fac>1
    xi = linspace(x(1),x(end),(numel(x)-1)*interp_fac+1);
    env = interp1(x,env.',xi,'linear').'; x = xi;
end
env = env/max(env(:));
B.env = env; B.db = max(20*log10(env+eps),-dr); B.dr = dr;
B.x_mm = x*1e3; B.z_mm = z(:)*1e3;
end
