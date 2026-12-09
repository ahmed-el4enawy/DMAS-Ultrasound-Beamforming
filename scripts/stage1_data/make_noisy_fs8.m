% make_noisy_fs8  Rebuild the noisy 8 fc datasets from the clean ones (a few seconds).
%   Needs data/phantom{A,B}_clean_fs8.mat. Writes data/phantom{A,B}_snr{30,20,10}_fs8.mat,
%   identical to the files written by make_datasets_fs8 (same add_noise call, same seeds 100+snr).
%   Use this instead of downloading the ~2.6 GB of noisy files.
nm = {'A','B'};
for k = 1:2
    src = proj_path('data',sprintf('phantom%s_clean_fs8.mat',nm{k}));
    S = load(src, 'rf', 't', 'param', 'xs', 'zs', 'rc');
    t = S.t; xs = S.xs; zs = S.zs; rc = S.rc;
    for snr = [30 20 10]
        out = proj_path('data',sprintf('phantom%s_snr%d_fs8.mat',nm{k}, snr));
        d = dir(out);   % skip only a real file (empty 0-byte placeholders from a failed upload are overwritten)
        if ~isempty(d) && d.bytes > 1e6, fprintf('%s exists, skipped\n', out); continue; end
        rfn = add_noise(S.rf, snr, 100+snr); pn = S.param; pn.snr_db = snr;
        save(out, 'rfn', 't', 'pn', 'xs', 'zs', 'rc', '-v7.3');
        fprintf('wrote %s\n', out);
    end
end
