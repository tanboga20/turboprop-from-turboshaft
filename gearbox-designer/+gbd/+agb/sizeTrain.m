function [X, why, known] = sizeTrain(q, Y, t, A, in, opt)
%SIZETRAIN Sizes a placed accessory train: every mesh, shaft and bearing.
%   [X, why, known] = gbd.agb.sizeTrain(q, Y, t, A, in)
%   [X, why, known] = gbd.agb.sizeTrain(q, Y, t, A, in, opt)
%
%   q is a train of gbd.agb.search (its plan, its layout W and the price flat it was placed
%   with), t its take-off, one of those
%   of Y = gbd.agb.site(res), A the accessories (gbd.agb.duties), in the inputs of the design,
%   opt that of gbd.agb.place.
%
%     1  every mesh is rated by gbd.agb.mesh at the force the layout puts through it. A gear
%        is as wide as its hardest mesh asks for
%     2  the planes stand one behind the other from the reducer on, gap_wall apart; every
%        shaft runs through the whole box between two bearings
%     3  every shaft is sized by gbd.agb.shaft with the forces of all its meshes at their
%        angles, once while the accessories run and once while the engine starts, and with the
%        static ones of a jammed accessory. While nobody has said how the engine turns, and no
%        accessory asks for a direction, both directions are taken and the worse one counts. Its
%        bearings come from gbd.agb.bearings; where none lasts, or where the critical speed is
%        too low, the shaft gets the next bore
%     4  when a shaft or a bearing comes out larger than it was placed with and now touches
%        something, or is thicker than the idler it carries, the train is placed again with
%        these sizes
%   A shaft is at least as thick as the bore for the spline inside it asks for: d_min of
%   gbd.agb.duties, and for the drive shaft d_hub of the quill to the reducer.
%   The drive gears stand on a shaft of their own ('own'), on the shaft of the reducer
%   ('shaft') or on a sleeve about it ('sleeve'), as t.drive says.
%
%   X has the fields
%     plan, W    the plan and the layout, W.shafts with the final d and D_seat
%     meshes     struct array: gear (its number in W.gears), parent, shafts (1x2), s (the
%                output of gbd.agb.mesh; gear 1 is the parent), n [rpm] of the parent, F and
%                F_static [N], v [m/s]
%     planes     x (place from the bearing next to the reducer [mm]) and w (width [mm])
%     L          bearing span [mm];  depth of the box [mm]
%     shafts     struct array, in the order of W.shafts: s (gbd.agb.shaft, [] on the shaft of
%                the reducer), b (gbd.agb.bearings, []), d_i [mm], own (false for the shaft of
%                the reducer)
%     quill      the quill of a drive shaft of its own (private/mainQuill), [] otherwise
%     push       what the drive gears do to a shaft of the reducer that carries them: F, F_lim
%                [N], the radial force while the accessories run and in the static case; M,
%                M_lim [N·m], its moment about the last radial bearing of that shaft; M_start
%                [N·m], the moment while the engine starts, with T_start, the torque of the
%                starter there [N·m]; zeros unless t.drive is 'shaft'
%     standoff   opt.standoff (0): how much further than it has to the box stands off the
%                reducer, so that the bosses for its bolts are deep enough [mm]
%     findings   gbd.calc.warn list
%     passes     how often it was placed
%   known is what the loads ask for: d_shaft, D_seat, idler and drive as gbd.agb.place takes them;
%   for a train that cannot be built it tells the search what the next one needs (gbd.agb.run).
%   X is [] when the train cannot be built; why is then a struct with code ('place', 'mesh',
%   'shaft', 'bearing', 'speed', 'root', 'quill'), name (the shaft) and finding (gbd.calc.warn or []).

if nargin < 6
    opt = struct();
end
if ~isfield(opt, 'standoff')
    opt.standoff = 0;
end
r = gbd.agb.rules();
K = numel(A);
W = q.W;
X = [];
why = struct('code', 'place', 'name', '', 'finding', []);
O = obstacles(Y, t, opt);
if isfield(q, 'flat')
    opt.flat = q.flat;
end
known = struct('d_shaft', zeros(1, K), 'D_seat', zeros(1, K), 'idler', zeros(K, 2), 'drive', [0 0]);
for f = {'d_shaft', 'D_seat', 'idler', 'drive'}
    if isfield(opt, f{1}) && ~isempty(opt.(f{1}))
        known.(f{1}) = opt.(f{1});
    end
