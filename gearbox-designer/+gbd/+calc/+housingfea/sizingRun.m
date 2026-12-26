function F = sizingRun(res, t, coarser)
%SIZINGRUN One solution of the housing of a design with given thicknesses, against what its loads ask for.
%   F = gbd.calc.housingfea.sizingRun(res, t, coarser): t 1x9 the thickness of each zone [mm] in the order of
%   gbd.calc.housingfea.zoneNames (that of the flange is not used), [] for those of res.detail; the elements are
%   coarser times as long as the tool takes them. With several numbers it is solved with each of these meshes: the
%   tilts are those of the first, of a stress the largest counts, as on the page (gbd.calc.housingfea.meshPair). A
%   casting solved before with the same loads is not solved again (gbd.calc.housingfea.solvedCase). F has the fields
%     t, kg     the thicknesses and the mass of the cast parts [kg]
%     zoneKg    1x9, the share of each zone in that mass
%     there     1x9 logical, the zones this housing has; ribs the number of ribs round a nose, nose its inner radius [mm]
%     g         struct array of the conditions: id, a and b (the parts of a mesh), zone (number of the zone or NaN),
%               use, the used part of what is allowed, 1 at the limit, load ('limit', 'life' or 'rated'), sense (1 or
%               2, the sense of the torque of a condition that stands once for each, otherwise 0), need, how many times
%               the tilt of the housing is what this condition allows, Inf where even a housing that does not give is
%               not enough; equal to use for the others. Above 1 where use is, but in step with the walls. The teeth of
%               the planets are always among them, where planets drive the propeller, and with them the tilt that a
%               thin disc ('disc') or a flexible pin ('pin') bears
%     nodes     about how many nodes the mesh of this housing has with the elements of the page
%     unread    how many places between two ribs the first mesh reads no stress at: the page then does not judge
%     helix     the helix corrections and crowns the use of the meshes counts on (gbd.calc.housingfea.helixOf)
%     planets   1x4 struct array, for each set of gbd.calc.housingfea.designSets: X and M, what gbd.calc.housingfea.crownFor
%               needs, mate, the other parts of the meshes; empty where no planets drive the propeller. At the design
%               torque the first of X has the gaps of the bearings in the middle, the others (worst) at the ends of
%               their ranges, where the teeth need the safety factors of that state alone (gbd.calc.housingfea.worstGaps)
%   Walls too thick for the room between the gears give no housing: the error gbd:calc:housingfea:plan, from which
%   gbd.calc.housingfea.sizeHousing turns back half the way.
%   The vibrations are not among the conditions (gbd.calc.housingfea.compute says why).

S = gbd.calc.housingfea.spec();
x = res;
if ~isempty(t)
    x = gbd.calc.housingfea.withWalls(res, t);
end
try
    sets = gbd.calc.housingfea.designSets(x);
catch e
    if ~strcmp(e.identifier, 'gbd:cad:housing')
        rethrow(e)
    end
    error('gbd:calc:housingfea:plan', '%s', gbd.ui.str('ladder_no_plan', 'en'));     % the search goes on with thinner ones
end
[r, in] = deal(cell(1, 4));
for k = 1:4
    in{k} = gbd.calc.defaults(S);
    for f = reshape(fieldnames(sets(k).values), 1, [])
        in{k}.(f{1}) = sets(k).values.(f{1});
    end
    r{k} = gbd.calc.housingfea.readHousing(in{k});
    if isempty(r{k}.H)
        error('gbd:calc:housingfea:sizing', '%s', strjoin(string({r{k}.faults.msg_en}), ' '));
    end
    [r{k}.H.over, r{k}.H.rest] = deal(max(in{k}.KAv, 1), in{k}.rest_um);
end
H = r{1}.H;

% ---- the solution
more = [false(3, numel(H.seats)); repmat(strcmp({H.seats.role}, 'ring'), 2, 1); false(1, numel(H.seats))];
for k = 1:4
    loads = vertcat(r{k}.H.seats.F).';
    more([1 2 3 6], :) = more([1 2 3 6], :) | loads ~= 0;
