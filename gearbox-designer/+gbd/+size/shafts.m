function [L, sized] = shafts(arch, S, in, L, build, quick)
%SHAFTS The shafts of a design in diameters at which the conditions beside the strength hold too.
%   [L, sized] = gbd.size.shafts(arch, S, in, L, build): L is the selected design of the
%   architecture arch ('M0' to 'M4'), S the inputs of the run, in its sizing inputs and
%   build a function handle that builds the same teeth again from sizing inputs,
%   [L, why] = build(in), with the diameters in.sized (gbd.arch.layout.forShaft).
%
%   The search of an architecture gives each shaft the least diameter for its strength, with a
%   bore of in.shaft_bore times the diameter. More conditions of the full check hang on the
%   diameters:
%     deflection  the bending at the gear, at most the limit of the shaft page (Dudley), and
%     tilt        the slope in the roller bearings with the tilt of the housing, at most the
%                 limit of ISO 16281 on the bearing page. Both go with 1/I, I = pi/64
%                 (d_o^4 - d_i^4), so the I that is needed follows without a trial
%     bearing     a bearing of the catalogue for this bore that lasts (gbd.calc.bearing.choose)
%     core        the torsional stress below the teeth of a spline, at most the limit of the shaft-
%                 hub page. The teeth are cut into the shaft, so its section is smaller there. The
%                 crowned teeth of the propeller shaft have their own size (gbd.cad.plan.coupling)
%     nose        the published flange of the propeller goes round the propeller shaft, which may be
%                 turned down ahead of its bearing where that carries the loads (gbd.cad.plan.
%                 flangeNose). The propeller fixes its flange, so the shaft has to keep to it
%     box         an accessory gearbox on the propeller shaft bends it as well (S.box_push, the moment
%                 for fatigue and at limit load [N·m], gbd.agb.heldByBox): the share of the strength
%                 that is used with it is at most 100 %
%     torsion     the torsional vibration in steady running takes no more than the fatigue strength
%                 of any shaft or mesh, by the best estimate (gbd.calc.torsion.vibration). The
%                 stiffness of a shaft goes with I as well, up or down. Without the inertia of the
%                 turbine this is not judged
%   S.least_bore, when it is there and its field arch is arch, is the option 'LeastBore' of gbd.run:
%   per shaft [d_o life asked], the diameter from which on its bearings last at the temperatures
%   of the design [mm], the longest life at the diameter before and the one asked for [h]
%   (gbd.size.settle). It is one more condition, 'heat'. With 0 as the last number the condition is
%   'seat': from d_o on a fit keeps the warm inner ring tight, and the second number is what held
%   it before [µm], negative as the ring was loose.
%   in.sized, when it is there, are the diameters L was built with; the sizing goes on from them.
%   Every shaft, also one that passes at once, gets the section at which the design is lightest while
%   its strength and these conditions hold: the diameter in steps of in.shaft_step, the bore in
%   whole millimetres up to a share of the diameter (gbd.size.limits). All conditions but the torsion
%   hold for every smaller bore too, so each diameter has one largest bore, and the mass of the design
%   follows from the closed form of gbd.arch.layout.drawnMass. The design is built once, with the
%   sections found. Where the loads hang on the shafts, as in a gearbox with an idler, or the torsion
%   is close to its limit, the check begins anew; after a few rounds it stops (gbd.size.limits).
%   Thicker shafts have larger bearings and, in a planet carrier, a larger hub: diameters at which
%   the bearings of two shafts side by side would run into each other, or the hub into the planet
%   pins (gbd.cad.plan.hubsHold), are not taken.
%
%   sized has the fields shafts ([d_o d_i] [mm] per shaft that was changed), records (gbd.size.
%   record, one per change: size 'shaft_d_o' or 'shaft_d_i', its condition and what that gives
%   before and after), rounds, table (per shaft its key, tag, name {tr, en}, from and to [d_o d_i],
%   values, a field [before after limit] per condition, 'bearing' being the number of places
%   without a bearing, and causes, the conditions it failed; 'lighter' where it failed none, or
%   none that its new bore cures, and got the section that makes the design lighter, with the mass of
%   the design [kg]) and torsion ([before after limit], the largest share of a fatigue strength that
%   the vibration takes [%]). A condition that no diameter cures has a record too, with the size it
%   already had. When nothing fails and nothing is lighter L comes back as it is.
%   [L, sized] = gbd.size.shafts(arch, S, in, L, build, true) is for a search, which asks for many
%   designs: the same L and the same sized.shafts, but no records, no table and no torsion.
%   d = gbd.size.shafts(arch, S, in, L, build, 'prop') is for gbd.size.propSections: the sections
%   [d_o d_i] [mm] of the propeller shaft alone at which its strength and the conditions on it hold,
%   the lightest one first and then the thinnest one; zeros(0, 2) when no diameter is enough.
%   sized.holds is true when every condition holds at the end.

