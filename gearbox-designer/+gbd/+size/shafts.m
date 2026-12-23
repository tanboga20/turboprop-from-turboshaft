function [L, sized] = shafts(arch, S, in, L, build)
%SHAFTS The shafts of a design in diameters at which the conditions beside the strength hold too.
%   [L, sized] = gbd.size.shafts(arch, S, in, L, build): L is the selected design of the
%   architecture arch ('M0' to 'M4'), S the inputs of the run, in its legacy-form inputs and
%   build a function handle that builds the same teeth again from legacy-form inputs,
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
%     torsion     the torsional vibration in steady running takes no more than the fatigue strength
%                 of any shaft or mesh, by the best estimate (gbd.calc.torsion.vibration). The
%                 stiffness of a shaft goes with I as well, up or down. Without the inertia of the
%                 turbine this is not judged
%   S.least_bore, when it is there and its field arch is arch, is the option 'LeastBore' of gbd.run:
%   per shaft [d_o life asked], the diameter from which on its bearings last at the temperatures
%   of the design [mm], the longest life at the diameter before and the one asked for [h]
%   (gbd.size.settle). It is one more condition, 'heat'.
%   A shaft that fails gets the diameters with the least mass, shaft and bearings by the mass
%   model, at which its strength and these conditions hold: the diameter in steps of
%   in.shaft_step, the bore in whole millimetres up to a share of the diameter (gbd.size.limits). The torsion comes last, with
%   one shaft or with two. The design is then built again, and the check begins anew, because
%   a shaft changes the inertias and the tilt; after a few rounds it stops (gbd.size.limits). A shaft that passes
%   everything keeps the diameters of the search. Thicker shafts have larger bearings and, in a
%   planet carrier, a larger hub: diameters at which the bearings of two shafts side by side would run
%   into each other, or the hub into the planet pins (gbd.cad.plan.hubsHold), are not taken.
%
%   sized has the fields shafts ([d_o d_i] [mm] per shaft that was changed), records (gbd.size.
%   record, one per change: size 'shaft_d_o' or 'shaft_d_i', its condition and what that gives
%   before and after), rounds, table (per shaft its key, tag, name {tr, en}, from and to [d_o d_i],
%   values, a field [before after limit] per condition, 'bearing' being the number of places
%   without a bearing, and causes, the conditions it failed) and torsion ([before after limit],
%   the largest share of a fatigue strength that the vibration takes [%]). A condition that no diameter cures has a
%   record too, with the size it already had. When nothing fails L comes back as it is.

lim = gbd.size.limits();
sized = struct('shafts', struct(), 'records', gbd.size.record(), 'rounds', 0, 'table', [], 'torsion', []);
first = L;
fails = [];
in.nose_room = gbd.cad.plan.flangeRoom(S);
for round = 1:lim.rounds
    C = conditions(arch, S, in, L);
    if isempty(fails)
        fails = C;                          % what the design of the search gives
    end
    again = @(want) rebuilt(build, in, sized.shafts, want);
    least = min(0, roomBeside(arch, S, in, L));
    hubs = gbd.cad.plan.hubsHold(L, in);
    fits = @(want) fitsWell(again(want), arch, S, in, least, hubs);
    want = localNeeds(C, in, fits);
    if isempty(fieldnames(want))
        want = torsionNeeds(C, in, again, fits);
    end
    if isempty(fieldnames(want))
        break
    end
    [N, next] = again(want);
    if isempty(N) || isequal(next, sized.shafts)
        break
    end
    [L, sized.shafts, sized.rounds] = deal(N, next, round);
end
[sized.records, sized.table] = whatWasDone(first, L, sized.shafts, fails, C);
sized.torsion = [fails.torsion.share, C.torsion.share, C.torsion.limit];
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

function tf = fitsWell(N, arch, S, in, least, hubs)
% Whether there is a design N, its shafts side by side have at least the room least [mm] and, where
% hubs asks for it, the hubs of its planet carriers have room round their shafts.
tf = ~isempty(N) && (~hubs || gbd.cad.plan.hubsHold(N, in)) && roomBeside(arch, S, in, N) >= least - 1e-6;
end

function room = roomBeside(arch, S, in, L)
% The least distance [mm] between the outer rings of the bearings of two shafts side by side, negative
% where they run into each other. The bearings on both sides of a gear pair stand in the same walls, so
% there the centre distance has to be larger than both radii. The ball bearing of the propeller
% shaft stands ahead of the walls and does not count. Inf where all shafts are on one axis.
beside = struct('M0', {{'s', 'inp', 'prop'}}, 'M1', {{'s1', 'inp', 'mid'}}, 'M3', {{'s1', 'inp', 'idler'; 's2', 'idler', 'prop'}});
room = Inf;
if ~isfield(beside, arch)
    return
