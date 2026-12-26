function R = ladder(res, opts)
%LADDER The lightest way to hold the planets upright when the propeller tilts its shaft.
%   R = gbd.calc.housingfea.ladder(res): res a gbd.run result with a design whose planets drive the
%   propeller (M1, M2, M4). The moment of the propeller bends the shaft and the housing, the carrier
%   follows, and the load gathers at one end of the teeth. The ladder climbs from the design as it is to
%   the parts that let more tilt pass, and takes the first step whose teeth and whose own parts hold:
%     1  crowned splines, the planets on their ordinary pins
%     2  crowned splines, flexible planet pins (gbd.calc.housingfea.flexPin)
%     3  a coupling with thin discs (gbd.cad.plan.diaphragms), ordinary pins
%     4  thin discs and flexible pins
%   Planets that run on an oil film have no rollers and no flexible pins (gbd.cad.plan.planetaryParts): the steps
%   2 and 4 are left out for them, and the choice 'flexpin' counts as 'straddle'.
%   R = gbd.calc.housingfea.ladder(res, opts), fields of opts:
%     coupling   'auto' or the only coupling to take, 'spline' or 'diaphragm'
%     mount      'auto' or the only mount, 'straddle' or 'flexpin'
%     progress   function called with the number of the step before its housing is computed
%     longer     how many times as long the elements are as those of the page (1). The tilts change little with it
%     all        true: the steps after the first one that holds are computed too (false)
%   R is [] without such planets and where the housing cannot be computed. A thicker housing instead is the
%   work of gbd.calc.housingfea.sizeDesign.
%
%   The teeth hold when S_H and S_F of the sun and of the ring reach the ones asked for, with the best
%   crown, in both senses of the propeller moment (gbd.calc.housingfea.crownFor); nothing is
%   rounded. The housing is solved once for the first step. For the others the stiffness of the new
%   parts alone is put into the balance, which takes seconds. Where this leaves the teeth at least NEAR of what
%   is asked for, the step counts only as computed anew: the plan with its parts, its own housing.
%   The parts hold when all their checks are kept with the tilt they really take: a flexible pin and a
%   disc over the life at the rated load and once at the limit load, crowned splines with
%   at most 1 mrad at the rated load (AGMA 6123-B06, the default of the page).
%   Fields of R:
%     steps   struct array: step (1 to 4), coupling, mount; SH and SF, the least of all meshes, mesh (as in
%             gbd.calc.housingfea.planetCrown), um, the crown; exact, whether its own
%             housing was solved; teeth, whether they hold; parts, whether the parts do; ok, both; why, the ids of the parts that do not
%             (gbd.calc.housingfea.partNames); checks of its parts; tilt, struct with joint and pin
%             [mrad], each at the rated and at the largest load; kg, how much heavier the made parts are
%             than those of the first step; lost, whether a part fails that no other housing would help; width and share, by how much the teeth would have to be wider or to which share of
%             itself the tilt would have to fall; X and M, for gbd.calc.housingfea.crownFor
%     taken   index of the step taken in steps, [] when none holds
%     detail  what goes into res.detail for it: coupling, mount, crown_um; that of the last step when none holds
%     kg      its extra mass
%     ways    Nx2 cell: coupling and mount of all the steps the choices and the bearing leave, climbed or not
%     SH_min, SF_min

NEAR = 0.985;
if nargin < 2
    opts = struct();
end
R = [];
ways = {'spline', 'straddle'; 'spline', 'flexpin'; 'diaphragm', 'straddle'; 'diaphragm', 'flexpin'};
keep = true(4, 1);
for f = {'coupling', 'mount'}
    if isfield(opts, f{1}) && ~isempty(opts.(f{1})) && ~strcmp(opts.(f{1}), 'auto')
        keep = keep & strcmp(ways(:, 1 + strcmp(f{1}, 'mount')), opts.(f{1}));
    end
end
last = gbd.arch.parts(res).planetary;
if ~isempty(last) && gbd.arch.stage.isPlain(last(end).ref.brg)
    straddle = strcmp(ways(:, 2), 'straddle');
    if ~any(keep & straddle)
        keep = keep | [keep(2:4); false];
    end
    keep = keep & straddle;
end
number = find(keep).';
if isempty(number)
    error('gbd:cad:choice', '%s', strjoin(gbd.calc.shared.say('cadplan_bad_choice'), ' / '));
end
say = @(k) [];
if isfield(opts, 'progress') && ~isempty(opts.progress)
    say = opts.progress;
end
longer = 1;
if isfield(opts, 'longer') && ~isempty(opts.longer)
    longer = opts.longer;
end
whole = isfield(opts, 'all') && isequal(opts.all, true);
if ~(isfield(res, 'detail') && isstruct(res.detail) && isscalar(res.detail))
    res.detail = struct();
