% Stage 1: simulate Phantom A and B (clean + SNR 30/20/10 dB). Slow for B.
if ~exist(proj_path('data'),'dir'), mkdir(proj_path('data')); end
param = make_param();                                  % uses data/timing.mat if present
[A,B] = make_phantoms(param, 1);
P = {A,B}; nm = {'A','B'};
for k = 1:2
    ph = P{k}; xs = ph.x; zs = ph.z; rc = ph.rc;
    [rf,t,param] = generate_rf(xs,zs,rc,param);
    param.snr_db = Inf;
    save(proj_path('data',sprintf('phantom%s_clean.mat',nm{k})),'rf','t','param','xs','zs','rc','-v7.3');
    for snr = [30 20 10]
        rfn = add_noise(rf,snr,100+snr); pn = param; pn.snr_db = snr;
        save(proj_path('data',sprintf('phantom%s_snr%d.mat',nm{k},snr)),'rfn','t','pn','xs','zs','rc','-v7.3');
    end
end
cysts = B.cysts; save(proj_path('data','targets_cysts.mat'),'A','cysts');
% sanity plot: scatterer map of Phantom B (cysts must be empty)
figure; sel = B.rc~=0; plot(B.x(sel)*1e3,B.z(sel)*1e3,'.','MarkerSize',1); axis ij equal; hold on
for c = B.cysts, th = linspace(0,2*pi); plot((c.cx+c.r*cos(th))*1e3,(c.cz+c.r*sin(th))*1e3,'r'); end
xlabel('x (mm)'); ylabel('z (mm)'); title('Phantom B scatterer map');
