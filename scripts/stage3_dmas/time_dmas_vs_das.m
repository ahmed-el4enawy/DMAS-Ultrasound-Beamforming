function Tt = time_dmas_vs_das()
% Run time of DAS and DMAS against the number of receive channels (Stage 3, Measure).
% - Same image grid for every N: full depth 5-55 mm (60.8 MHz, 3949 samples) x 13 central scan lines.
% - Only the beamforming step is timed. The delays (delay_channels) and the channel
%   selection are shared by both methods, so they are done before the clock starts.
% - Each setting: 1 warm-up run (not timed) + 5 timed repeats, the median is reported.
% - Multiplications per pixel between channel signals: DAS none (it only adds),
%   DMAS N(N-1)/2 (one per pair). The 'fast' DMAS needs about 2N (N squares + 1 square of the sum).
Nlist = [16 32 64 128]; nrep = 5;
fnum = 1.5; apod = 'hann'; up = 1;
S = load(proj_path('data','phantomA_clean_fs8.mat')); param = S.param;   % RF at 8*fc
fs_img = up*param.fs; dz = param.c/(2*fs_img); z = (5e-3:dz:55e-3).';
L = 40:52;                                     % 13 central scan lines
p = param; p.xl = param.xl(L);
td = tic; D = delay_channels(S.rf(:,:,L), S.t, p, z, fnum, apod); t_delay = toc(td);
npix = numel(z)*numel(L);
fprintf('Grid: %d x %d = %d pixels. Delay step (shared, 128 ch): %.2f s\n', numel(z), numel(L), npix, t_delay);

t = zeros(numel(Nlist), 3);                    % columns: DAS, DMAS pairs, DMAS fast
for k = 1:numel(Nlist)
    [Ds,Ws] = select_channels(D, p, z, fnum, apod, Nlist(k));
    f = {@() das_beamform(Ds,Ws), @() dmas_beamform(Ds,Ws,'pairs'), @() dmas_beamform(Ds,Ws,'fast')};
    for m = 1:3
        f{m}();                                % warm-up
        r = zeros(nrep,1);
        for q = 1:nrep
            tq = tic; f{m}(); r(q) = toc(tq);
        end
        t(k,m) = median(r);
    end
end

N = Nlist(:);
Tt = table(N, t(:,1), t(:,2), t(:,3), t(:,2)./t(:,1), t(:,3)./t(:,1), ...
           zeros(size(N)), N.*(N-1)/2, 2*N, 1e9*t(:,1)/npix, 1e9*t(:,2)/npix, ...
    'VariableNames', {'N','t_DAS_s','t_DMAS_s','t_DMASfast_s','ratio_DMAS_DAS','ratio_fast_DAS', ...
                      'mult_DAS','mult_DMAS','mult_DMASfast','ns_per_pixel_DAS','ns_per_pixel_DMAS'});
fprintf('\n=== Timing, median of %d runs (beamforming only) ===\n', nrep);
disp(Tt);
writetable(Tt, out_path('results','stage3','timing_dmas_vs_das.csv'));

fig = figure('Position',[100 100 900 380]);
tiledlayout(1,2,'TileSpacing','compact');
nexttile;
loglog(N, t(:,1), 'o-', N, t(:,2), 's-', N, t(:,3), 'd-', 'LineWidth',1.3); hold on
loglog(N, t(end,2)*(N/N(end)).^2, 'k:', N, t(end,1)*(N/N(end)), 'k--');
grid on; xticks(N); xlabel('Receive channels N'); ylabel('Time (s)');
legend('DAS','DMAS (pairs)','DMAS (fast, O(N))','\propto N^2','\propto N','Location','northwest');
title(sprintf('Run time, %d pixels', npix));
nexttile;
semilogy(N, N.*(N-1)/2, 's-', N, 2*N, 'd-', 'LineWidth',1.3); grid on; xticks(N);
xlabel('Receive channels N'); ylabel('Multiplications per pixel');
legend('DMAS: N(N-1)/2','DMAS fast: ~2N','Location','northwest');
title('Signal multiplications (DAS: none)');
exportgraphics(fig,out_path('figures','stage3','timing_vs_channels.png'),'Resolution',150);

save(out_path('results','stage3','results_timing.mat'),'Tt','t_delay','npix','Nlist','nrep');
end
