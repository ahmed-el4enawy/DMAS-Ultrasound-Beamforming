function [A,B] = make_phantoms(param, seed)
% Phantom A: points + lateral pair.  Phantom B: speckle with 2 anechoic cysts.
% Fields: x, z (m), rc (reflectivity).  B also has .cysts (cx,cz,r in m).
A.x  = [0 0 0 0 0 8e-3 10e-3];
A.z  = [10 20 30 40 50 30 30]*1e-3;
A.rc = ones(1,7);
A.note = 'targets 1-5 on axis; 6-7 lateral pair 2 mm apart at 30 mm';

rng(seed);
lam   = param.c/param.fc;
latres = lam*param.zf/(param.Ntx*param.pitch);   % ~ lateral cell size
axres  = lam;                                    % ~ axial cell size (1-cycle pulse)
dens   = 10/(latres*axres);                      % scatterers per m^2 (>=10 per cell)
xr = [-16e-3 16e-3]; zr = [12e-3 55e-3];
Ns = round(dens*diff(xr)*diff(zr));
B.x  = xr(1) + diff(xr)*rand(1,Ns);
B.z  = zr(1) + diff(zr)*rand(1,Ns);
B.rc = randn(1,Ns);                              % Gaussian reflectivity
B.cysts = struct('cx',{-5e-3, 5e-3}, 'cz',{25e-3, 40e-3}, 'r',{2e-3, 3e-3});
for k = 1:numel(B.cysts)
    in = (B.x-B.cysts(k).cx).^2 + (B.z-B.cysts(k).cz).^2 < B.cysts(k).r^2;
    B.rc(in) = 0;                                % anechoic
end
fprintf('Phantom B: %d scatterers (%.0f per resolution cell)\n', Ns, dens*latres*axres);
end