end
res = struct('ok', true, 'params', S, 'arch', arch, 'R', struct('best', L, 'in', in));
P = gbd.arch.parts(res);
B = gbd.calc.bearing.designSets(res);
D = struct();
for s = P.shafts
    D.(s.key) = 0;
    for b = B(startsWith({P.bearings.key}, [s.key '_']) & ~strcmp({P.bearings.key}, 'prop_QJ'))
        pick = gbd.calc.bearing.choose(b.values);
        if strcmp(pick.result, 'none')      % the size the part plan shows then
            D.(s.key) = max(D.(s.key), gbd.cad.rule('bearing_D_slope') * s.d_o + gbd.cad.rule('bearing_D_offset'));
        else
            D.(s.key) = max(D.(s.key), gbd.calc.bearing.rowOf(pick.designation).D);
        end
    end
end
for q = beside.(arch)'
    room = min(room, L.(q{1}).g.a - (D.(q{2}) + D.(q{3})) / 2);
end
end

% ---------------------------------------------------------------- the conditions

function C = conditions(arch, S, in, L)
% The shafts of the design and what the conditions give: C.shafts per shaft its part (gbd.arch.
% parts), the factor of I it needs for the deflection and the tilt, their value and limit, the
% input sets of its bearings and whether each has a bearing; C.torsion.
res = struct('ok', true, 'params', S, 'arch', arch, 'R', struct('best', L, 'in', in));
P = gbd.arch.parts(res);
B = gbd.calc.bearing.designSets(res);
run = gbd.arch.brgRun(S);
lim = gbd.size.limits();
C.shafts = struct('key', {}, 'part', {}, 'y', {}, 'y_lim', {}, 'tilt', {}, 'tilt_lim', {}, 'case', {}, 'sets', {}, 'n_ok', {}, 'least', {}, 'core', {}, ...
    'nose', {}, 'known', {});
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
        'case', run.tilt_mrad, 'sets', B(at), 'n_ok', [], 'least', [0 NaN NaN], 'core', [0 Inf], 'nose', [0 Inf], ...
        'known', containers.Map('KeyType', 'double', 'ValueType', 'any'));
    if strcmp(s.key, 'prop')
        x.nose = [gbd.cad.plan.flangeNose(in, s.d_o, s.d_i, in.nose_room), in.nose_room];
    else
        x.core = core(s, s.d_o, s.d_i, in);
    end
    if isfield(S, 'least_bore') && isfield(S.least_bore, s.key) && strcmp(S.least_bore.arch, arch)
        x.least = S.least_bore.(s.key);
    end
    x.n_ok = arrayfun(@(b) hasBearing(b, s.d_o, 1), x.sets);
    x.known(s.d_o) = [~all(x.n_ok), Inf, false];
    if all(x.n_ok)
        x.known(s.d_o) = [0, 1, false];
    end
    C.shafts(end + 1) = x;
end
C.torsion = torsionOf(res);
end

function t = core(s, d_o, d_i, in)
% [stress allowed], the torsion of the shaft s below the teeth of its spline at the limit load [MPa],
% a row per bore of d_i [mm].
S = gbd.cad.plan.plainSpline(s.T_lim, d_o, d_i(1), in.shaft_sy);
tau = 16e3 * s.T_lim * S.D_i ./ (pi * (S.D_i^4 - d_i(:).^4));
tau(d_i(:) >= S.D_i) = Inf;                 % the teeth cut through the wall
t = [tau, repmat(S.tau_all, numel(tau), 1)];
end

function tf = hasBearing(set, d, stiffer)
% Whether the catalogue has a bearing of the bore d for a place, on a shaft that is stiffer by
% the factor given.
v = set.values;
v.d_mm = d;
if isfield(v, 'shaft_tilt_mrad')
    v.shaft_tilt_mrad = v.shaft_tilt_mrad / stiffer;
end
pick = gbd.calc.bearing.choose(v);
tf = ~strcmp(pick.result, 'none');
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
in = gbd.calc.defaults(gbd.calc.torsion.spec());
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
[T.m, T.links, T.in] = deal(c.model, c.links, in);
T.share = gbd.calc.torsion.vibration(T.m, T.links, in, 1).share;
end

% ---------------------------------------------------------------- the diameters

