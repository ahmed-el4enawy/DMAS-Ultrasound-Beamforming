function cr = contrast_ratio(env,inMask,bgMask)
% CONTRAST_RATIO  CR = 20*log10(mean cyst / mean background), in dB, from the
% LINEAR envelope (before log compression). More negative = darker cyst.
cr = 20*log10(mean(env(inMask)) / mean(env(bgMask)));
end
