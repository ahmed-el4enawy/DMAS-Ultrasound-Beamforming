function p = proj_path(varargin)
% proj_path  Absolute path inside the project, independent of the current folder.
%   proj_path('data','phantomA_clean_fs8.mat')  -> <root>/data/phantomA_clean_fs8.mat
%   proj_path('results','stage3')               -> <root>/results/stage3
% This file lives in <root>/src/utils, so the root is two folders up.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
p = fullfile(root, varargin{:});
end
