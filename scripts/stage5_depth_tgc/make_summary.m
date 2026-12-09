function S = make_summary()
% MAKE_SUMMARY  One table: change of DMAS relative to DAS for every metric and experiment.
%   S = make_summary
% Reads the saved results of Stages 3, 4 and 5 (run run_stage3, time_dmas_vs_das, run_stage4 and
% run_stage5 first; a missing results file is skipped with a warning) and writes
%   results/stage5/summary_dmas_vs_das.csv  and  .mat
%
% Columns: Experiment, Condition, Metric, DAS, DMAS, Change, Unit
%   Unit '%'  : Change = 100*(DMAS-DAS)/DAS        (widths, CNR)
%   Unit 'dB' : Change = DMAS-DAS                   (metrics already in dB: SLL, noise floor, CR, dip, peak)
%   Unit 'x'  : Change = DMAS/DAS                   (run time)
% For widths and the run time a negative / small change is better for DMAS; for SLL, NF, CR and the
% dip a negative change (more negative dB) is better. CNR: larger is better.
rows = cell(0,7);
fin = @(v) mean(v(isfinite(v)));                          % mean over finite values (SLL can be -Inf)

%% Point targets (Phantom A), 128 and 64 channels
f = proj_path('results','stage3','results_dmas_phantomA.mat');
if exist(f,'file')
    R = load(f,'BA','BD','BA64','BD64');
    pairs = {'128 ch',R.BA,R.BD; '64 ch',R.BA64,R.BD64};
    for q = 1:size(pairs,1)
        [T,dip] = compute_metrics(pairs{q,2},pairs{q,3},'A');
        e = 'Point targets (Phantom A, clean)'; c = pairs{q,1};
        for col = {'FWHM_mm','W20_mm','W40_mm'}
            rows = addrow(rows,e,c,['mean ' strrep(col{1},'_mm','') ' (mm)'], ...
                fin(T.(col{1})(T.Method=="DAS")),fin(T.(col{1})(T.Method=="DMAS")),'pct');
        end
        rows = addrow(rows,e,c,'mean SLL (dB)',fin(T.SLL_dB(T.Method=="DAS")),fin(T.SLL_dB(T.Method=="DMAS")),'dB');
        rows = addrow(rows,e,c,'lateral pair dip (dB)',dip.DAS,dip.DMAS,'dB');
    end
else, warning('make_summary: %s not found (run run_stage3).',f); end

%% Number of receive channels
f = proj_path('results','stage3','results_elements.mat');
if exist(f,'file')
    E = load(f,'Nsweep','FWHM','DIP','TIME');
    for k = 1:numel(E.Nsweep)
        e = 'Number of channels (Phantom A)'; c = sprintf('N = %d',E.Nsweep(k));
        rows = addrow(rows,e,c,'mean FWHM (mm)',fin(E.FWHM(:,k,1)),fin(E.FWHM(:,k,2)),'pct');
        rows = addrow(rows,e,c,'lateral pair dip (dB)',E.DIP(k,1),E.DIP(k,2),'dB');
    end
else, warning('make_summary: %s not found (run run_stage3).',f); end

%% Number of receive channels, contrast (Phantom B, run_elements_contrast)
f = proj_path('results','stage5','results_elements_contrast.mat');
if exist(f,'file')
    Q = load(f,'Tc');
    for n = unique(Q.Tc.N).'
        for k = unique(Q.Tc.Target).'
            s = Q.Tc(Q.Tc.N==n & Q.Tc.Target==k,:);
            e = sprintf('Number of channels (Phantom B, cyst %d)',k); c = sprintf('N = %d',n);
            rows = addrow(rows,e,c,'CNR',s.CNR(s.Method=="DAS"),s.CNR(s.Method=="DMAS"),'pct');
            rows = addrow(rows,e,c,'contrast ratio (dB)',s.CR_dB(s.Method=="DAS"),s.CR_dB(s.Method=="DMAS"),'dB');
        end
    end
else, warning('make_summary: %s not found (run run_elements_contrast).',f); end

%% Computational cost
f = proj_path('results','stage3','results_timing.mat');
if exist(f,'file')
    Q = load(f,'Tt');
    for k = 1:height(Q.Tt)
        e = 'Run time (beamforming step)'; c = sprintf('N = %d',Q.Tt.N(k));
        rows = addrow(rows,e,c,'time, pair-wise DMAS (s)',Q.Tt.t_DAS_s(k),Q.Tt.t_DMAS_s(k),'ratio');
        rows = addrow(rows,e,c,'time, O(N) DMAS (s)',Q.Tt.t_DAS_s(k),Q.Tt.t_DMASfast_s(k),'ratio');
    end