lim = gbd.size.limits();
prop = nargin > 5 && ischar(quick);
quick = nargin > 5 && ~prop && quick;
sized = struct('shafts', struct(), 'records', gbd.size.record(), 'rounds', 0, 'table', [], 'torsion', [], 'holds', true);
if isfield(in, 'sized')
    sized.shafts = in.sized;                % the sizes L was built with (gbd.goal.search)
end
before = sized.shafts;
first = L;
in.nose_room = gbd.cad.plan.flangeRoom(S);
in.box_push = [0 0];
if isfield(S, 'box_push')
    in.box_push = S.box_push;
end
C = conditions(arch, S, in, L);
if prop
    L = lightest(arch, in, L, sized.shafts, C, build, true);
    return
elseif ~quick
    C = withBearings(C);
end
fails = C;                                  % what the design of the search gives
eased = struct();                           % the mass of the design before and after, per shaft
kept = [];                                  % the lightest design so far at which everything holds
for round = 1:lim.rounds
    [N, next, gain, sure] = lightest(arch, in, L, sized.shafts, C, build);
    if isempty(N)
        break
    end
    if isfield(first, 'stage')              % its teeth stay those of the search over every width
        N.stage = first.stage;
    end
    [L, sized.shafts, sized.rounds] = deal(N, next, round);
    for key = fieldnames(gain)'
        eased.(key{1}) = gain.(key{1});
    end
    if quick && sure                        % no load hangs on the shafts: what was found holds
        sized.holds = curedAll(C, next);
        C = [];
        break
    end
    C = withBearings(conditions(arch, S, in, L));
    if holdAll(C) && (isempty(kept) || L.mass.total < kept.L.mass.total)
        kept = struct('L', L, 'shafts', sized.shafts, 'C', C);
    end
    if sure && holdAll(C)
        break
    end
end
if sized.rounds > 0 && ~(isempty(C) && L.mass.total < first.mass.total - 1e-3)
    [L, sized.shafts, C] = lightestKept(kept, L, sized.shafts, C, first, before, fails);
end
if quick
    sized.holds = sized.holds && (isempty(C) || holdAll(withBearings(C)));
    return
end
[sized.records, sized.table] = whatWasDone(first, L, sized.shafts, fails, C, eased);
sized.torsion = [fails.torsion.share, C.torsion.share, C.torsion.limit];
sized.holds = holdAll(C);
end

function [L, sizes, C] = lightestKept(kept, L, sizes, C, first, before, fails)
% The lightest design at which everything holds, of those built and the first one; the last one
% where no design does. An estimate of the mass may be a little off, so the first one counts as well.
last = isempty(C) || holdAll(C);
if ~isempty(kept) && (~last || kept.L.mass.total < L.mass.total)
    [L, sizes, C, last] = deal(kept.L, kept.shafts, kept.C, true);
end
if ~last || first.mass.total - 1e-3 <= L.mass.total
    fails = withBearings(fails);
    if holdAll(fails)
        [L, sizes, C] = deal(first, before, fails);
    end
end
end

function [N, next] = rebuilt(build, in, sizes, want)
% The design N with the diameters want beside those of sizes, next both together; N is [] where
% its shafts and gears do not fit together, as where a pinion is too thin for the shaft.
next = sizes;
for key = fieldnames(want)'
    next.(key{1}) = want.(key{1});
end
in.sized = next;
N = build(in);
end

function room = roomBeside(arch, C, L, D)
% The least distance [mm] between the outer rings D [mm] of the bearings of two shafts side by side,
% D in the order of C.shafts, negative where they run into each other. The bearings on both sides of
% a gear pair stand in the same walls, so there the centre distance has to be larger than both radii.
% The ball bearing of the propeller shaft stands ahead of the walls and does not count. Inf where all
% shafts are on one axis.
beside = struct('M0', {{'s', 'inp', 'prop'}}, 'M1', {{'s1', 'inp', 'mid'}}, 'M3', {{'s1', 'inp', 'idler'; 's2', 'idler', 'prop'}});
room = Inf;
if ~isfield(beside, arch)
    return
end
keys = {C.shafts.key};
for q = beside.(arch)'
    room = min(room, L.(q{1}).g.a - (D(strcmp(keys, q{2})) + D(strcmp(keys, q{3}))) / 2);
end
end

% ---------------------------------------------------------------- the conditions

