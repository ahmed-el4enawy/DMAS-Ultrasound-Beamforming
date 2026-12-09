function sll = sidelobe_level(x,p)
% Highest local maximum outside the main lobe, in dB relative to the main peak.
% Main lobe edges = first minimum on each side of the peak.
p = p(:).'; n = numel(p); [pk,i0] = max(p);
iL = i0; while iL>1 && p(iL-1)<p(iL), iL = iL-1; end
iR = i0; while iR<n && p(iR+1)<p(iR), iR = iR+1; end
loc = false(1,n); loc(2:n-1) = p(2:n-1)>=p(1:n-2) & p(2:n-1)>=p(3:n);
idx = 1:n; loc = loc & (idx<iL | idx>iR);
if ~any(loc), sll = -Inf; else, sll = 20*log10(max(p(loc))/pk); end
end