function want = localNeeds(C, in, fits)
% The diameters of the shafts that fail a condition of their own; fits says whether there is a
% design with diameters.
want = struct();
for k = 1:numel(C.shafts)
    x = C.shafts(k);
    need = stiffer(x);
    if need <= 1 && all(x.n_ok) && x.part.d_o >= x.least(1) && x.core(1) <= x.core(2) ...
            && x.nose(1) <= x.nose(2)
        continue
    end
    T = sections(x.part, in, need * second(x.part.d_o, x.part.d_i));
    for q = 1:height(T)
        f = T.I(q) / second(x.part.d_o, x.part.d_i);
        if T.d_o(q) >= x.least(1) && lasts(x, T.d_o(q), f) && fits(struct(x.key, [T.d_o(q), T.d_i(q)]))
            want.(x.key) = [T.d_o(q), T.d_i(q)];
            break
        end
    end
end
end

function f = stiffer(x)
% The factor of I that brings the deflection and the tilt of the shaft x to their limits.
room = max(x.tilt_lim - x.case, 0);
f = max([x.y / x.y_lim, (x.tilt - x.case) / room]);
f(isnan(f)) = 0;
end

function want = torsionNeeds(C, in, again, fits)
% The diameters of one shaft or of two that add the least mass and keep the vibration small.
% again builds the design with diameters, [] where a gear does not fit on its shaft; such a
% diameter rules out the larger ones of its shaft. fits says whether the bearings have room too.
want = struct();
T = C.torsion;
if isempty(T.m) || ~(T.share > T.limit)
    return
end
keys = fieldnames(T.link);
calm = @(size_) vibrationWith(T, C, in, size_) <= T.limit;
G = cell(1, numel(keys));
best = Inf;
for k = 1:numel(keys)
    x = C.shafts(strcmp({C.shafts.key}, keys{k}));
    I0 = second(x.part.d_o, x.part.d_i);
    G{k} = sections(x.part, in, max(stiffer(x), 0) * I0);
    G{k}.f = G{k}.I / I0;
    G{k}.more = G{k}.mass - massOf(x.part, x.part.d_o, x.part.d_i, in);
    top = Inf;
    for d_o = unique(G{k}.d_o(G{k}.d_o > x.part.d_o))'
        if isempty(again(struct(keys{k}, [d_o, G{k}.d_i(find(G{k}.d_o == d_o, 1))])))
            top = d_o;
            break
        end
    end
    G{k} = G{k}(G{k}.d_o < top, :);
    for q = find(G{k}.more < best)'
        size_ = struct(keys{k}, [G{k}.d_o(q), G{k}.d_i(q)]);
        if calm(size_) && lasts(x, G{k}.d_o(q), G{k}.f(q)) && fits(size_)
            [best, want] = deal(G{k}.more(q), size_);
            break
        end
    end
end
if numel(keys) < 2
    return
end
for pair = nchoosek(1:numel(keys), 2)'      % two shafts: the lightest section of each stiffness
    [a, b] = deal(thinned(G{pair(1)}), thinned(G{pair(2)}));
    [i, j] = ndgrid(1:height(a), 1:height(b));
    more = a.more(i) + b.more(j);
    [more, order] = sort(more(:));
    for n = 1:nnz(more < best)
        [r, s] = deal(i(order(n)), j(order(n)));
        size_ = struct(keys{pair(1)}, [a.d_o(r), a.d_i(r)], keys{pair(2)}, [b.d_o(s), b.d_i(s)]);
        if calm(size_) && lasts(C.shafts(strcmp({C.shafts.key}, keys{pair(1)})), a.d_o(r), a.f(r)) ...
                && lasts(C.shafts(strcmp({C.shafts.key}, keys{pair(2)})), b.d_o(s), b.f(s)) && fits(size_)
            [best, want] = deal(more(n), size_);
            break
        end
    end
end
end

function tf = lasts(x, d_o, f)
% Whether every bearing place of the shaft x has a bearing of the bore d_o on a shaft that is
% stiffer by the factor f. A stiffer shaft tilts its bearings less and they last longer. So
% x.known keeps per diameter the largest factor that failed, the smallest one that held and
% whether a rigid shaft was tried, which rules out the diameter when that fails too.
at = [0, Inf, false];
if isKey(x.known, d_o)
    at = x.known(d_o);
end
if f > at(1) && f < at(2)
    if holds(f)
        at(2) = f;
    elseif ~at(3) && ~holds(Inf)
        at([1 3]) = [Inf, true];
    else
        at([1 3]) = [f, true];
    end
    x.known(d_o) = at;
