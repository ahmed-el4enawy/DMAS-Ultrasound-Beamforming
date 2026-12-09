function p = out_path(varargin)
% out_path  Like proj_path, but also creates the parent folder if it is missing.
%   save(out_path('results','stage3','x.mat'), ...)
p = proj_path(varargin{:});
d = fileparts(p);
if ~isempty(d) && ~exist(d,'dir'), mkdir(d); end
end
