function out = beamform_phantom(S, z, fnum, apod, Nlist, blk)
% DAS and unfiltered DMAS of a whole phantom for several receive-channel counts.
% S     : dataset struct loaded from data/*.mat: (rf, t, param) for clean data,
%         (rfn, t, pn) for the noisy datasets - both are accepted
% z     : depth grid (m, column)
% Nlist : channel counts, e.g. [32 64 96 128]
% blk   : scan lines per block (default 13). Lines are independent, so working
%         in blocks gives exactly the same result with much less memory.
% out(k): .Nch, .das, .dmas (nz x nLines), .t_das, .t_dmas (beamforming time, s)
if nargin < 6, blk = 13; end
if isfield(S,'rfn'), S.rf = S.rfn; end         % noisy datasets store rfn / pn
if isfield(S,'pn'),  S.param = S.pn; end
param = S.param; nL = numel(param.xl); nz = numel(z);
out = struct('Nch',num2cell(Nlist),'das',zeros(nz,nL),'dmas',zeros(nz,nL),'t_das',0,'t_dmas',0);
for l0 = 1:blk:nL
    L = l0:min(l0+blk-1, nL);
    p = param; p.xl = param.xl(L);
    D = delay_channels(S.rf(:,:,L), S.t, p, z, fnum, apod);   % delays done once for all N
    for k = 1:numel(Nlist)
        [Ds,Ws] = select_channels(D, p, z, fnum, apod, Nlist(k));
        t = tic; out(k).das(:,L)  = das_beamform(Ds,Ws);          out(k).t_das  = out(k).t_das  + toc(t);
        t = tic; out(k).dmas(:,L) = dmas_beamform(Ds,Ws,'pairs'); out(k).t_dmas = out(k).t_dmas + toc(t);
    end
end
end
