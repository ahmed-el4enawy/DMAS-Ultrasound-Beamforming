function rfimg = dmas_slow(D,W)
% Reference DMAS with three plain loops (pixel, i, j). Very slow: use it
% only on small data to check dmas_beamform. Same inputs/outputs as dmas_beamform.
[nz,nL,N] = size(D);
rfimg = zeros(nz,nL);
for z = 1:nz
    for l = 1:nL
        y = 0; den = 0;
        for i = 1:N-1
            for j = i+1:N
                si = W(z,l,i)*D(z,l,i);
                sj = W(z,l,j)*D(z,l,j);
                p  = si*sj;                          % multiply the pair
                y  = y + sign(p)*sqrt(abs(p));       % signed square root, then sum
                den = den + sqrt(W(z,l,i)*W(z,l,j)); % same normalization as dmas_beamform
            end
        end
        rfimg(z,l) = y / max(den,eps);
    end
end
end
