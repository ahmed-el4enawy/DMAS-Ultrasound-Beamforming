function rfimg = dmas_beamform(D,W,method)
% DMAS (Delay-Multiply-And-Sum) beamforming, Matrone et al. 2015.
%
% D, W   : delayed signals and aperture weights from delay_channels,
%          size nz x nLines x nChannels (depth x scan lines x channels).
% method : 'pairs' (default) loop over channel i, multiply it with all
%                  channels j > i at once  (Stage 3, build step 2)
%          'fast'  same result in O(N) using the identity
%                  sum_{i<j} a_i a_j = ((sum a)^2 - sum a^2) / 2
% rfimg  : nz x nLines. NOT band-pass filtered yet (the filter is the next step).
%
% For every pair i < j:  y = y + sign(s_i s_j) .* sqrt(|s_i s_j|),  s_i = w_i .* D_i
% The result is divided by sum_{i<j} sqrt(w_i w_j), so brightness does not
% depend on how many elements are active (same idea as das_beamform, which
% divides by sum(W)).

if nargin < 3, method = 'pairs'; end
S = D .* W;                                   % apodized channel signals
N = size(S,3);
den = (sum(sqrt(W),3).^2 - sum(W,3)) / 2;     % sum over pairs of sqrt(w_i w_j)

switch method
    case 'pairs'
        y = zeros(size(S,1), size(S,2));
        for i = 1:N-1
            p = S(:,:,i) .* S(:,:,i+1:N);     % channel i times every channel j > i
            y = y + sum(sign(p) .* sqrt(abs(p)), 3);
        end
    case 'fast'
        a = sign(S) .* sqrt(abs(S));          % signed square root of each channel
        y = (sum(a,3).^2 - sum(a.^2,3)) / 2;  % = sum over pairs of a_i a_j
    otherwise
        error('method must be ''pairs'' or ''fast''');
end
rfimg = y ./ max(den, eps);
end
