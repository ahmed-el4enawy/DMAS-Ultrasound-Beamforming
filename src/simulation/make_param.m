function param = make_param()
% Shared probe / imaging parameters (Stage 1). All units SI (m, s, Hz).
param = getparam('L11-5v');          % MUST probe: 128 el, pitch 0.3 mm, fc 7.6 MHz
param.c  = 1540;
param.fs = 4*param.fc;               % RF sampling (>= 2.5 fc needed by DMAS later)
param.attenuation = 0;
param.zf   = 30e-3;                  % transmit focal depth
param.Ntx  = 32;                     % active transmit elements per scan line
param.xe   = ((1:param.Nelements) - (param.Nelements+1)/2) * param.pitch;
param.xl   = (-45:45) * param.pitch; % 91 scan lines, +-13.5 mm, one per pitch
param.maxlat = 10e-3;                % speed-up: only scatterers within +-10 mm of a line are simulated
param.snr_db = Inf;                  % noise level of the dataset (Inf = none)
% transmit timing model (see generate_rf.m)
param.dmax    = sqrt(param.zf^2 + ((param.Ntx-1)/2*param.pitch)^2);
param.tau_ref = (param.dmax - param.zf)/param.c;
param.t_off   = 0;                   % measured by test_arrival_time.m
if exist(proj_path('data','timing.mat'),'file')
    T = load(proj_path('data','timing.mat')); param.t_off = T.t_off;
end
end