function C = conditions(arch, S, in, L)
% The shafts of the design and what the conditions give: C.shafts per shaft its part (gbd.arch.
% parts), the factor of I it needs for the deflection and the tilt, their value and limit, the
% input sets of its bearings; C.torsion. withBearings asks whether each place has a bearing.
res = struct('ok', true, 'params', S, 'arch', arch, 'R', struct('best', L, 'in', in));
P = gbd.arch.parts(res);
res.parts = P;                              % the parts of the sets below
B = gbd.calc.bearing.designSets(res);
run = gbd.arch.brgRun(S);
lim = gbd.size.limits();
C.shafts = struct('key', {}, 'part', {}, 'y', {}, 'y_lim', {}, 'tilt', {}, 'tilt_lim', {}, 'case', {}, 'sets', {}, 'given', {}, ...
    'walls', {}, 'n_ok', {}, 'least', {}, 'core', {}, 'nose', {}, 'box', {});
for s = P.shafts
    c = s.crit;
    y = NaN;
    if strcmp(c.model, 'simply_supported') && isfinite(s.F_r)
        D = gbd.calc.shaft.deflection(c.model, s.d_o, s.d_i, c.L, s.F_r, c.x, c.a, in.shaft_E);
        y = D.y_load;
    end
    at = startsWith({P.bearings.key}, [s.key '_']);
    psi = max([0, 1000 * [P.bearings(at & strcmp({P.bearings.type}, 'roller')).psi]]);
    x = struct('key', s.key, 'part', s, 'y', y, 'y_lim', lim.deflection, 'tilt', psi + run.tilt_mrad, 'tilt_lim', lim.tilt, ...
        'case', run.tilt_mrad, 'sets', B(at), 'given', {arrayfun(@(b) givenOf(b.values), B(at), 'UniformOutput', false)}, ...
        'walls', ~strcmp({P.bearings(at).key}, 'prop_QJ'), 'n_ok', true(1, nnz(at)), 'least', [0 NaN NaN], 'core', [0 Inf], 'nose', [0 Inf], ...
        'box', [0 Inf]);
    if strcmp(s.key, 'prop')
        x.nose = [gbd.cad.plan.flangeNose(in, s.d_o, s.d_i, in.nose_room), in.nose_room];
        if any(in.box_push > 0)
            x.box = [gbd.size.boxShare(s, s.d_o, s.d_i, in), 100];
        end
    else
        x.core = gbd.size.core(s.T_lim, s.d_o, s.d_i, in);
    end
    if isfield(S, 'least_bore') && isfield(S.least_bore, s.key) && strcmp(S.least_bore.arch, arch)
        x.least = S.least_bore.(s.key);
    end
    C.shafts(end + 1) = x;
end
C.torsion = torsionOf(res);
end

function C = withBearings(C)
% C with the field n_ok of its shafts: whether the catalogue has a bearing for each of their places.
for k = 1:numel(C.shafts)
    x = C.shafts(k);
    C.shafts(k).n_ok = arrayfun(@(j) bearingFor(x, j, x.part.d_o, 1), 1:numel(x.sets));
end
end

function tf = holdAll(C)
% Whether every condition of C holds.
tf = ~(C.torsion.share > C.torsion.limit);
for x = C.shafts
    tf = tf && holdsOne(x);
end
end

function tf = holdsOne(x)
tf = stiffer(x) <= 1 && all(x.n_ok) && x.part.d_o >= x.least(1) && x.core(1) <= x.core(2) ...
    && x.nose(1) <= x.nose(2) && x.box(1) <= x.box(2);
end

function tf = curedAll(C, sizes)
% Whether each shaft that does not hold in C has got another section in sizes. A shaft that no
% section cures keeps its own (lightest).
tf = true;
for x = withBearings(C).shafts
    kept = ~isfield(sizes, x.key) || max(abs(sizes.(x.key) - [x.part.d_o, x.part.d_i])) < 1e-6;
    tf = tf && (~kept || holdsOne(x));
end
end

function f = stiffer(x)
% The factor of I that brings the deflection and the tilt of the shaft x to their limits.
room = max(x.tilt_lim - x.case, 0);
f = max([x.y / x.y_lim, (x.tilt - x.case) / room]);
f(isnan(f)) = 0;
end

function [tf, D] = lasts(x, d_o, f)
% Whether every bearing place of the shaft x has a bearing of the bore d_o on a shaft that is
% stiffer by the factor f: such a shaft tilts its bearings less and they last longer. D is the largest
% outer diameter of its bearings in the walls beside its gear [mm].
[tf, D] = deal(true, 0);
for j = 1:numel(x.sets)
    [ok, D_j] = bearingFor(x, j, d_o, f);
    tf = tf && ok;
    if x.walls(j)
        D = max(D, D_j);
    end
end
end

