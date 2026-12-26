function c = choices(opts, res)
%CHOICES What a part plan is built with where the search of the design leaves it open.
%   c = gbd.cad.plan.choices(opts, res): opts the options of gbd.cad.partPlan or [], res the result
%   of gbd.run. What opts leaves out is taken from res.detail, the measures of the details that go
%   with the design (gbd.calc.housingfea.ladder finds the mount and the coupling of them). c has the fields
%     wall_mm    [mm], [] for rule('housing_wall')
%     walls      struct with the thicknesses of some zones of the housing [mm]
%                (gbd.cad.plan.thickness), [] for wall_mm everywhere
%     ribs       struct with n, t and L, [] for gbd.cad.plan.ribRule
%     mount      'straddle', 'spherical' or 'flexpin' (gbd.calc.housingfea.planetMount)
%     coupling   'spline' or 'diaphragm' (gbd.cad.plan.coupling)
%     carriers   struct array with stage, t_mm and corr_um: how thick the plates of the planet carrier of a
%                stage are and how its planets are ground (gbd.calc.carrierfea.sizeCarriers), [] for the rule
%   Error gbd:cad:choice for a mount, a coupling or a wall that cannot be built.

c = struct('wall_mm', [], 'walls', [], 'ribs', [], 'mount', 'straddle', 'coupling', 'spline', 'carriers', []);
from = {};
if nargin > 1 && isfield(res, 'detail')
    from = {res.detail};
end
if nargin > 0
    from{end + 1} = opts;                            % the later one counts
end
for k = 1:numel(from)
    x = from{k};
    for f = reshape(fieldnames(c), 1, [])
        if isstruct(x) && isscalar(x) && isfield(x, f{1}) && ~isempty(x.(f{1}))
            c.(f{1}) = x.(f{1});
        end
    end
end
ok = any(strcmp(c.mount, {'straddle', 'spherical', 'flexpin'})) && any(strcmp(c.coupling, {'spline', 'diaphragm'})) ...
    && (isempty(c.wall_mm) || isscalar(c.wall_mm) && c.wall_mm >= 2 && c.wall_mm <= 40) ...
    && (isempty(c.walls) || isstruct(c.walls) && all(structfun(@(x) isempty(x) || isscalar(x) && x >= 2 && x <= 90, c.walls)));    % a ring may be 90 mm high
if ~ok
    error('gbd:cad:choice', '%s', strjoin(gbd.calc.shared.say('cadplan_bad_choice'), ' / '));
end
end
