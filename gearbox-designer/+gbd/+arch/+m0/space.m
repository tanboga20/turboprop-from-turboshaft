function X = space(S)
%SPACE The tooth sets of M0 with the stages they need, for a search over modules and widths.
%   X = gbd.arch.m0.space(S) is the handle space of the architecture (gbd.arch.catalog); S
%   holds the parameter values. X has the fields
%     in      the sizing inputs of the architecture
%     stages  1xS cell: the different stage sets of each stage as gbd.goal.grid takes them, a
%             struct of columns, with v_max, the pitch line speed limit [m/s]
%     P       KxS: the stage sets each of the K tooth sets of the gearbox consists of
%     teeth   teeth(k): tooth set k as the handles build and points take it
%     N       KxP: its planet counts (Kx0 without planets)
%     u       Kx1: the ratio of its first stage (1 with one stage)
%     ratio, hunt   Kx1: its overall ratio, and whether every mesh it reads hunts

in = gbd.arch.baseInputs(S);
t = toothSets(gbd.arch.m0.ranges(), in);
K = numel(t);
one = ones(K, 1);
st = struct('kind', 'parallel', 'z1', reshape([t.z1], [], 1), 'z2', reshape([t.z2], [], 1), ...
    'beta', gbd.arch.stage.helixAngle('helical'), 'T', in.T_PT * one, 'n', in.n_PT * one, 'paths', 1, ...
    'pinions', 1, 'gears', 1, 'last', true, 'v_max', vMax(), ...
    'shafts', struct('name', 'd_in', 'gear', 'd1', 'T', in.T_PT * one, ...
    'n', in.n_PT * one));
X = struct('in', in, 'stages', {{st}}, 'P', (1:K).', 'teeth', @(k) t(k), 'N', zeros(K, 0), 'u', one, ...
    'ratio', reshape([t.u], [], 1), 'hunt', reshape([t.hunt], [], 1));
end