function [tf, D] = bearingFor(x, j, d, f)
% Whether the catalogue has a bearing of the bore d for the place j of the shaft x when that is
% stiffer by the factor f, and its outer diameter, or the one the part plan shows without a bearing
% [mm]. Designs of a search often load a place alike: what was found is kept.
persistent known
v = x.sets(j).values;
v.d_mm = d;
tilt = 0;
if isfield(v, 'shaft_tilt_mrad')
    tilt = round(v.shaft_tilt_mrad / f, 10, 'significant');
    v.shaft_tilt_mrad = tilt;
end
key = [x.given{j}, char(typecast([d, tilt], 'uint16'))];
if isempty(known) || known.Count >= 50000
    known = containers.Map();
elseif isKey(known, key)
    y = known(key);
    [tf, D] = deal(y(1) > 0, y(2));
    return
end
pick = gbd.calc.bearing.choose(v);
tf = ~strcmp(pick.result, 'none');
if tf
    D = gbd.calc.bearing.rowOf(pick.designation).D;
else
    D = gbd.cad.rule('bearing_D_slope') * d + gbd.cad.rule('bearing_D_offset');
end
known(key) = [tf, D];
end

function key = givenOf(v)
% What a place asks of its bearing, without its bore and its tilt, as a text to find it by.
v = struct2cell(rmfield(v, intersect({'d_mm', 'shaft_tilt_mrad'}, fieldnames(v))));
for j = 1:numel(v)
    if istable(v{j})
        v{j} = v{j}{:, :};
    elseif ~isnumeric(v{j}) && ~islogical(v{j})
        v{j} = char(string(v{j}));
    end
    v{j} = [reshape(double(v{j}), 1, []), NaN];
end
key = char(typecast([v{:}], 'uint16'));
end

function T = torsionOf(res)
% The drive train with the data its vibration needs, T.m empty where one is missing: the model,
% its links, those of the shafts by the key of their shaft, the largest share of a fatigue
% strength that the vibration takes and its limit [%].
T = struct('m', [], 'links', [], 'link', struct(), 'in', [], 'share', NaN, 'limit', 100);
set = gbd.calc.torsion.designSets(res);
if isempty(set)
    return
end
in = gbd.calc.shared.known('torsion_defaults', {'all'}, @() gbd.calc.defaults(gbd.calc.torsion.spec()));
for f = fieldnames(set.values)'
    in.(f{1}) = set.values.(f{1});
end
if any(cellfun(@(f) isempty(in.(f)) || ~isfinite(in.(f)), {'n1_rpm', 'T1_Nm', 'nlo_pct', 'nhi_pct', 'blades'}))
    return
end
c = gbd.calc.torsion.readChain(in.rotors, in.links);
if isempty(c.model)
    return
end
P = gbd.arch.parts(res);
names = {'input_shaft', 'mid_shaft', 'prop_shaft'};
if numel(P.shafts) < 3
    names(2) = [];
end
for k = 1:numel(P.shafts)
    q = find(strcmp(c.links.name, names{k}) | strcmp(names{k}, 'mid_shaft') & strcmp(c.links.name, 'idler_shaft'), 1);
    if ~isempty(q)
        T.link.(P.shafts(k).key) = q;
    end
end
[T.m, T.links, T.in] = deal(c.model, struct('kind', {c.links.kind}, 'i', c.links.i, 'Ta_Nm', c.links.Ta_Nm), in);
T.share = gbd.calc.torsion.vibration(T.m, T.links, in, 1, true).share;
end

% ---------------------------------------------------------------- the sections

function [N, next, gain, sure] = lightest(arch, in, L, now, C, build, prop)
% The design N with the sections of its shafts at which it is lightest and the conditions C of the
% design L hold; now are the diameters L was built with, next those of N. N is [] when L has these
% sections already, or no others can be built. Each condition is a formula of the section of one shaft
% or, as the room beside another shaft and the vibration, of the sections of all. So the sections are
% found first, weighed with the closed form of the mass, and the design is built once with them. A
% shaft that no section cures keeps its own. gain: per shaft whose new section makes the design
% lighter that mass before and after [kg]; sure: whether the conditions of N need no look, as none of
% its loads hangs on its shafts and the vibration stays well below its limit.
[BUILDS, NONE] = deal(8, 1e6);
[N, next, gain, sure] = deal([], now, struct(), false);
[T, n] = deal(C.torsion, numel(C.shafts));
base = gbd.arch.layout.drawnMass(arch, L, in).total;
own = zeros(n, 2);                          % the sections of L
rows = cell(1, n);                          % per shaft d_o, d_i, stiffness, more mass, holds, D, weighed
for k = 1:n
    s = C.shafts(k).part;
    own(k, :) = [s.d_o, s.d_i];
    rows{k} = [inOrder(k, sectionsOf(C.shafts(k), in)); own(k, :), 1, NONE, 1, NaN, 1];