end
tf = f >= at(2);

    function yes = holds(f)
        yes = true;
        for b = x.sets
            yes = yes && hasBearing(b, d_o, f);
        end
    end
end

function G = thinned(G)
% The lightest section of each of STEPS classes of stiffness, lightest first.
STEPS = 40;
G = sortrows(G, 'mass');
class = round(log(G.f) * STEPS / 3);
[~, first] = unique(class, 'stable');
G = G(first, :);
end

function share = vibrationWith(T, C, in, size_)
% The largest share of a fatigue strength [%] that the vibration takes with the shaft diameters
% size_, a field [d_o d_i] per shaft: its stiffness goes with I, its strength with its section.
for key = fieldnames(size_)'
    s = C.shafts(strcmp({C.shafts.key}, key{1})).part;
    q = T.link.(key{1});
    was = gbd.calc.torsion.shaftAmplitude(s, in);
    T.m.k(q) = T.m.k(q) * second(size_.(key{1})(1), size_.(key{1})(2)) / second(s.d_o, s.d_i);
    [s.d_o, s.d_i] = deal(size_.(key{1})(1), size_.(key{1})(2));
    s.ref.sh = shaft_check(s.d_o, s.d_i, s.T, s.M_alt, s.F_a, s.T_lim, s.M_lim, s.F_a_lim, in);
    T.links.Ta_Nm(q) = T.links.Ta_Nm(q) * gbd.calc.torsion.shaftAmplitude(s, in) / was;
end
T.m.K = T.m.A' * (T.m.k .* T.m.A);
share = gbd.calc.torsion.vibration(T.m, T.links, T.in, 1).share;
end

function T = sections(s, in, I_min)
% The sections of the shaft s that are strong enough and have at least I_min [mm^4], lightest
% first: d_o, d_i [mm], I, mass [kg]. Of the propeller shaft those that the published flange goes
% round, when there are any.
lim = gbd.size.limits();
rows = zeros(0, 4);
for d_o = s.d_o:in.shaft_step:min(s.d_o + lim.more, in.shaft_d_max)
    bores = floor(lim.thin * d_o):-1:0;
    if ~strcmp(s.key, 'prop')
        t = core(s, d_o, bores, in);
        bores = bores(t(:, 1) <= t(:, 2));
    end
    for d_i = bores
        I = second(d_o, d_i);
        if I >= I_min && shaft_check(d_o, d_i, s.T, s.M_alt, s.F_a, s.T_lim, s.M_lim, s.F_a_lim, in).ok
            rows(end + 1, :) = [d_o, d_i, I, massOf(s, d_o, d_i, in)]; %#ok<AGROW>
        end
    end
end
if strcmp(s.key, 'prop') && isfinite(in.nose_room)
    goes = arrayfun(@(a, b) gbd.cad.plan.flangeNose(in, a, b, in.nose_room) <= in.nose_room, rows(:, 1), rows(:, 2));
    if any(goes)                            % otherwise the flange stays an open condition
        rows = rows(goes, :);
    end
end
T = sortrows(array2table(rows, 'VariableNames', {'d_o', 'd_i', 'I', 'mass'}), {'mass', 'd_o'});
end

function m = massOf(s, d_o, d_i, in)
% The mass [kg] of the shaft over the length between and beyond its supports and of its three
% bearings, by the mass model.
long = s.crit.L;
if strcmp(s.crit.model, 'overhung')
    long = long + s.crit.a;
end
m = rgb_mass('shaft', in, d_o, d_i, long);
if ~startsWith(s.key, {'quill', 'inter'})   % these two run without bearings
    m = m + 3 * rgb_mass('bearing', in, d_o, 1);
end
end

function I = second(d_o, d_i)
I = pi / 64 * (d_o^4 - d_i^4);
end

% ---------------------------------------------------------------- what was done

function [R, T] = whatWasDone(first, last, changed, was, is)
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
    causes = fieldnames(v)';
    causes = causes(cellfun(@(c) v.(c)(1) > v.(c)(3), causes));
    if d.d_o < a.least(1)                   % the life before and the one asked for, NaN when cured
        v.heat = [a.least(2), NaN, a.least(3)];
        if e.d_o < a.least(1)
            v.heat(2) = a.least(2);
        end
        causes{end + 1} = 'heat'; %#ok<AGROW>
    end
    grown = isfield(changed, a.key);
    if grown && isempty(causes)
        [causes, v.torsion] = deal({'torsion'}, turn);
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