end
[seats, at, o] = gbd.calc.housingfea.modelOf(r{1}, in{1}, 0, more);
o.supports = {'rim'};
for k = 1:4
    r{k}.J = [];
    if ~strcmp(in{k}.cpl_type, 'none')
        r{k}.J = gbd.calc.housingfea.jointOf(in{k});
    end
    seat = vertcat(r{k}.H.seats(at).F).';
    r{k}.Q = zeros(6, numel(at));
    r{k}.Q([1 2 3 6], :) = seat .* [1; 1; 1; 1000];
end
q = cell(1, numel(coarser));
for k = 1:numel(q)
    o.h = coarser(k) * gbd.calc.housingfea.elementSize(H);
    q{k} = gbd.calc.housingfea.solvedCase(r, seats, at, o, cellfun(@(r) {r.Q}, r));
end
peak = cellfun(@(q) vertcat(q.peak{:}), q, 'UniformOutput', false);
peak = cat(3, peak{:});                              % the load, the zone, the mesh
[longest, k] = min(coarser);
nodes = q{k}.nodes * longest ^ 1.25;                 % the housings of six engines, with elements up to twice as long: within 15 %
q = q{1};
alloy = in{1}.rho_kgm3 / (gbd.cad.material(r{1}.parts(1).material).rho * 1e9);     % the parts are drawn in A357
F = struct('t', t, 'kg', alloy * sum([r{1}.parts.mass_kg]), 'g', [], 'helix', [], 'there', q.volume > 0, ...
    'nodes', nodes, 'unread', q.unread, 'planets', struct('X', cell(1, 4), 'M', [], 'mate', []), 'ribs', 0, 'nose', H.nose_d / 2);
if ~isempty(H.ribs)
    F.ribs = H.ribs.n;
end

% ---- what the loads do
[tilts, F.helix] = tiltUse(q.case);
F.g = tilts;
F.zoneKg = F.kg * q.volume / sum(q.volume);
for k = 1:4
    s = gbd.calc.housingfea.strengthOf(H, permute(peak(k, :, :), [3 2 1]), in{k});
    [use, load] = deal(1 ./ min(s.yield, s.rupture), 'limit');
    if mod(k, 2) == 1
        [use, load] = deal(max(use, 1 ./ s.fatigue), 'life');
    end
    for z = find(use > 0)
        F.g(end + 1) = struct('id', 'stress', 'a', '', 'b', '', 'zone', z, 'use', use(z), 'load', load, 'sense', 1 + (k > 2), 'need', use(z));
    end
