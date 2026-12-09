function sll = sidelobe_level_ml(x,p)
% Highest local maximum outside the main lobe, in dB relative to the main peak.
% Same as sidelobe_level (Stage 1), except how the main lobe is found:
%   1) take the connected region around the peak that is above half the peak (-6 dB)
%   2) extend it on each side down to the first minimum.
% Reason: when the top of the main lobe has a small dip (two almost equal samples
% at the top, seen for DMAS with few channels far from the focus), sidelobe_level
% stops at that dip and reports the other half of the main lobe as a "sidelobe" at ~0 dB.
% For a main lobe without such a dip, both functions give exactly the same value.
p = p(:).'; n = numel(p); [pk,i0] = max(p); h = pk/2;
iL = i0; while iL>1 && p(iL-1)>=h, iL = iL-1; end      % step 1: -6 dB region
iR = i0; while iR<n && p(iR+1)>=h, iR = iR+1; end
while iL>1 && p(iL-1)<p(iL), iL = iL-1; end            % step 2: down to first minimum
while iR<n && p(iR+1)<p(iR), iR = iR+1; end
loc = false(1,n); loc(2:n-1) = p(2:n-1)>=p(1:n-2) & p(2:n-1)>=p(3:n);
idx = 1:n; loc = loc & (idx<iL | idx>iR);
if ~any(loc), sll = -Inf; else, sll = 20*log10(max(p(loc))/pk); end
end