end
sized = [];                                 % the shafts of the layout, once they are sized
for pass = 1:6
    [Z, why] = whole(W);
    if ~isempty(sized)
        learn(W.shafts, sized);
    end
    if isempty(Z)
        return
    end
    if isempty(Z.thin) && clear(Z.W)
        X = rmfield(Z, 'thin');
        X.plan = q.plan;
        X.passes = pass;
        X.standoff = opt.standoff;
        return
    end
    for f = fieldnames(known).'             % placed again with what the loads ask for
        opt.(f{1}) = known.(f{1});
    end
    [W, stop] = gbd.agb.place(q.plan, Y, t, A, in, opt);
    if isempty(W)
        why = struct('code', 'place', 'name', stop, 'finding', []);
        return
    end
end
why = struct('code', 'place', 'name', 'shaft', 'finding', []);
if ~isempty(Z.thin)
    [why.code, why.name] = deal('root', Z.thin);
end

    function learn(placed, sized)
        % Keeps what the shafts of a layout ask for: every accessory's own, and the idlers' where
        % they outgrow what they were placed with.
        for i = 1:numel(sized)
            w = sized(i);
            now = [w.d, w.D_seat];
            if startsWith(w.name, 'idler')
                k = sized(i + 1).acc;       % the accessory it stands before
                known.idler(k, :) = max(known.idler(k, :), (now > [placed(i).d, placed(i).D_seat] + 1e-9) .* now);
            elseif i == 1
                known.drive = max(known.drive, ~strcmp(t.drive, 'shaft') * now);
            elseif w.acc > 0
                [known.d_shaft(w.acc), known.D_seat(w.acc)] = deal(max(known.d_shaft(w.acc), w.d), max(known.D_seat(w.acc), w.D_seat));
            end
        end
    end

    function [Z, why] = whole(W)
        % The layout W with every mesh, shaft and bearing sized. thin names an idler that is
        % smaller than its shaft: another layout can take a larger one.
        [Z, why, sized] = deal([]);
        G = W.gears;
        n = numel(G);
        meshes = struct('gear', {}, 'parent', {}, 'shafts', {}, 's', {}, 'n', {}, 'F', {}, 'F_static', {}, 'v', {});
        wide = r.width_min * ones(1, n);
        for j = find([G.parent] > 0)
            g = G(j);
            h = G(g.parent);
            rp = h.z * h.mn / 2000;         % m
            load = struct('T', g.F * rp, 'T_over', [], 'T_static', g.F_static * rp, 'n', W.shafts(h.shaft).n);
            rev = g.both && g.F > 0 && isStart(j, W);
            [s, no] = gbd.agb.mesh(h.z, g.z, g.mn, 0, load, in, struct('x', 0, 'idler', ...
                [h.both && h.parent > 0 || rev, g.both], 'b_min', r.width_min));
            if isempty(s)
                why = struct('code', 'mesh', 'name', W.shafts(g.shaft).name, 'finding', gbd.agb.meshFinding(no));
                return
            end
            wide([g.parent, j]) = max(wide([g.parent, j]), s.b);
            meshes(end + 1) = struct('gear', j, 'parent', g.parent, 'shafts', [h.shaft, g.shaft], 's', s, ...
                'n', W.shafts(h.shaft).n, 'F', g.F, 'F_static', g.F_static, 'v', s.v); %#ok<AGROW>
        end
        for j = 1:n
            W.gears(j).b = wide(j);
        end
        G = W.gears;
        nP = max([G.plane]);
        w = accumarray([G.plane].', wide.', [nP 1], @max).';
        B = 14;                             % mm, the bearings before they are known
        for turn = 1:2
            x = B / 2 + cumsum(r.gap_wall + w) - w / 2;
            L = B + sum(w) + r.gap_wall * (nP + 1);
            [shafts, why] = every(W, meshes, x, L);
            if ~isempty(why)
                return
            end
            wide_b = arrayfun(@(c) widest(c.b), shafts);
            if max(wide_b) <= B
                break
            end
            B = max(wide_b);
        end
        F = gbd.calc.warn();
        for j = 1:numel(shafts)
            if ~isempty(shafts(j).s)
                W.shafts(j).d = shafts(j).s.sh.d_o;
                W.shafts(j).D_seat = max([shafts(j).b.brg.D]);
                f = shafts(j).b.findings;
                F = [F, reshape(f, 1, [])]; %#ok<AGROW>
            end
        end
        sized = W.shafts;
        thin = '';
        for j = 1:n                         % the root of every gear is outside its shaft
            c = W.shafts(G(j).shaft);
            if (G(j).z - 2.5) * G(j).mn < c.d - 1e-9 && ~(c.d == t.d_o && strcmp(c.name, 'drive'))
                if startsWith(c.name, 'idler')
                    thin = c.name;
                    continue
                end
                why = struct('code', 'root', 'name', c.name, 'finding', []);
                return
            end
        end
        W.depth = L + B;
        Z = struct('plan', q.plan, 'W', W, 'meshes', meshes, 'planes', struct('x', x, 'w', w), 'L', L, ...
            'depth', L + B, 'shafts', shafts, 'quill', [], 'push', push(W, meshes, x), 'findings', F, 'passes', 0, 'thin', thin);
        if strcmp(t.drive, 'own')
            Z.quill = mainQuill(W.shafts(1).T, W.shafts(1).T_lim, t.d_o, t.d_i);
            if ~Z.quill.fits                % no metal left about the spline in the reducer's shaft
                [Z, why] = deal([], struct('code', 'quill', 'name', 'drive', 'finding', []));
            end
        end
    end

    function tf = isStart(j, W)
        % Whether the engine is started through the mesh of gear j.
        tf = false;
        starters = find([A.starts]);
        for k = starters
            i = find([W.shafts.acc] == k & ~strcmp({W.shafts.name}, 'drive'), 1);
            g = find([W.gears.shaft] == i & [W.gears.parent] > 0, 1);
            while ~isempty(g) && g > 0
                if g == j
                    tf = true;
                    return
                end
                g = W.gears(g).parent;
            end
        end
    end

    function [shafts, why] = every(W, meshes, x, L)
        % The shafts and bearings of the layout with the planes at x and the span L.
        why = [];
        nS = numel(W.shafts);
        shafts = repmat(struct('s', [], 'b', [], 'd_i', NaN, 'own', true), 1, nS);
        for j = 1:nS
            c = W.shafts(j);
            if j == 1 && strcmp(t.drive, 'shaft')
                shafts(j).own = false;
                shafts(j).d_i = NaN;
                continue
            end
            discs = struct('x', {}, 'm', {});
            for g = find([W.gears.shaft] == j)
                e = W.gears(g);
                discs(end + 1) = struct('x', x(e.plane), 'm', gearMass(e.z * e.mn, e.b, r, in.rho_steel)); %#ok<AGROW>
            end
            d = 10;
            if j == 1
                own = driveOf(t, in, r);
                d = own.bore;
                if strcmp(t.drive, 'own')
                    d = max(d, mainQuill(c.T, c.T_lim, t.d_o, t.d_i).d_hub);
                end
            elseif c.acc > 0
                d = A(c.acc).d_min;
            end
            ok = false;
            for d = nextBores(d)
                s = hardest(j, W, meshes, x, struct('L', L, 'F', [], 'F_lim', [], 'discs', discs, 'd_min', d));
                if isempty(s)
                    why = struct('code', 'shaft', 'name', c.name, 'finding', []);
                    return
                end
                if s.sh.d_o > d + 1e-9 && ~ismember(s.sh.d_o, nextBores(d))
                    continue
                end
                if j == 1 && strcmp(t.drive, 'sleeve')      % the bore it gets below bends more
                    s.psi = s.psi * (s.sh.d_o^4 - s.sh.d_i^4) / (s.sh.d_o^4 - (t.d_o + 2)^4);
                end
                b = gbd.agb.bearings(s, c.n, s.sh.d_o, in);
                if b.ok && s.ncr_ok
                    ok = true;
                    break
                end
                if ~b.ok && any(strcmp({b.findings.code}, 'bearing_dn'))
                    break                   % a larger bore is faster still
                end
            end
            if ~ok
                if b.ok
                    why = struct('code', 'speed', 'name', c.name, 'finding', []);
                else
                    why = struct('code', 'bearing', 'name', c.name, 'finding', b.findings(1));
                end
                return
            end
            shafts(j).s = s;
            shafts(j).b = b;
            shafts(j).d_i = s.sh.d_i;
            if j == 1 && strcmp(t.drive, 'sleeve')
                shafts(j).d_i = t.d_o + 2;  % 1 mm all round about the floating shaft
                h = shaft_check(s.sh.d_o, shafts(j).d_i, c.T, s.M, s.F_a, c.T_lim, s.M_lim, s.F_a_lim, in);
                if ~h.ok
                    why = struct('code', 'shaft', 'name', c.name, 'finding', []);
                    return
                end
                shafts(j).s.sh = h;
                shafts(j).s.n_cr = critical(h, L, discs, in);       % with the bore it has now
                shafts(j).s.ncr_ok = shafts(j).s.n_cr >= in.ncr_margin * in.n_cont_max * c.n;
                if ~shafts(j).s.ncr_ok
                    why = struct('code', 'speed', 'name', c.name, 'finding', []);
                    return
                end
            end
        end
    end

    function s = hardest(j, W, meshes, x, loads)
        % Shaft j under each of its load cases: as thick as the hardest asks for. Its bearings
        % get the largest load and the largest slope each of them sees while the accessories
        % run, and the largest static load.
        c = W.shafts(j);
        cases = {};
        for way = ways(W)
            [run, start, lim] = forces(j, W, meshes, x, way);
            cases = [cases, {{run, lim, true}}]; %#ok<AGROW>
            if ~isempty(start)
                cases = [cases, {{start, lim, false}}]; %#ok<AGROW>
            end
        end
        for turn = 1:2                      % the second time all of them at the final diameter
            all_ = cell(1, numel(cases));
            for k = 1:numel(cases)
                [loads.F, loads.F_lim] = deal(cases{k}{1:2});
                s = gbd.agb.shaft(loads, [c.T, c.T_lim], c.n, in);
                if isempty(s)
                    return
                end
                loads.d_min = s.sh.d_o;
                all_{k} = s;
            end
            if isscalar(cases)
                return
            end
        end
        all_ = [all_{:}];
        [~, k] = min(arrayfun(@(q) min([q.sh.n_f / in.nf_min, q.sh.n_yield, q.sh.n_ult]), all_));
        s = all_(k);
        s.lines = all_(1).lines;
        runs = cellfun(@(q) q{3}, cases);
        s.Fr = max(reshape([all_(runs).Fr], 2, []), [], 2).';
        s.Fr0 = max(reshape([all_.Fr0], 2, []), [], 2).';
        s.psi = max(reshape([all_(runs).psi], 2, []), [], 2).';
    end

    function w = ways(W)
        % How the engine output shaft turns about the propeller axis, +1 clockwise seen from
        % behind: as the accessories ask or the user said (W.sense), else both.
        w = [1 -1];
        if W.sense ~= 0
            w = W.sense;
        end
    end

    function [run, start, lim] = forces(j, W, meshes, x, turning)
        % The forces of the meshes on shaft j while the accessories run, while the engine is
        % started ([] when it is not started through this shaft) and in the static case, for
        % an engine that turns this way (ways).
        none = struct('x', {}, 'Fy', {}, 'Fz', {}, 'Fa', {}, 'r', {});
        [run, start, lim] = deal(none);
        started = false;
        for e = meshes
            if ~any(e.shafts == j)
                continue
            end
            a = W.shafts(e.shafts(1));
            c = W.shafts(e.shafts(2));
            u = (c.xy - a.xy) / norm(c.xy - a.xy);
            across = turning * a.rot * [-u(2), u(1)];
            sign = 1 - 2 * (e.shafts(1) == j);          % the driven gear is pushed along, the driver back
            g = W.gears(e.gear);
            [Fc, Fst] = parts(e.gear, W);
            at = x(g.plane);
            place = u * W.gears(e.parent).z * g.mn / 2;
            if sign > 0
                place = -u * g.z * g.mn / 2;
            end
            one = @(F, way) struct('x', at, 'Fy', sign * F * (way * across(1) + tand(in.alpha_n) * u(1)), ...
                'Fz', sign * F * (way * across(2) + tand(in.alpha_n) * u(2)), 'Fa', 0, 'r', place);
            run(end + 1) = one(Fc, 1); %#ok<AGROW>
            start(end + 1) = one(Fst, -1); %#ok<AGROW>
            started = started || Fst > 0;
            lim(end + 1) = one(e.F_static, 1); %#ok<AGROW>
        end
        if ~started
            start = [];
        end
    end

    function [Fc, Fst] = parts(j, W)
        % The force of the mesh of gear j while running and while the engine starts [N].
        [Fc, Fst] = deal(0);
        [~, ~, y] = gbd.agb.planBound(q.plan, t, A, in);
        for k = find(q.plan.at > 0)
            i = find([W.shafts.acc] == k & ~strcmp({W.shafts.name}, 'drive'), 1);
            g = find([W.gears.shaft] == i & [W.gears.parent] > 0, 1);
            while g > 0
                if g == j
                    Fc = Fc + y.Fc(k);
                    Fst = Fst + y.Fst(k);
                    break
                end
                g = W.gears(g).parent;
            end
        end
    end

    function p = push(W, meshes, x)
        % What the drive gears do to a shaft of the reducer that carries them.
        p = struct('M', 0, 'M_lim', 0, 'F', 0, 'F_lim', 0, 'M_start', 0, 'T_start', 0);
        if ~strcmp(t.drive, 'shaft')
            return
        end
        B = 0.22 * (1.6 * t.d_o + 20);      % width of the bearings of the reducer, as its mass model has it
        inner = B / 2;                      % the roller bearing is the last one in front, and the
        if strcmp(t.side, 'rear')           % last but one behind: the four-point bearing takes no
            inner = 1.5 * B;                % radial load
        end
        arm = inner + t.ahead + opt.standoff + 2 * r.wall + x;
        for way = ways(W)
            [run, start, lim] = forces(1, W, meshes, x, way);
            p.F = max(p.F, norm([sum([run.Fy]), sum([run.Fz])]));
            p.M = max(p.M, norm(moment(run, arm)));
            p.F_lim = max(p.F_lim, norm([sum([lim.Fy]), sum([lim.Fz])]));
            p.M_lim = max(p.M_lim, norm(moment(lim, arm)));
            if ~isempty(start)
                p.M_start = max(p.M_start, norm(moment(start, arm)));
                k = [A.starts];
                p.T_start = sum([A(k).T] .* [A(k).n]) / t.n;
            end
        end

        function M = moment(F, arm)
            % The moment about the last radial bearing of the reducer [N·m].
            M = [0 0];
            for f = F
                [~, i] = min(abs(x - f.x));
                M = M + arm(i) * [f.Fy, f.Fz] / 1000;
            end
        end
    end

    function ok = clear(W)
        % Whether the layout keeps its gaps with the sizes the loads ask for.
        ok = true;
        S = W.shafts;
        for i = 1:numel(S)
            for j = i + 1:numel(S)
                ok = ok && norm(S(i).xy - S(j).xy) >= (S(i).D_seat + S(j).D_seat) / 2 + r.gap_seat - 1e-6;
            end
            for g = W.gears
                c = S(g.shaft);
                if g.shaft ~= i
                    meshed = any([W.gears.shaft] == i & [W.gears.plane] == g.plane);
                    ok = ok && (meshed || norm(S(i).xy - c.xy) >= g.z * g.mn / 2 + g.mn + S(i).d / 2 + r.gap_tip - 1e-6);
                end
            end
            for c = O.inner.'
                ok = ok && (i == 1 || norm(S(i).xy - c(1:2).') >= c(3) + S(i).D_seat / 2 + r.gap_wall + r.wall - 1e-6);
            end
        end
        C = circlesOf(struct('W', W), A, r);
        a = (0:359) * pi / 180;             % a line passes between the box and the engine shaft
        for c = O.tunnel.'
            away = c(1:2).' * [cos(a); sin(a)] - max(C(:, 1:2) * [cos(a); sin(a)] + C(:, 3) / 2, [], 1);
            ok = ok && max(away) >= c(3) + O.flange - 1e-6;
        end
    end
end

function B = widest(b)
B = 0;
if ~isempty(b)
    B = max([b.brg.B]);
end
end

function d = nextBores(d)
% The bores of the catalogue from d on. The loop over them ends at the first that holds, so a
% shaft without a spline, which starts at 10 mm, may reach any of them.
T = gbd.calc.bearing.catalog();
b = unique(T.d(T.type == "deep_groove")).';
d = b(b >= d - 1e-9);
end
