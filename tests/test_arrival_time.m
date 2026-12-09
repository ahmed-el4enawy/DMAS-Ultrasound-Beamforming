% Stage 1 check: echo arrival time, and calibration of the time origin.
param = make_param(); param.t_off = 0; param.xl = 0;      % one scan line only
depths = [10 20 30 40 50]*1e-3;
[~,ch] = min(abs(param.xe));                               % element nearest the axis
obs = zeros(size(depths));
for k = 1:numel(depths)
    [rf,t] = generate_rf(0, depths(k), 1, param);
    [~,i] = max(abs(hilbert(rf(:,ch,1)))); obs(k) = t(i);
end
pred = (param.dmax + depths - param.zf)/param.c + sqrt(depths.^2 + param.xe(ch)^2)/param.c;
t_off = obs(depths==param.zf) - pred(depths==param.zf);
if ~exist(proj_path('data'),'dir'), mkdir(proj_path('data')); end
save(proj_path('data','timing.mat'),'t_off');
% after removing the known constant transmit offset, arrival should be 2z/c
arr = obs - t_off - param.tau_ref;
err_samples = (arr - 2*depths/param.c)*param.fs;
fprintf('t_off = %.3f us\n', t_off*1e6);
for k = 1:numel(depths)
    fprintf('z=%2d mm  arrival-2z/c = %+.2f samples\n', depths(k)*1e3, err_samples(k));
end
assert(all(abs(err_samples) <= 1.5), 'Arrival-time check FAILED');
disp('Arrival-time check PASSED');