end
if nargin > 6 && prop                       % the propeller shaft alone
    N = byItself(find(strcmp({C.shafts.key}, 'prop')));
    return
end
known = ~isnan(T.share) && ~isempty(T.m);
amplitude = repmat({zeros(0, 3)}, 1, n);    % per shaft d_o, d_i and its strength over that of L
[hubs, least] = deal(struct(), NaN);
banned = false([cellfun(@(r) size(r, 1), rows), 1]);
M = [];
for attempt = 1:BUILDS
    at = held();
    if isempty(at)
        return
    end
    want = picked(at);
    share = shareOf(want);
    if share > T.limit                      % a stiffer or a softer shaft may calm the train
        [at, want, share] = calmed(at, want, share);
        if isempty(at)
            return
        end
    end
    changed = find(any(want(:, 1:2) ~= own, 2))';
    if isempty(changed) || sum(want(:, 4)) > -1e-3 && holdAll(withBearings(C))
        return
    end
    [M, sizes] = rebuilt(build, in, now, sizesOf(want, changed));
    if ~isempty(M)
        break
    end
    alone = changed(want(changed, 1) > own(changed, 1));
    alone = alone(arrayfun(@(k) isempty(rebuilt(build, in, now, sizesOf(want, k))), alone));
    for k = alone                           % its gear is too small for this diameter
        rows{k}(rows{k}(:, 1) >= want(k, 1) & rows{k}(:, 4) < NONE, 4) = Inf;
    end
    if isempty(alone)
        banned(place(at)) = true;
    end
end
if isempty(M)
    return
end
[N, next] = deal(M, sizes);
sure = ~strcmp(arch, 'M3') && ~(share > 0.9 * T.limit);
m = L.mass.total;
for k = changed
    to = m + want(k, 4);
    if k == changed(end)
        to = N.mass.total;
    end
    old = want;                             % this shaft as it was, the others new
    old(k, 1:3) = [own(k, :), 1];
    calming = T.share > T.limit && share < T.share && shareOf(old) > T.limit;
    if ~calming && to < m
        gain.(C.shafts(k).key) = [m, to, NaN];
    elseif ~calming && N.mass.total < L.mass.total      % it gives way to another shaft
        gain.(C.shafts(k).key) = [L.mass.total, N.mass.total, NaN];
    end
    m = to;