end
plan = [num2cell(number.'), ways(number, :)];

steps = [];
first = [];
for k = 1:size(plan, 1)
    x = withDetail(res, plan(k, :));
    P = gbd.cad.partPlan(x);
    if strcmp(P.layout.crown.state, 'none')
        return
    end
    [c, t] = deal([]);
    if ~isempty(first)                               % the housing of the first step with the new parts
        X = arrayfun(@(e) carried(e, first.P, P), first.c.X);
        c = teethOf(X, first.c, longer == 1);
        exact = c.score >= NEAR;
    else
        exact = true;
    end
    if exact
        say(plan{k, 1});
        [c, t] = solved(x, longer);
        if isempty(c)
            return
        end
    end
    if isempty(first)
        first = struct('c', c, 'P', P, 'kg', massOf(P));
    end
    steps = [steps, stepOf(plan(k, :), c, P, x, exact, t, first.kg)]; %#ok<AGROW>
    if steps(end).ok && ~whole
        break
    end
end
taken = find([steps.ok], 1);
k = [taken, k * ones(1, isempty(taken))];
R = struct('steps', steps, 'taken', taken, 'detail', [], 'kg', steps(k).kg, 'SH_min', first.c.SH_min, ...
    'SF_min', first.c.SF_min, 'ways', {ways(number, :)});
R.detail = struct('coupling', plan{k, 2}, 'mount', plan{k, 3}, 'crown_um', steps(k).um);
end

function x = withDetail(x, way)
% The design with the parts of a step.
[x.detail.coupling, x.detail.mount] = way{2:3};
if isfield(x.detail, 'crown_um')
    x.detail = rmfield(x.detail, 'crown_um');
end
end

function e = carried(e, P0, P)
% One load case of the first step with the coupling and the pins of another plan. The place where the
% carrier and the bearings stand stays that of the first one.
[K0, K] = deal(P0.layout.coupling, P.layout.coupling);
z = K0.z_carrier - e.J.reach;                        % the middle of the teeth
e.J.side = e.J.side + e.J.shaft * (K.z_shaft - K0.z_shaft);
[e.J.k, e.J.reach, e.J.arm] = deal(NaN, K.z_carrier - z, K.arm);
if strcmp(K.type, 'diaphragm')
    e.J.k = K.k;
end
m = P.layout.mount;
if ~isempty(m)
    e.P = struct('k', m.k, 'M', m.M, 'alpha', e.P.alpha);
end
end

function c = teethOf(X, c, advise, um)
% The crown for the load cases X and what is left of the safety with it.
if nargin < 4
    r = crownOf(X, c.M, c.SH_min, c.SF_min, advise);
    [c.um, c.ok, c.width, c.tilt] = deal(r.um, r.ok, r.width, r.tilt);
    for j = 1:numel(c.mesh)
        [c.mesh(j).f, c.mesh(j).K_c, c.mesh(j).SH, c.mesh(j).SF] = deal(r.f(j), r.K(j), r.SH(j), r.SF(j));
    end
    um = r.um;
end
c.X = X;
[SH, SF] = gbd.calc.housingfea.leastOf(c.M, c.SH_min, c.SF_min);
c.score = min([[c.mesh.SH] ./ SH, [c.mesh.SF] ./ SF]);
w = [X.worst];                                       % for the life the gaps in the middle, once the worst ones
[~, c.turn, c.hold] = gbd.calc.housingfea.planetTilt(X(~w), um / c.M(1).over);
[c.turn_w, c.hold_w] = deal(c.turn, c.hold);
if any(w)
    [~, c.turn_w, c.hold_w] = gbd.calc.housingfea.planetTilt(X(w), um / c.M(1).over);
end
end

function r = crownOf(X, M, SH_min, SF_min, advise)
% gbd.calc.housingfea.crownFor; without advice nothing is known of the width and the tilt it would take.
r = gbd.calc.housingfea.crownFor(X, M, SH_min, SF_min, advise);
if ~advise && ~r.ok
    [r.width, r.tilt] = deal(NaN);
end
end

function [c, t] = solved(x, longer)
% The teeth of the design x with its own housing solved, and the balances of the carrier under the largest load, the
% propeller moment in both senses. [] when the housing cannot be solved.
[c, t] = deal([]);
try
    F = gbd.calc.housingfea.sizingRun(x, [], longer);
catch e
    if ~startsWith(e.identifier, 'gbd:calc:housingfea:')
        rethrow(e);
    end
    return
end
G = F.planets([1 3]);
if isempty(G(1).X)
    return
end
in = x.R.in;
[X, M] = deal([G.X], [G.M]);
r = crownOf(X, M, in.SH_min, in.SF_min, longer == 1);
mesh = struct('mate', [G.mate], 'f', num2cell(reshape(r.f, 1, [])), 'K_c', num2cell(reshape(r.K, 1, [])), ...
    'SH', num2cell(reshape(r.SH, 1, [])), 'SF', num2cell(reshape(r.SF, 1, [])), 'worst', num2cell(~cellfun(@isempty, {M.least})));
c = teethOf(X, struct('um', r.um, 'mesh', mesh, 'SH_min', in.SH_min, 'SF_min', in.SF_min, 'ok', r.ok, 'width', r.width, ...
    'tilt', r.tilt, 'X', X, 'M', M), longer == 1, r.um);
t = struct('X', [F.planets([2 4]).X], 'over', in.f.Kv);
end

function s = stepOf(way, c, P, res, exact, t, kg)
% What a step gives.
in = res.R.in;
[K, m] = deal(P.layout.coupling, P.layout.mount);
[turn, hold] = deal(c.turn, c.hold);
if ~isempty(t)
    [~, turn(2), hold(2)] = gbd.calc.housingfea.planetTilt(t.X, c.um / t.over);
end
if any([c.X.worst])
    [turn(2), hold(2)] = deal(max([turn, c.turn_w]), max([hold, c.hold_w]));
end
checks = struct('id', {}, 'value', {}, 'limit', {}, 'unit', {}, 'D', {}, 'ok', {});
tilt = struct('joint', 1000 * turn, 'pin', []);
why = {};
if strcmp(way{2}, 'diaphragm')
    C = gbd.calc.housingfea.discChecks(K, in, in.n_prop, turn);
    [checks, why] = deal([checks, C], [why, K.why]);
else
    x = max(arrayfun(@(e) angleOf(e), c.X(~[c.X.worst])));
    tilt.joint = 1000 * x;
    if ~isempty(t)
        tilt.joint(2) = 1000 * max(arrayfun(@(e) angleOf(e), t.X));
    end
    S = gbd.calc.housingfea.spec();
    most = S.inputs(strcmp({S.inputs.id}, 'cpl_angle_mrad')).default;
    checks(end + 1) = struct('id', 'spline', 'value', 1000 * x, 'limit', most, 'unit', 'mrad', 'D', NaN, 'ok', 1000 * x <= most);
end
if strcmp(way{3}, 'flexpin')
    p = m.flex;
    angle = hold / p.k;                              % of the core; the rollers in line with it take the rest
    core = gbd.calc.housingfea.pinCore(p, in, gbd.arch.parts(res).planetary(end).ref.n_c, angle);
    checks = [checks, core, p.checks(~strcmp({p.checks.id}, 'core'))];
    why = [why, p.why];
    if angle(end) > p.angle(2) * (1 + 1e-9)
        why{end + 1} = 'angle';
    end
    tilt.pin = 1000 * angle;
elseif ~isempty(m) && ~m.ok
    why = [why, {'rollers'}];
end
% what fails whatever the housing is like: all but what the tilts of this step ask for
failed = {checks(~[checks.ok]).id};
lost = [setdiff(failed, {'spline', 'disc', 'core'}), setdiff(why, {'angle'})];
why = unique([regexprep({checks(~[checks.ok]).id}, {'_yield$', '^join$'}, {'', 'seat'}), why], 'stable');
teeth = c.score >= 1;
n = ~[c.mesh.worst];
s = struct('step', way{1}, 'coupling', way{2}, 'mount', way{3}, 'SH', min([c.mesh(n).SH]), 'SF', min([c.mesh(n).SF]), ...
    'SH_w', least([c.mesh(~n).SH]), 'SF_w', least([c.mesh(~n).SF]), ...
    'mesh', c.mesh, 'um', c.um, 'exact', exact, 'teeth', teeth, 'parts', isempty(why), 'ok', teeth && isempty(why) && exact, ...
    'why', {why}, 'lost', ~isempty(lost), 'checks', checks, 'tilt', tilt, 'kg', massOf(P) - kg, 'width', c.width, 'share', c.tilt, ...
    'X', c.X, 'M', c.M);
end

function x = least(x)
% The smallest of some safety factors, NaN of none.
x = min([x, Inf(1, isempty(x))]);
x(isinf(x)) = NaN;
end

function kg = massOf(P)
% The parts of the plan and the bolts of its coupling.
H = P.layout.hardware;
H = H(startsWith({H.id}, 'coupling_'));
kg = P.mass.cad_kg + sum([H.qty] .* [H.mass_kg]);
end

function a = angleOf(e)
% What the splines have to take when the carrier stands straight.
r = gbd.calc.housingfea.tiltThrough(e.J, e.G, e.P);
a = r.joint;
end
