function [F, T_C] = perStep(F, own, res)
%PERSTEP The loads of a bearing with a temperature for each of them.
%   [F, T_C] = gbd.size.perStep(F, own, res) takes the rows F [share, across, along] (N) of a bearing
%   and own = gbd.size.runningOf(res, key). A load that stays the same all mission is one row; the
%   temperatures T_C (a column, 0.1 degrees) follow the steps of the mission, so that row is repeated
%   for each step with the step's share of the time. T_C is [] without temperatures of its own.

T_C = [];
if isempty(own) || isempty(own.T)
    return
end
T_C = round(reshape(own.T, [], 1), 1);
steps = res.R.in.mission(:, 1);
if size(F, 1) == 1 && numel(T_C) == numel(steps)
    F = [steps / sum(steps), repmat(F(2:3), numel(steps), 1)];
end
if size(F, 1) ~= numel(T_C)
    T_C = [];
end
end