end

    function [g, helix] = tiltUse(solution)
        % The conditions on the tilts: the teeth of two shafts with their helix corrected for the mean of both
        % senses and one crown for what is left, the coupling, and the teeth of the planets with one crown.
        g = struct('id', {}, 'a', {}, 'b', {}, 'zone', {}, 'use', {}, 'load', {}, 'sense', {}, 'need', {});
        LEAST = gbd.audit.limit('teeth_tilted', 'W') * [1 1];
        R = struct('case', solution);
        [a, w] = deal(cell(1, 2));                 % the gaps in the middle, and at the ends of their ranges
        for j = 1:2
            h = r{2 * j - 1};
            [h.H.meshes.helix] = deal(0);
            a{j} = gbd.calc.housingfea.respond(R, h.Q, h.H, at, h.pair, h.J, false);
            w{j} = gbd.calc.housingfea.worstGaps(a{j}, h.Q, h.H, at, h.pair);
        end
        two = isfinite([H.meshes.dir]);
        helix = struct('a', {}, 'b', {}, 'um', {}, 'crown', {});
        for j = find(two)
            helix(end + 1) = struct('a', H.meshes(j).a, 'b', H.meshes(j).b, 'um', round((a{1}.f_um(j) + a{2}.f_um(j)) / 2), ...
                'crown', 0); %#ok<AGROW>
            m = H.meshes(j);
            left = {a{1}.f_um(j) - helix(end).um, a{2}.f_um(j) - helix(end).um};
            least = {[], []};
            for e = [w{:}]
                left = [left, num2cell(e.f_um(:, j).' - helix(end).um)]; %#ok<AGROW>
                least = [least, {LEAST, LEAST}]; %#ok<AGROW>
            end
            m = gbd.calc.housingfea.correction(struct('f', left, 'w', m.w, 'c', m.c, 'KHb', m.KHb, 'KHb_made', m.KHb_made, 'SH', m.SH, 'SF', m.SF, ...
                'over', H.over, 'least', least), in{1}.SH_min, in{1}.SF_min);
            helix(end).crown = round(m.crown);
        end
        used = NaN(2, numel(H.meshes));
        planets = struct('X', [], 'M', []);
        for j = 1:2
            h = r{2 * j - 1};
            um = num2cell(zeros(1, numel(H.meshes)));
            um(two) = {helix.um};
            [h.H.meshes.helix] = um{:};
            um(two) = {helix.crown};
            [h.H.meshes.crown] = um{:};
            A = gbd.calc.housingfea.respond(R, h.Q, h.H, at, h.pair, h.J, false);
            far = gbd.calc.housingfea.worstGaps(A, h.Q, h.H, at, h.pair);
            if any(two)
                [h.H.meshes, B, C] = deal(h.H.meshes(two), A, far);
                [B.f_um, B.X, B.on] = deal(A.f_um(two), [], []);
                if ~isempty(C)
                    C.f_um = far.f_um(:, two);
                end
                T = gbd.calc.housingfea.corrections(h.H, B, in{1}.SH_min, in{1}.SF_min, NaN, C);
                used(j, two) = max([T.real] ./ [T.allowed], [T.real_w] ./ [T.allowed_w]);
            end
            if ~isempty(A.float) && any(strcmp(in{1}.cpl_type, {'coupling', 'gear'}))
                g(end + 1) = struct('id', 'coupling', 'a', '', 'b', '', 'zone', NaN, ...
                    'use', 1000 * A.float.joint / in{1}.cpl_angle_mrad, 'load', 'rated', 'sense', j, 'need', NaN); %#ok<AGROW>
            end
            if ~isempty(A.on)
                m = r{2 * j - 1}.H.meshes(A.on);
                m = struct('f', num2cell(A.f_um(A.on)), 'w', {m.w}, 'c', {m.c}, 'KHb', {m.KHb}, 'KHb_made', {m.KHb_made}, 'SH', {m.SH}, 'SF', {m.SF}, ...
                    'over', H.over, 'least', []);
                [x1, m1, mate] = deal(A.X, m, {r{2 * j - 1}.H.meshes(A.on).b});
                if ~isempty(far)
                    for i = 1:numel(far.X)
                        f = num2cell(far.f(i, :));
                        [m1.f] = f{:};
                        [m1.least] = deal(LEAST);
                        m = [m, m1]; %#ok<AGROW>
                    end
                    [x1, mate] = deal([x1, far.X], repmat(mate, 1, 1 + numel(far.X)));
                end
                planets = struct('X', [planets.X, x1], 'M', [planets.M, m]);
                F.planets(2 * j - 1) = struct('X', x1, 'M', m, 'mate', {mate});
                h = r{2 * j};                        % the balance of the carrier under the largest load
                A = gbd.calc.housingfea.respond(R, h.Q, h.H, at, h.pair, h.J, false);
                F.planets(2 * j) = struct('X', A.X, 'M', [], 'mate', []);
            end
        end
        for j = find(two)
            g(end + 1) = struct('id', 'teeth', 'a', H.meshes(j).a, 'b', H.meshes(j).b, 'zone', NaN, ...
                'use', max(used(:, j)), 'load', 'rated', 'sense', 0, 'need', NaN); %#ok<AGROW>
        end
        for j = 1:numel(g)
            g(j).need = g(j).use;
        end
        if ~isempty(planets.X)
            v = gbd.calc.housingfea.crownFor(planets.X, planets.M, in{1}.SH_min, in{1}.SF_min, false);
            g(end + 1) = struct('id', 'planets', 'a', 'prop', 'b', '', 'zone', NaN, ...
                'use', 1 / scoreOf(planets.M, v, in{1}.SH_min, in{1}.SF_min), 'load', 'rated', 'sense', 0, 'need', NaN);
            g(end).need = needOf(planets.X, planets.M, in{1}.SH_min, in{1}.SF_min, g(end).use);
            [parts, stiff] = deal(partUse(v.um, 1), partUse(v.um, 0));
            for j = 1:numel(parts)
                p = parts(j);
                need = max((p.use - stiff(j).use) / (1 - stiff(j).use), 0);
                if stiff(j).use >= 1
                    need = Inf;
                end
                g(end + 1) = struct('id', p.id, 'a', 'prop', 'b', '', 'zone', NaN, 'use', p.use, 'load', p.load, 'sense', 0, ...
                    'need', need); %#ok<AGROW>
            end
        end
    end

    function p = partUse(um, share)
        % The tilt of a thin disc and of a flexible pin with the crown um of the planets [µm], as a part of what each
        % bears for the whole life and once at the largest load, with this share of the tilt of the housing. One that
        % bears none is no matter of the housing.
        p = struct('id', {}, 'use', {}, 'load', {});
        layout = gbd.calc.shared.designPlan(x).layout;
        [turn, hold] = deal([0 0]);
        for j = [2 1]                                % the limit load first, then the worst gaps beside it
            y = [F.planets([j, j + 2]).X];           % for the life the gaps in the middle, once the worst ones
            [~, turn(j), hold(j)] = gbd.calc.housingfea.planetTilt(y(~[y.worst]), um / H.over, 1, share);
            if any([y.worst])
                [~, t2, h2] = gbd.calc.housingfea.planetTilt(y([y.worst]), um / H.over, 1, share);
                [turn(2), hold(2)] = deal(max(turn(2), t2), max(hold(2), h2));
            end
        end
        if strcmp(layout.coupling.type, 'diaphragm')
            [~, ~, most] = gbd.calc.housingfea.discChecks(layout.coupling, x.R.in, x.R.in.n_prop);
            p = [p, twice('disc', [turn(1), max(turn)] ./ most)];
        end
        m = layout.mount;
        if ~isempty(m) && strcmp(m.kind, 'flexpin')
            [~, most] = gbd.calc.housingfea.pinCore(m.flex, x.R.in, gbd.arch.parts(x).planetary(end).ref.n_c, [0 0]);
            p = [p, twice('pin', hold / m.flex.k ./ [most(1), min(most(2), m.flex.angle(2))])];
        end
        p = p(isfinite([p.use]));
    end
end

function s = scoreOf(M, v, SH_min, SF_min)
% The least of what the meshes M keep of their safety factors over what is asked of each.
[SH, SF] = gbd.calc.housingfea.leastOf(M, SH_min, SF_min);
s = min([v.SH ./ SH, v.SF ./ SF]);
end

function need = needOf(X, M, SH_min, SF_min, use)
% How many times the tilt of the housing is that with which the teeth of the planets just hold, the crown the best for
% each: what the walls change goes with their thickness, the load on the teeth has a part they cannot change.
% Between 1/4 and Inf, from two steps between a share that holds and one that does not.
    function u = at(part)
        r = gbd.calc.housingfea.correction(M, SH_min, SF_min, ...
            @(C, s, p) gbd.calc.housingfea.planetTilt(X, C, s, p * part), NaN);
        u = 1 / scoreOf(M, r, SH_min, SF_min);
    end
if isnan(use)
    need = NaN;
    return
end
if use > 1
    [a, b, ua, ub] = deal(0, 1, at(0), use);
    if ua > 1
        need = Inf;
        return
    end
else
    [a, b, ua, ub] = deal(1, 2, use, at(2));
    while ub <= 1 && b < 4
        [a, b, ua] = deal(b, 2 * b, ub);
        ub = at(b);
    end
    if ub <= 1
        need = 1 / b;
        return
    end
end
q = a + (b - a) * (1 - ua) / (ub - ua);
for k = 1:2
    q = min(max(q, a + 0.1 * (b - a)), b - 0.1 * (b - a));
    u = at(q);
    if u <= 1
        [a, ua] = deal(q, u);
    else
        [b, ub] = deal(q, u);
    end
    q = a + (b - a) * (1 - ua) / (ub - ua);
end
need = 1 / q;
if use > 1
    need = max(need, use);
end
end

function p = twice(id, use)
% The same condition for the load of the design over the life and once for the largest load.
p = struct('id', id, 'use', num2cell(use), 'load', {'life', 'limit'});
end