else, warning('make_summary: %s not found (run time_dmas_vs_das).',f); end

%% Contrast and noise sweep
f = proj_path('results','stage4','results_noise.mat');
if exist(f,'file')
    N = load(f,'resA','resB','snr_label');
    for li = 1:numel(N.snr_label)
        if strcmp(N.snr_label{li},'clean'), c = 'clean'; else, c = ['SNR ' N.snr_label{li} ' dB']; end
        a = N.resA{li,1}; d = N.resA{li,2};
        rows = addrow(rows,'Noise sweep (Phantom A)',c,'mean FWHM (mm)',fin(a(:,1)),fin(d(:,1)),'pct');
        rows = addrow(rows,'Noise sweep (Phantom A)',c,'mean SLL (dB)',fin(a(:,2)),fin(d(:,2)),'dB');
        rows = addrow(rows,'Noise sweep (Phantom A)',c,'mean noise floor (dB)',fin(a(:,3)),fin(d(:,3)),'dB');
        for k = 1:size(N.resB{li,1},1)
            a = N.resB{li,1}(k,:); d = N.resB{li,2}(k,:);
            e = sprintf('Contrast (Phantom B, cyst %d)',k);
            rows = addrow(rows,e,c,'CNR',a(1),d(1),'pct');
            rows = addrow(rows,e,c,'contrast ratio (dB)',a(2),d(2),'dB');
        end
    end
else, warning('make_summary: %s not found (run run_stage4).',f); end

%% Depth study and TGC
f = proj_path('results','stage5','results_depth.mat');
if exist(f,'file')
    D = load(f,'TA','TB');
    t0 = D.TA(~D.TA.TGC,:); tz = unique(t0.Target).';
    for z = tz
        sa = t0(t0.Target==z & t0.Method=="DAS",:); sd = t0(t0.Target==z & t0.Method=="DMAS",:);
        e = 'Depth study (Phantom A, no TGC)'; c = sprintf('z = %g mm',z);
        rows = addrow(rows,e,c,'FWHM (mm)',sa.FWHM_mm,sd.FWHM_mm,'pct');
        rows = addrow(rows,e,c,'SLL (dB)',sa.SLL_dB,sd.SLL_dB,'dB');
        rows = addrow(rows,e,c,'peak amplitude (dB re image max)',sa.Peak_dB,sd.Peak_dB,'dB');
    end
    for t = [false true]
        for k = unique(D.TB.Target).'
            s = D.TB(D.TB.Target==k & D.TB.TGC==t,:);
            c = 'no TGC'; if t, c = 'with TGC'; end
            e = sprintf('Depth study (Phantom B, cyst %d)',k);
            rows = addrow(rows,e,c,'CNR',s.CNR(s.Method=="DAS"),s.CNR(s.Method=="DMAS"),'pct');
            rows = addrow(rows,e,c,'contrast ratio (dB)',s.CR_dB(s.Method=="DAS"),s.CR_dB(s.Method=="DMAS"),'dB');
        end
    end
else, warning('make_summary: %s not found (run run_stage5).',f); end

S = cell2table(rows,'VariableNames',{'Experiment','Condition','Metric','DAS','DMAS','Change','Unit'});
disp(S);
writetable(S,out_path('results','stage5','summary_dmas_vs_das.csv'));
save(out_path('results','stage5','summary_dmas_vs_das.mat'),'S');
end

function rows = addrow(rows,e,c,m,a,d,kind)
% a, d must be scalars; a missing value becomes NaN so that every numeric column stays numeric.
a = scalar_or_nan(a,e,c,m); d = scalar_or_nan(d,e,c,m);
switch kind
    case 'pct',   ch = 100*(d-a)/a; u = '%';
    case 'dB',    ch = d-a;         u = 'dB';
    case 'ratio', ch = d/a;         u = 'x';
    otherwise,    error('make_summary: unknown kind %s',kind);
end
rows(end+1,:) = {e,c,m,a,d,ch,u};
end

function v = scalar_or_nan(v,e,c,m)
if isscalar(v) && isnumeric(v), v = double(v); return; end
warning('make_summary: %s / %s / %s: expected one value, got %d. Stored as NaN.', e, c, m, numel(v));
v = NaN;
end
