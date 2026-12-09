function rfimg = das_beamform(D,W)
% Sum delayed channels with weights; divide by sum of weights so brightness
% does not change with the number of active elements. Output nz x nLines.
rfimg = sum(D.*W,3) ./ max(sum(W,3),eps);
end