end

    function G = inOrder(k, G)
        % The sections G of the shaft k with the mass they add, up to the second in a row that is
        % heavier than the one before; for the rest a guess, until one of them is asked for.
        up = 0;
        G = [G, NaN(size(G, 1), 3), zeros(size(G, 1), 1)];
        for q = 1:size(G, 1)
            if up < 2
                G(q, [4 7]) = [weighed(k, G(q, 1), G(q, 2)), 1];
                up = (up + 1) * (q > 1 && G(q, 4) > G(max(q - 1, 1), 4));
            else
                G(q, 4) = 2 * G(q - 1, 4) - G(q - 2, 4);
            end
        end
    end

    function m = weighed(k, d_o, d_i)
        % What the design weighs more than L with the section d_o, d_i of its shaft k [kg].
        W = L;
        [W.(C.shafts(k).key).sh.d_o, W.(C.shafts(k).key).sh.d_i] = deal(d_o, d_i);
        m = gbd.arch.layout.drawnMass(arch, W, in).total - base;
    end

    function d = byItself(k)
        % The sections of the shaft k at which its own conditions hold, whatever the others are: the
        % lightest, then the thinnest.
        i = cellfun(@(r) size(r, 1), rows);     % the last row of the others: as they are
        ok = false(i(k) - 1, 1);
        for q = 1:numel(ok)
            i(k) = q;
            asked(i);
            ok(q) = rows{k}(q, 5) == 1 && isfinite(rows{k}(q, 4));
        end
        G = rows{k}(ok, :);
        [~, light] = min(G(:, 4));
        [~, thin] = min(G(:, 1));
        d = reshape(G([light, thin], 1:2), [], 2);
    end

    function at = held()
        % The rows, one per shaft, of the lightest design whose bearings last, stand beside each other
        % and whose hubs have room; [] when there is none.
        at = [];
        again = true;
        while again
            again = false;
            [more, order] = sort(summed(rows));
            for q = order(~banned(order) & isfinite(more))'
                i = rowsOf(q, rows);
                if ~asked(i)                % one of them got heavier or fell out
                    again = true;
                    break
                elseif stands(i)
                    at = i;
                    return
                end
                banned(q) = true;
            end
        end
    end

    function tf = asked(i)
        % Whether the rows i are weighed and their bearings last as they stand. A shaft whose bearings do
        % not last bends too much for them: it gets a smaller bore, or falls out when that does not do.
        tf = true;
        for k_ = 1:n
            r = rows{k_}(i(k_), :);
            was = r;
            x = C.shafts(k_);
            if ~r(7)
                r([4 7]) = [weighed(k_, r(1), r(2)), 1];
            end
            if isnan(r(5))
                [r(5), r(6)] = lasts(x, r(1), r(3));
                if ~r(5) && lasts(x, r(1), Inf)
                    [low, high] = deal(-1, r(2));
                    while high - low > 1
                        mid = floor((low + high) / 2);
                        [yes, D] = lasts(x, r(1), stiffness(k_, r(1), mid));
                        if yes
                            [low, r(5), r(6)] = deal(mid, true, D);
                        else
                            high = mid;
                        end
                    end
                    if r(5)
                        r([2 3 4]) = [low, stiffness(k_, r(1), low), weighed(k_, r(1), low)];
                    end
                end
                if ~r(5)
                    r(4) = Inf;
                end
            end
            rows{k_}(i(k_), :) = r;
            tf = tf && r(4) <= was(4) + 1e-9;
        end
    end

    function tf = stands(i)
        % Whether the bearings of the shafts in the rows i have room beside each other and the hubs of the
        % planet carriers round their shafts, or as much as in L.
        D = zeros(1, n);
        for k_ = 1:n
            if isnan(rows{k_}(i(k_), 6))
                [~, rows{k_}(i(k_), 6)] = lasts(C.shafts(k_), rows{k_}(i(k_), 1), 1);
            end
            D(k_) = rows{k_}(i(k_), 6);
        end
        room = roomBeside(arch, C, L, D);
        if room < -1e-6 && isnan(least)
            for k_ = 1:n
                [~, D(k_)] = lasts(C.shafts(k_), own(k_, 1), 1);
            end
            least = min(0, roomBeside(arch, C, L, D));
        end
        tf = room >= -1e-6 || room >= least - 1e-6;
        if ~tf || ~any(strcmp(arch, {'M1', 'M2', 'M4'}))
            return
        end
        name = sprintf('h%d_', i);
        if ~isfield(hubs, name)
            W = L;
            for k_ = 1:n
                [W.(C.shafts(k_).key).sh.d_o, W.(C.shafts(k_).key).sh.d_i] = deal(rows{k_}(i(k_), 1), rows{k_}(i(k_), 2));
            end
            hubs.(name) = gbd.cad.plan.hubsHold(W, in) || ~gbd.cad.plan.hubsHold(L, in);
        end
        tf = hubs.(name);
    end

    function share_ = shareOf(want)
        % The largest share of a fatigue strength [%] that the vibration takes with the sections want:
        % the stiffness of a shaft goes with I, its strength with its section.
        share_ = NaN;
        if ~known
            return
        end
        [m_, links] = deal(T.m, T.links);
        for k_ = 1:n
            if ~isfield(T.link, C.shafts(k_).key) || isequal(want(k_, 1:2), own(k_, :))
                continue
            end
            q = T.link.(C.shafts(k_).key);
            m_.k(q) = m_.k(q) * want(k_, 3);
            links.Ta_Nm(q) = links.Ta_Nm(q) * strengthOf(k_, want(k_, 1), want(k_, 2));
        end
        m_.K = m_.A' * (m_.k .* m_.A);
        share_ = gbd.calc.torsion.vibration(m_, links, T.in, 1, true).share;
    end

    function f = strengthOf(k, d_o, d_i)
        % The alternating torque the shaft k stands with the section d_o, d_i over that it stands in L.
        A = amplitude{k};
        q = find(A(:, 1) == d_o & A(:, 2) == d_i, 1);
        if isempty(q)
            s_ = C.shafts(k).part;
            was = gbd.calc.torsion.shaftAmplitude(s_, in);
            push = in.box_push * strcmp(s_.key, 'prop');     % an accessory gearbox bends this shaft too
            [s_.d_o, s_.d_i] = deal(d_o, d_i);
            s_.ref.sh = shaft_check(d_o, d_i, s_.T, s_.M_alt + push(1), s_.F_a, s_.T_lim, s_.M_lim + push(2), s_.F_a_lim, in);
            q = size(A, 1) + 1;
            A(q, :) = [d_o, d_i, gbd.calc.torsion.shaftAmplitude(s_, in) / was];
            amplitude{k} = A;
        end
        f = A(q, 3);
    end

    function [at, want, share] = calmed(at, want, share)
        % The lightest sections at which the vibration stays below its limit, or takes no more than in L
        % where none reach that: at, want and share as held and picked give them; at is [] when only the
        % sections of L are left. First a few sections of each shaft that differ clearly in stiffness,
        % then those between them that are lighter than the best of these.
        [COARSE, FINE, WALK] = deal(4, 14, 1500);
        V = cell(1, n);                     % per shaft d_o, d_i, stiffness, more mass, row
        for k_ = 1:n
            V{k_} = variants(k_);
        end
        for limit = unique([T.limit, max(T.limit, T.share)])
            if share <= limit
                return
            end
            best = struct('more', Inf, 'at', [], 'want', []);
            for fine = [COARSE, FINE]
                best = walked(cellfun(@(v) thinned(v, fine), V, 'UniformOutput', false), limit, best, WALK);
            end
            if ~isempty(best.at)
                [at, want] = deal(best.at, best.want);
                for k_ = 1:n                % the largest bore between two sections
                    while want(k_, 2) + 1 <= rows{k_}(at(k_), 2)
                        next_ = want;
                        next_(k_, 2:3) = [want(k_, 2) + 1, stiffness(k_, want(k_, 1), want(k_, 2) + 1)];
                        if shareOf(next_) > limit
                            break
                        end
                        next_(k_, 4) = weighed(k_, next_(k_, 1), next_(k_, 2));
                        want = next_;
                    end
                end
                share = shareOf(want);
                return
            end
        end
        [at, want] = deal([]);
    end

    function V = variants(k)
        % Every section of the shaft k, a row per diameter and bore: d_o, d_i, stiffness, more mass [kg]
        % and the row of rows{k} it belongs to. The mass goes with the square of the bore.
        V = zeros(0, 5);
        for q = find(isfinite(rows{k}(:, 4)))'
            r = rows{k}(q, :);
            if r(4) >= NONE || ~isfield(T.link, C.shafts(k).key)
                V(end + 1, :) = [r(1:4), q]; %#ok<AGROW>
                continue
            end
            if ~r(7)
                r([4 7]) = [weighed(k, r(1), r(2)), 1];
                rows{k}(q, :) = r;
            end
            bores = (r(2):-1:0)';
            half = floor(r(2) / 2);
            per = 0;
            if half < r(2)
                per = (weighed(k, r(1), half) - r(4)) / (r(2)^2 - half^2);
            end
            V = [V; repmat(r(1), numel(bores), 1), bores, stiffness(k, r(1), bores), r(4) + per * (r(2)^2 - bores.^2), ...
                repmat(q, numel(bores), 1)]; %#ok<AGROW>
        end
    end

    function best = walked(V, limit, best, most)
        % The lightest of the designs with the sections V, one of each shaft, whose vibration takes at
        % most limit [%], or best when it is lighter; at most most of them are asked.
        [more, order] = sort(summed(V));
        asks = 0;
        for q = order(more < best.more)'
            i = rowsOf(q, V);
            want_ = cell2mat(arrayfun(@(k_) V{k_}(i(k_), :), (1:n)', 'UniformOutput', false));
            at_ = want_(:, 5)';
            if banned(place(at_)) || ~fits(want_, at_)
                continue
            end
            asks = asks + 1;
            if asks > most
                break
            end
            if shareOf(want_) <= limit
                asked(at_);
                if fits(want_, at_) && stands(at_)
                    best = struct('more', sum(want_(:, 4)), 'at', at_, 'want', want_(:, 1:4));
                    break
                end
            end
        end
    end

    function tf = fits(want, at)
        % Whether the bores of want are at most those of the rows at, which are the largest ones.
        most_ = picked(at);
        tf = all(isfinite(most_(:, 4)) & want(:, 2) <= most_(:, 2));
    end

    function f = stiffness(k, d_o, d_i)
        % The stiffness of the section d_o, d_i over that of the shaft k in L.
        f = second(d_o, d_i) / second(own(k, 1), own(k, 2));
    end

    function want = picked(at)
        want = cell2mat(arrayfun(@(k_) rows{k_}(at(k_), 1:4), (1:n)', 'UniformOutput', false));
    end

    function q = place(at)
        % The place of the rows at in banned.
        q = 1 + (at - 1) * cumprod([1, cellfun(@(r) size(r, 1), rows(1:end - 1))])';
    end

    function sizes_ = sizesOf(want, ks)
        sizes_ = struct();
        for k_ = ks
            sizes_.(C.shafts(k_).key) = want(k_, 1:2);
        end
    end
end

function m = summed(G)
% The mass [kg] that the rows of G add, one of each shaft, for every choice of them (column 4).
m = 0;
for g = G
    m = reshape(m + reshape(g{1}(:, 4), 1, []), [], 1);
end
end

function i = rowsOf(q, G)
% The row of each shaft in the choice q of summed(G).
i = zeros(1, numel(G));
for k = 1:numel(G)
    i(k) = 1 + mod(q - 1, size(G{k}, 1));
    q = 1 + (q - i(k)) / size(G{k}, 1);
end
end

function V = thinned(V, steps)
% The lightest section of each class of stiffness, steps of them for a factor e.
V = sortrows(V, 4);
[~, first] = unique([round(log(V(:, 3)) * steps), V(:, 4) >= 1e5], 'rows', 'stable');
V = V(first, :);
end

function G = sectionsOf(x, in)
% The sections of the shaft x that are strong enough and hold the conditions of their own (gbd.size.
% sections): a row d_o, d_i [mm] and I over the one it has.
I0 = second(x.part.d_o, x.part.d_i);
G = gbd.size.sections(x.part, in, stiffer(x) * I0, x.least(1));
G(:, 3) = second(G(:, 1), G(:, 2)) / I0;
end

function I = second(d_o, d_i)
I = pi / 64 * (d_o.^4 - d_i.^4);
end

% ---------------------------------------------------------------- what was done

function [R, T] = whatWasDone(first, last, changed, was, is, eased)
% R: a record per diameter that changed and per condition that still fails. T: per shaft its key,
% tag and name, its diameters before and after and what the conditions give before and after.
R = gbd.size.record();
T = struct('key', {}, 'tag', {}, 'name', {}, 'from', {}, 'to', {}, 'values', {}, 'causes', {});
turn = [was.torsion.share, is.torsion.share, is.torsion.limit];
for k = 1:numel(is.shafts)
    [a, b] = deal(was.shafts(k), is.shafts(k));
    [d, e] = deal(first.(a.key).sh, last.(a.key).sh);
    v = struct('deflection', [a.y, b.y, a.y_lim], 'tilt', [a.tilt, b.tilt, a.tilt_lim], ...
        'bearing', [nnz(~a.n_ok), nnz(~b.n_ok), 0]);
    if a.core(1) > a.core(2)
        v.core = [a.core(1), b.core];
    end
    if a.nose(1) > a.nose(2)
        v.nose = [a.nose(1), b.nose];
    end
    if a.box(1) > a.box(2)
        v.box = [a.box(1), b.box];
    end
    causes = fieldnames(v)';
    causes = causes(cellfun(@(c) v.(c)(1) > v.(c)(3), causes));
    if d.d_o < a.least(1)                   % the value before and the one asked for, NaN when cured
        c = 'heat';                         % the life [h]
        if a.least(3) == 0
            c = 'seat';                     % what holds the warm inner ring on the shaft [µm]
        end
        v.(c) = [a.least(2), NaN, a.least(3)];
        if e.d_o < a.least(1)
            v.(c)(2) = a.least(2);
        end
        causes{end + 1} = c; %#ok<AGROW>
    end
    grown = isfield(changed, a.key);
    grown = grown && any([d.d_o, d.d_i] ~= [e.d_o, e.d_i]);
    if grown && e.d_o == d.d_o && isfield(eased, a.key) && ~isempty(causes)
        % the bore alone cures nothing of the shaft's own diameter: it made the design lighter
        t = struct('causes', {[causes, {'lighter'}]}, 'values', setfield(v, 'lighter', eased.(a.key))); %#ok<SFLD>
        if isequal(gbd.size.reasons(t), {'lighter'})
            [causes, v] = deal(t.causes, t.values);
        end
    elseif grown && isempty(causes)
        if isfield(eased, a.key)
            [causes, v.lighter] = deal({'lighter'}, eased.(a.key));
        else
            [causes, v.torsion] = deal({'torsion'}, turn);
        end
    end
    for c = causes
        R(end + 1) = gbd.size.record('shaft_d_o', a.key, 'mm', [d.d_o, e.d_o], c{1}, v.(c{1})); %#ok<AGROW>
        if grown
            R(end + 1) = gbd.size.record('shaft_d_i', a.key, 'mm', [d.d_i, e.d_i], c{1}, v.(c{1})); %#ok<AGROW>
        end
    end
    T(end + 1) = struct('key', a.key, 'tag', a.part.tag, 'name', {{a.part.label_tr, a.part.label_en}}, ...
        'from', [d.d_o, d.d_i], 'to', [e.d_o, e.d_i], 'values', v, 'causes', {causes}); %#ok<AGROW>
end
if turn(2) > turn(3) && ~any(strcmp({R.cond}, 'torsion'))
    R(end + 1) = gbd.size.record('shaft_d_o', '', 'mm', [NaN, NaN], 'torsion', turn);
end
end
