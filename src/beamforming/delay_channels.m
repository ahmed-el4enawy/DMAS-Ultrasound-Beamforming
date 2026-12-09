function [D,W] = delay_channels(rf,t,param,z,fnum,apod)
% rf: samples x channels x lines ; t: time vector ; z: image depths (m, column)
% D : delayed RF, size  nz x nLines x nChannels  (depth x scan lines x channels)
% W : aperture weights, same size (dynamic receive aperture, f-number fnum,
%     apod = 'rect' or 'hann').  DAS = sum(D.*W,3).
[~,N,nL] = size(rf); z = z(:); nz = numel(z); c = param.c; xe = param.xe(:).';
D = zeros(nz,nL,N); W = zeros(nz,nL,N);
ttx = (param.dmax + z - param.zf)/c + param.t_off;     % nz x 1, transmit time to pixel
for l = 1:nL
    dx  = xe - param.xl(l);                            % 1 x N
    tau = ttx + sqrt(dx.^2 + z.^2)/c;                  % nz x N round-trip time
    for i = 1:N
        D(:,l,i) = interp1(t, rf(:,i,l), tau(:,i), 'spline', 0);
    end
    half = z/(2*fnum);                                 % half active aperture at each depth
    inside = abs(dx) <= half;                          % nz x N
    switch apod
        case 'rect', w = double(inside);
        case 'hann', w = inside .* (0.5*(1+cos(pi*dx./half)));
        otherwise, error('apod must be rect or hann');
    end
    W(:,l,:) = reshape(w,nz,1,N);
end
end
