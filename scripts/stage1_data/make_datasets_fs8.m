% make_datasets_fs8.m - re-simulate Phantom A and B with the RF sampled at 8*fc
% (60.8 MHz) instead of 4*fc, so that DMAS can be formed without upsampling.
% Same phantoms (same seed), same probe and transmit settings as make_datasets.
% Writes NEW files only (the original 4*fc datasets are not touched):
%   data/phantom{A,B}_clean_fs8.mat  and  data/phantom{A,B}_snr{30,20,10}_fs8.mat
param = make_param();
param.fs = 8*param.fc;                                  % 60.8 MHz > 5 fc

% time-origin calibration at the new sampling rate (same method as
% test_arrival_time; result kept in param, data/timing.mat is not overwritten)
p1 = param; p1.t_off = 0; p1.xl = 0; [~,ch] = min(abs(p1.xe));
[rf1,t1] = generate_rf(0, p1.zf, 1, p1);
[~,i] = max(abs(hilbert(rf1(:,ch,1))));
param.t_off = t1(i) - (p1.dmax/p1.c + sqrt(p1.zf^2 + p1.xe(ch)^2)/p1.c);
fprintf('fs = %.1f MHz, t_off = %.4f us\n', param.fs/1e6, param.t_off*1e6);

[A,B] = make_phantoms(param, 1);                        % identical scatterers (same seed)
P = {A,B}; nm = {'A','B'};
for k = 1:2
    ph = P{k}; xs = ph.x; zs = ph.z; rc = ph.rc;
    tic; [rf,t,param] = generate_rf(xs,zs,rc,param);
    fprintf('Phantom %s simulated in %.1f min\n', nm{k}, toc/60);
    param.snr_db = Inf;
    save(proj_path('data',sprintf('phantom%s_clean_fs8.mat',nm{k})),'rf','t','param','xs','zs','rc','-v7.3');
    for snr = [30 20 10]
        rfn = add_noise(rf,snr,100+snr); pn = param; pn.snr_db = snr;
        save(proj_path('data',sprintf('phantom%s_snr%d_fs8.mat',nm{k},snr)),'rfn','t','pn','xs','zs','rc','-v7.3');
    end
    clear rf rfn
end
disp('fs8 datasets done');
