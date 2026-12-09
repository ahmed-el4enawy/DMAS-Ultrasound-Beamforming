function [rf,t,param] = generate_rf(xs,zs,rc,param)
% Focused-transmit simulation with MUST, one transmit per scan line, all
% receive elements kept separate.
% Output rf: samples x channels x scan lines ; t: time vector (s)
% Timing model: transmit delays d_i = (dmax - dist_i)/c, so the focus is
% reached at dmax/c. Time to reach an on-line point at depth z is
%   t_tx(z) = (dmax + z - zf)/c  (+ param.t_off, measured in test_arrival_time)
N = param.Nelements; nL = numel(param.xl); c = param.c;
cells = cell(1,nL); nt = 0;
for l = 1:nL
    xf  = param.xl(l);
    act = abs(param.xe - xf) <= (param.Ntx-1)/2*param.pitch + 1e-9;
    d   = sqrt((param.xe-xf).^2 + param.zf^2);
    dl  = zeros(1,N); dl(act) = (max(d(act)) - d(act))/c;
    p = param; p.TXapodization = double(act);
    sel = abs(xs - xf) <= param.maxlat;
    if ~any(sel), cells{l} = zeros(1,N); continue; end
    cells{l} = simus(xs(sel).', zs(sel).', rc(sel).', dl, p);
    nt = max(nt, size(cells{l},1));
    if mod(l,10)==0, fprintf('line %d/%d\n', l, nL); end
end
rf = zeros(nt,N,nL);
for l = 1:nL, rf(1:size(cells{l},1),:,l) = cells{l}; end
t = (0:nt-1).'/param.fs;
end
