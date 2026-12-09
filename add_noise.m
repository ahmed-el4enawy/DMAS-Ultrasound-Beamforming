function rfn = add_noise(rf, snr_db, seed)
% White Gaussian noise; SNR = peak RF value / noise std (dB). Fixed seed.
if nargin < 3, seed = 1; end
rng(seed);
sigma = max(abs(rf(:))) * 10^(-snr_db/20);
rfn = rf + sigma*randn(size(rf));
end
