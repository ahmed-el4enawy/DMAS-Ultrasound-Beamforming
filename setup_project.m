function setup_project()
% setup_project  Run this ONCE per MATLAB session, from anywhere:
%   >> run('<path>/dmas_project/setup_project.m')   or   cd dmas_project; setup_project
% It adds every code folder to the MATLAB path and moves into the project root.
% All scripts find data/, results/ and figures/ through proj_path(), so after this
% they work from any current folder.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'must'));                 % MUST toolbox (third party, unchanged)
addpath(genpath(fullfile(root,'src')));         % our functions (simulation, beamforming, metrics, utils)
addpath(genpath(fullfile(root,'scripts')));     % stage scripts
addpath(fullfile(root,'tests'));                % tests
cd(root);
fprintf('DMAS project ready: %s\n', root);
end
