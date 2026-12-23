function q = spec(S, varargin)
%SPEC What a design is searched for: the goal and its conditions, from the inputs.
%   q = gbd.goal.spec(S) from the parameter values S (gbd.params.Registry toStruct)
%   q = gbd.goal.spec(S, 'goal', 'efficiency', ...) with fields of q replaced
%
%   Fields of q:
%     goal       the goal (gbd.goal.catalog)
%     mass_pct   how much heavier than the lightest design it may be [%]; Inf without a limit
%     eta_min    smallest efficiency at the maximum continuous power [%]
%     life_min   shortest time to the first overhaul [h]
%     D_max, L_max   largest diameter and length of the housing envelope [mm]
%     size       what counts as size: 'diameter', 'length' or 'offset'
%     dry_min, dry_pct   minutes the gearbox has to run without oil, and the power then, in
%                percent of the maximum continuous power
%     weights    of a combined goal, a struct with one weight per goal (gbd.goal.mix)
%   A condition that is not given is NaN. S without these inputs (a project or script of an
%   earlier version) asks for the lightest design without conditions.

take = @(f, default) valueOf(S, f, default);
q = struct('goal', char(take('objective', 'min_mass')), 'mass_pct', take('goal_mass_pct', 50), ...
    'eta_min', take('goal_eta_min_pct', NaN), 'life_min', take('goal_life_min_h', NaN), ...
    'D_max', take('goal_D_max_mm', NaN), 'L_max', take('goal_L_max_mm', NaN), ...
    'dry_min', take('goal_dry_min', NaN), 'dry_pct', take('goal_dry_pct', NaN), ...
    'size', char(take('goal_size', 'diameter')), 'weights', struct());
if strcmp(q.goal, 'min_mass')
    q.goal = 'mass';
end
if strcmp(char(take('goal_mass_mode', 'limited')), 'free')
    q.mass_pct = Inf;
end
kind = char(take('goal_mix', 'operating'));
if strcmp(kind, 'own')
    ids = {'mass', 'efficiency', 'overhaul', 'size', 'cost', 'margin', 'quiet'};
    for k = 1:numel(ids)
        w = take(['goal_w_' ids{k}], NaN);
        if ~isnan(w) && w > 0
            q.weights.(ids{k}) = w;
        end
    end
else
    q.weights = gbd.goal.weights(kind).w;
end
for k = 1:2:numel(varargin)
    if ~isfield(q, varargin{k})
        error('gbd:goal:spec', 'spec: unknown field "%s".', varargin{k});
    end
    q.(varargin{k}) = varargin{k + 1};
end
end

function v = valueOf(S, f, default)
v = default;
if isfield(S, f) && ~isempty(S.(f))
    v = S.(f);
end
end
