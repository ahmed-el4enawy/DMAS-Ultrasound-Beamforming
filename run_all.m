function run_all(varargin)
% RUN_ALL  Master script: reproduces every result, figure and table of the project with one command.
%   run_all                       run everything on the existing datasets in data/
%   run_all('build_data',true)    also simulate the datasets that are missing (slow: ~3 h for the 8 fc data)
%   run_all('validate',false)     skip the simulation of the TGC validation targets
%   run_all('report_figs',false)  skip the print-quality report figures (figures/report)
%   run_all('arrival_test',true)  also run test_arrival_time (re-simulates 5 targets, rewrites data/timing.mat)
%
% Order (the chain of the work division):
%   0. setup_project                       paths
%   1. datasets                            data/ (4 fc for Stage 2 and the tests, 8 fc for DMAS and Stages 3-5)
%   2. tests of every stage                test_metrics, test_dmas, test_contrast, test_stage5
%   3. Stage 2  run_stage2                 DAS baseline                      -> results/stage2, figures
%   4. Stage 3  run_stage3                 DMAS vs DAS, elements sweep       -> results/stage3, figures/stage3
%              time_dmas_vs_das            run time of DAS and DMAS          -> results/stage3
%              make_report_figures         print-quality report figures      -> figures/report
%   5. Stage 4  run_stage4                 CNR, CR, speckle, noise sweep     -> results/stage4, figures/stage4
%   6. Stage 5  run_stage5                 TGC and depth study               -> results/stage5, figures/stage5
%              run_elements_contrast       CNR, CR vs number of channels     -> results/stage5, figures/stage5
%              make_summary                DMAS vs DAS change, all metrics   -> results/stage5/summary_dmas_vs_das.csv
% Every step stops the run with an error if it fails. Settings: f-number 1.5, Hann, 128 channels, 60 dB.
o = struct('build_data',false,'validate',true,'report_figs',true,'arrival_test',false);
for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k+1}; end
root = fileparts(mfilename('fullpath'));
addpath(root); setup_project();                          % adds must/, src/, scripts/, tests/ and cd's to the root
T0 = tic; rec = cell(0,2);

%% 1. Datasets
d = @(f) exist(proj_path('data',f),'file') == 2;
snr = [30 20 10]; ph = {'A','B'};
have4 = d('phantomA_clean.mat') && d('phantomB_clean.mat');
have8 = d('phantomA_clean_fs8.mat') && d('phantomB_clean_fs8.mat');
if ~have4 || ~have8
    if ~o.build_data
        error(['run_all: clean datasets are missing in data/ (need phantom{A,B}_clean.mat and phantom{A,B}_clean_fs8.mat).\n' ...
               'Copy them into data/ or run run_all(''build_data'',true) (slow). See START_HERE.md.']);
    end
    if ~have4, rec = step(rec,'Datasets, 4 fc (make_datasets)','make_datasets'); end
    if ~have8, rec = step(rec,'Datasets, 8 fc (make_datasets_fs8)','make_datasets_fs8'); end
end
noisy_ok = true;
for p = ph, for s = snr, noisy_ok = noisy_ok && d(sprintf('phantom%s_snr%d_fs8.mat',p{1},s)); end, end
if ~noisy_ok, rec = step(rec,'Noisy 8 fc datasets (make_noisy_fs8)','make_noisy_fs8'); end

%% 2. Tests
rec = step(rec,'Stage 1 tests (test_metrics)','test_metrics');
if o.arrival_test, rec = step(rec,'Stage 1 arrival-time check (test_arrival_time)','test_arrival_time'); end
rec = step(rec,'Stage 3 tests (test_dmas)','test_dmas');
rec = step(rec,'Stage 4 tests (test_contrast)','test_contrast');
rec = step(rec,'Stage 5 tests (test_stage5)','test_stage5');

%% 3-6. Stages 2 to 5
rec = step(rec,'Stage 2: DAS baseline (run_stage2)','run_stage2');
rec = step(rec,'Stage 3: DMAS vs DAS (run_stage3)','run_stage3');
rec = step(rec,'Stage 3: run time (time_dmas_vs_das)','time_dmas_vs_das');
if o.report_figs, rec = step(rec,'Report figures (make_report_figures)','make_report_figures'); end
rec = step(rec,'Stage 4: contrast and noise (run_stage4)','run_stage4');
rec = step(rec,'Stage 5: TGC and depth study (run_stage5)',sprintf('run_stage5(''validate'',%d)',o.validate));
rec = step(rec,'Stage 5: elements sweep with contrast (run_elements_contrast)','run_elements_contrast');
rec = step(rec,'Summary table (make_summary)','make_summary');

%% Done
fprintf('\n================ run_all finished in %.1f min ================\n', toc(T0)/60);
for k = 1:size(rec,1), fprintf('  %-52s %8.1f s\n', rec{k,1}, rec{k,2}); end
fprintf('Results: results/stage2..5   Figures: figures/stage1..5, figures/report\n');
fprintf('Summary: results/stage5/summary_dmas_vs_das.csv\n');
end

function rec_ = step(rec_,name_,cmd_)
% Run one command (script or function) in its own workspace, with a header and the elapsed time.
% Unusual variable names on purpose: the scripts run by eval share this workspace, and some of them
% define t, name, ... themselves (a variable called log would also hide MATLAB's log function).
fprintf('\n=== %s ===\n', name_);
step_timer_ = tic;
eval([cmd_ ';']);
close all
rec_(end+1,:) = {name_, toc(step_timer_)};
end
