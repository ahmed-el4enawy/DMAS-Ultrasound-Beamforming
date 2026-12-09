function [Ds,Ws,idx] = select_channels(D,param,z,fnum,apod,Nch)
% Keep only the Nch receive elements nearest to each scan line and recompute
% the aperture weights for them.
% D      : delayed signals from delay_channels, nz x nLines x 128
% param  : parameter struct (param.xl = positions of the scan lines in D)
% Ds, Ws : nz x nLines x Nch (same order as D: depth x lines x channels)
% idx    : nLines x Nch, element numbers used for every line
%
% Active half-aperture at depth z = min( z/(2 fnum) , Nch*pitch/2 ):
%   shallow -> the f-number limits the aperture (as in Stage 2)
%   deep    -> the Nch channels limit it
% The Hann window is stretched over this active aperture, so it always tapers
% to zero at the aperture edge. With Nch = 128 this gives exactly the Stage 2 weights.
[nz,nL,~] = size(D); z = z(:); xe = param.xe(:).';
Ds = zeros(nz,nL,Nch); Ws = Ds; idx = zeros(nL,Nch);
half = min(z/(2*fnum), Nch*param.pitch/2);         % nz x 1
for l = 1:nL
    [~,order] = sort(abs(xe - param.xl(l)));        % elements sorted by distance to the line
    id = sort(order(1:Nch)); idx(l,:) = id;         % nearest Nch, back in element order
    dx = xe(id) - param.xl(l);                      % 1 x Nch
    inside = abs(dx) <= half;                       % nz x Nch
    switch apod
        case 'rect', w = double(inside);
        case 'hann', w = inside .* (0.5*(1+cos(pi*dx./half)));
        otherwise, error('apod must be rect or hann');
    end
    Ds(:,l,:) = D(:,l,id);
    Ws(:,l,:) = reshape(w,nz,1,Nch);
end
end
