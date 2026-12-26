function [parts, seats, L, F] = plan(P, res)
%PLAN The parts of the accessory gearbox, each in its place, and what each one sits on.
%   [parts, seats, L, F] = gbd.cad.agb.plan(P, res): P the part plan of the reducer alone, res its
%   result with res.agb (gbd.agb.run). parts is a row of gbd.cad.newPart parts of the group 6;
%   gbd.cad.agb.addTo puts them into the plan. seats has the rows {part, the part it sits on}.
%   L is gbd.cad.agb.layout with mount (gbd.cad.agb.mount), quill (where the quill to the
%   reducer lies, [] without one) and coupled ({part, part of the reducer that turns with it}).
%   F are the findings of the plan. Lengths in mm.
%
%   Ids and what they are:
%     agb_base, agb_cover    the halves of the housing: the base on the side of the reducer
%     agb_<shaft>            a shaft with the gear cut on it: 'drive', the id of an accessory or
%                            'idler_<k>'
%     agb_<shaft>_gear<k>    a further gear of that shaft, a disc on a spline. The gear with the
%                            smallest root circle is the one cut on the shaft: it has the least
%                            room for a hub, and a second one beside it could not be hobbed
%     agb_<shaft>_ring<k>    the spacer between two of them, or between a gear and a bearing
%     agb_quill, agb_quill_<accessory>   the quills, with the shear neck of the accessories
%     brg_agb_<shaft>_ball, _roller   the bearings, one part where the two are alike; two
%                            different ball bearings are '_ball_a', next to the reducer, and '_ball_b'
%     agb_seal_<shaft>       the radial shaft seal
%     agb_unit_<accessory>   the accessory as the room it takes
%   Splines, threads and seal lips are not modelled: a spline is a cylinder of its major
%   diameter in a bore of the major diameter of its mate.

B = res.agb;
r = gbd.agb.rules();
in = res.R.in;
L = gbd.cad.agb.layout(P, res);
L.mount = gbd.cad.agb.mount(P, L, res);
[L.quill, L.coupled] = deal([], {});
if ~strcmp(L.take.drive, 'shaft')
    L.coupled = {'agb_drive', L.take.part};
end
L.take.far = NaN;                           % s of the end of the box about a shaft that runs through
W = B.W;
A = B.duties;
w = L.wall;
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
parts = {};
seats = cell(0, 2);
CH = gbd.cad.rule('shaft_edge_chamfer');
c = gbd.cad.rule('running_clearance');
phase = zeros(1, numel(W.gears));
phaseOf();
idOf = cell(1, numel(W.gears));             % the part that carries each gear
for j = 1:numel(L.shaft)
    x = L.shaft(j);
    for k = 1:numel(x.gears)
        idOf{x.gears(k)} = ['agb_' clean(x.name)];
        if k ~= x.root
            idOf{x.gears(k)} = sprintf('agb_%s_gear%d', clean(x.name), k);
        end
    end
end

for j = 1:numel(L.shaft)
    if L.shaft(j).own
        shaftParts(j);
    else
        throughParts(j);
    end
end
if strcmp(L.take.drive, 'own')
    mainQuill();
end
housing();
parts = [parts{:}];
[~, k] = ismember({'agb_base', 'agb_cover'}, {parts.id});    % the halves of the housing first
parts = [parts(k), parts(setdiff(1:end, k))];

% ================================================================ shafts

    function shaftParts(j)
        % A shaft of the box with its bearings, further gears, spacers, quill, seal and unit.
        x = L.shaft(j);
        id = ['agb_' clean(x.name)];
        name = shaftName(j);
        D = [x.brg.D];
        rim = x.d / 2 + max(gbd.cad.rule('shoulder_ratio') * (D - x.d) / 2, 2);     % shoulders
        steps = [x.ends, x.d / 2];
        i0 = x.root;
        n = numel(x.gears);
        surf = cell(0, 5);
        if i0 > 0
            % a shoulder at each bearing, or at the gears that are put on from that side
            g = x.g(i0, :);
            e = W.gears(x.gears(i0));       % no higher than the root circle, for the hob
            high = max(min(x.d / 2 + 2.5, (e.z - 2.5) * e.mn / 2), x.d / 2);
            if i0 == 1
                near = [x.at(1, 2), min(x.at(1, 2) + rim(1) - x.d / 2, g(1))];
                steps = over(steps, [near, freeOf(j, near, rim(1))]);
            else
                near = [x.g(i0 - 1, 2), g(1)];
                steps = over(steps, [near, freeOf(j, near, high)]);
            end
            if i0 == n
                far = [max(x.at(2, 1) - rim(2) + x.d / 2, g(2)), x.at(2, 1)];
                steps = over(steps, [far, freeOf(j, far, rim(2))]);
            else
                far = [g(2), x.g(i0 + 1, 1)];
                steps = over(steps, [far, freeOf(j, far, high)]);
            end
        end
        bores = [x.ends, x.brg(1).d * in.shaft_bore / 2];
        bores(3) = B.shafts(j).d_i / 2;
        extra = {'d_o', x.d, 'mm', 'calc:gbd.agb.shaft'; 'd_i', B.shafts(j).d_i, 'mm', 'calc:gbd.agb.shaft'
            'length', diff(x.ends), 'mm', 'layout'};
        if j == 1 && strcmp(L.take.drive, 'own')
            q = B.quill;
            bores = over(bores, [x.ends(1), x.ends(1) + q.L + 2, q.D_ei / 2]);
            extra = [extra; {'spline_z', q.z, '–', 'calc:gbd.agb.run'; 'spline_m', q.m, 'mm', 'MS3326(AS)'}];
            surf(end + 1, :) = {'spline_in', 'spline_seat', q.D_ei, x.ends(1), x.ends(1) + q.L};
        elseif j == 1                       % a sleeve: a land with the spline on the shaft in it
            land = min(1.2 * L.take.d_o, diff(x.ends) / 3);
            bores = over(bores, [x.ends(1), x.ends(1) + land, L.take.d_o / 2]);
            surf(end + 1, :) = {'spline_in', 'spline_seat', L.take.d_o, x.ends(1), x.ends(1) + land};
        end
        if ~isempty(x.pad)
            [bores, more, s1] = padBore(x, bores);
            extra = [extra; more];
            surf = [surf; s1];
        end
        surf = [surf; {'journal_1', 'bearing_seat_shaft', x.d, x.at(1, 1), x.at(1, 2)
            'journal_2', 'bearing_seat_shaft', x.d, x.at(2, 1), x.at(2, 2)}];
        for k = setdiff(1:n, i0)
            surf(end + 1, :) = {sprintf('seat_%d', k), 'spline_seat', x.d, x.g(k, 1), x.g(k, 2)}; %#ok<AGROW>
        end
        G = [];
        turn = 0;
        if i0 > 0
            G = gearSpec(x.gears(i0), x.g(i0, :));
            turn = phase(x.gears(i0));
        end
        p = turned(id, name, steps, bores, G, extra, surf, [CH CH]);
        add(place(p, x.xy, turn), 'agb_base');

        % the gears put on it, with the spacers that keep them at their distance
        spacers = 0;
        for k = setdiff(1:n, i0)
            gearDisc(j, k, x.d, id);
            near = k < i0;
            if near
                from = x.at(1, 2);
                if k > 1
                    from = x.g(k - 1, 2);
                end
                gap = [from, x.g(k, 1)];
            else
                to = x.at(2, 1);
                if k < n
                    to = x.g(k + 1, 1);
                end
                gap = [x.g(k, 2), to];
            end
            spacers = spacers + 1;
            spacer(j, spacers, gap, x.d, rim(1 + ~near), id);
        end
        bearings(j, id);
        if ~isempty(x.pad)
            accessory(j, id);
        end
    end

    function throughParts(j)
        % The gears on a shaft of the reducer that runs through the box.
        x = L.shaft(j);
        d = L.take.d_o;
        from = L.take.collar(1);           % the shoulder of the last bearing holds the first ring
        for k = 1:numel(x.gears)
            spacer(j, k, [from, x.g(k, 1)], d, L.take.R_ring, L.take.part);
            gearDisc(j, k, d, L.take.part);
            from = x.g(k, 2);
        end
    end

    function gearDisc(j, k, d, on)
        % A gear as a disc on the shaft on, with the spline that takes its torque.
        x = L.shaft(j);
        e = x.gears(k);
        g = W.gears(e);
        root = (g.z - 2.5) * g.mn / 2;
        hub = min(gbd.cad.rule('hub_ratio') * d / 2, root - 0.5);
        T = torqueOf(e);
        m = 1.25;
        z = floor(d / m + 1e-9) - 1;
        s = gbd.calc.shafthub.spline(m, z, 'flat', 0);
        mat = gbd.agb.quillSteel();
        p = 2000 * T / (s.D * z * mat.K_phi * s.h_w * g.b);
        name = say('gear', shaftName(j), g.z);
        if root - d / 2 < 1.2 * 2.25 * g.mn - 1e-6
            F(end + 1) = finding('thin_rim', name, round(root - d / 2, 1), round(1.2 * 2.25 * g.mn, 1));
        end
        if p > mat.p_all
            F(end + 1) = finding('spline_short', name, round(p), mat.p_all);
        end
        extra = {'bore', d, 'mm', 'calc:gbd.agb.shaft'; 'spline_m', m, 'mm', 'rule:coupling_module'
            'spline_z', z, '–', 'layout'; 'spline_p', p, 'MPa', 'calc:gbd.calc.shafthub.spline'
            'chamfer', gbd.cad.rule('shoulder_fillet'), 'mm', 'rule:shoulder_fillet'};
        at = x.g(k, :);
        q = turned(idOf{e}, name, [at, hub], [at, d / 2], gearSpec(e, at), extra, ...
            {'bore', 'gear_bore', d, at(1), at(2)}, [0 0]);
        add(place(q, x.xy, phase(e)), on);
    end

    function R = freeOf(j, s, R)
        % The radius R of a collar or spacer of shaft j from s(1) to s(2), made smaller where the
        % tip of a gear of another shaft turns beside it: 1 mm stays free. The layout itself
        % keeps 3 mm between a tip and the shaft (gap_tip), so a collar remains.
        for i = setdiff(1:numel(L.shaft), j)
            y = L.shaft(i);
            for q = 1:numel(y.gears)
                if y.g(q, 1) < s(2) + 0.5 && y.g(q, 2) > s(1) - 0.5
                    e = W.gears(y.gears(q));
                    R = min(R, norm(y.xy - L.shaft(j).xy) - (e.z / 2 + 1) * e.mn - 1);
                end
            end
        end
        R = max(R, L.shaft(j).d / 2);
    end

    function spacer(j, k, gap, d, R, on)
        if diff(gap) < 0.5
            return
        end
        R = max(freeOf(j, gap, R), d / 2 + 1);
        extra = {'d_o', 2 * R, 'mm', 'rule:shoulder_ratio'; 'd_i', d, 'mm', 'calc:gbd.agb.shaft'
            'length', diff(gap), 'mm', 'layout'};
        f = gbd.cad.rule('shoulder_fillet');
        if L.take.collar(2) > 0 && abs(gap(1) - L.take.collar(1)) < 1e-6 && R - d / 2 > 2 * f && diff(gap) > 3 * f
            extra(end + 1, :) = {'chamfer', f, 'mm', 'rule:shoulder_fillet'};    % clear of the fillet of the shoulder
        end
        p = turned(sprintf('agb_%s_ring%d', clean(L.shaft(j).name), k), say('spacer', shaftName(j)), [gap, R], ...
            [gap, d / 2], [], extra, cell(0, 5), [0.3 0.3]);
        add(place(p, L.shaft(j).xy, 0), on);
    end

    function bearings(j, on)
        % The two bearings, one part where they are alike.
        x = L.shaft(j);
        same = strcmp(x.brg(1).designation, x.brg(2).designation);
        kinds = strrep(strrep({x.brg.type}, 'deep_groove', 'ball'), 'cyl_roller', 'roller');
        if ~same && strcmp(kinds{:})
            kinds = strcat(kinds, {'_a', '_b'});
        end
        for k = 1:2 - same
            b = x.brg(k);
            T = gbd.calc.bearing.catalog();
            row = T(T.designation == b.designation, :);
            sel = struct('designation', b.designation, 'd', b.d, 'D', b.D, 'B', b.B, 'catalog_ref', ...
                sprintf('data/bearings.csv, %s, %s', row.source_url(1), row.read_date(1)));
            p = gbd.cad.part.bearing(['brg_agb_' clean(x.name) '_' kinds{k}], [], [], [], 'roller', sel, struct('group', 6));
            p.group = 6;
            if isfield(b, 'order')              % faster than the catalogue bearing: the cage to order
                p.bearing.order = b.order;
            end
            [p.name_tr, p.name_en] = both(say(['bearing_' b.type], shaftName(j), b.designation));
            p.fill = b.mass / (p.volume_mm3 * gbd.cad.material(p.material).rho);
            [p.mass_kg, p.mass_model_kg] = deal(b.mass);
            at = x.at(k, 1);
            if same
                at = x.at(:, 1);
            end
            z = min(L.Z([at, at + b.B]), [], 2);
            add(gbd.cad.plan.place(p, [repmat(x.xy, numel(z), 1), z]), on);
        end
    end

% ================================================================ quills, seals, accessories

    function [bores, extra, surf] = padBore(x, bores)
        % The bore at the end of a shaft that takes the quill of its accessory.
        h = x.pad.f.hole;
        h.depth = min(h.depth, diff(x.ends) - 2);
        way = 1 - 2 * x.pad.far;            % from the end inwards
        e = x.ends(1 + x.pad.far);
        span = @(a, b) sort([e + way * a, e + way * b]);
        bores = over(bores, [span(h.F, h.depth), h.D_ei / 2]);
        if h.F > 0
            bores = over(bores, [span(0, h.F), h.D / 2]);
        end
        extra = {'spline_z', x.pad.f.z, '–', x.pad.f.standard; 'spline_m', x.pad.f.m, 'mm', x.pad.f.standard
            'bore_depth', h.depth, 'mm', x.pad.f.standard};
        s = span(h.F, h.depth);
        surf = {'spline_out', 'spline_seat', h.D_ei, s(1), s(2)};
        s = span(0, x.pad.out);
        surf(2, :) = {'seal_run', 'seal_seat', x.d, s(1), s(2)};
    end

    function accessory(j, on)
        % The quill with its neck, the seal and the unit itself.
        x = L.shaft(j);
        a = A(x.acc);
        [f, q] = deal(x.pad.f, a.q);
        way = 2 * x.pad.far - 1;            % outwards
        out = @(s) x.pad.tip + way * s;     % s from the end of the shaft outwards
        s = [out(q.rows(:, 1)), out(q.rows(:, 2))];
        steps = sortrows([min(s, [], 2), max(s, [], 2), q.rows(:, 3)]);
        t = sort(out(q.cut));
        id = ['agb_quill_' clean(a.id)];
        p = turned(id, say('quill', {a.name_tr, a.name_en}), steps, [steps(1, 1), steps(end, 2), 0], [], ...
            {'d_o', 2 * max(steps(:, 3)), 'mm', f.standard; 'd_neck', q.neck.d, 'mm', 'calc:gbd.agb.neck'
            'T_break_lo', q.neck.T_lo, 'N·m', 'calc:gbd.agb.neck'; 'T_break_hi', q.neck.T_hi, 'N·m', 'calc:gbd.agb.neck'
            'length', steps(end, 2) - steps(1, 1), 'mm', 'layout'}, {'neck', 'neck', q.neck.d, t(1), t(2)}, [0.5 0.5], t);
        add(place(p, x.xy, 0), on);

        half = {'agb_base', 'agb_cover'};
        half = half{1 + x.pad.far};
        base = [-w - x.pad.seal.b, -w];     % the seal stands against the wall
        if x.pad.far
            base = B.depth + w + [0, x.pad.seal.b];
        end
        seal(['agb_seal_' clean(a.id)], {a.name_tr, a.name_en}, x.pad.seal, base, x.xy, half);

        % the unit: a cylinder on the pad with the pilot in its recess and a bore for the quill
        len = a.L;
        if isnan(len)
            len = r.envelope_ratio * a.D;
            F(end + 1) = finding('unit_length', {a.name_tr, a.name_en}, round(len));
        end
        o = @(s) x.pad.face + way * s;
        hole = max(q.rows(:, 3)) + 1;
        depth = min(q.rows(end, 2) + 2 - f.shaft_back, len - 3);
        rows = [-f.pilot_depth + 1.5, 0, f.pilot / 2 - 0.05; 0, len, a.D / 2];
        s = [o(rows(:, 1)), o(rows(:, 2))];
        steps = sortrows([min(s, [], 2), max(s, [], 2), rows(:, 3)]);
        rows = [-f.pilot_depth + 1.5, depth, hole; depth, len, 0];
        if f.shaft_back - 1 < f.pilot_depth - 1.5    % the end of the shaft stands in the pilot
            rows = over(rows, [-f.pilot_depth + 1.5, 1 - f.shaft_back, x.d / 2 + 1.5]);
        end
        s = [o(rows(:, 1)), o(rows(:, 2))];
        bores = sortrows([min(s, [], 2), max(s, [], 2), rows(:, 3)]);
        p = turned(['agb_unit_' clean(a.id)], say('unit', {a.name_tr, a.name_en}), steps, bores, [], ...
            {'D', a.D, 'mm', choice(a.D_known, 'input:D', f.standard); 'L', len, 'mm', choice(~isnan(a.L), 'input:L', 'rule:envelope_ratio')
            'pilot', f.pilot, 'mm', f.standard}, cell(0, 5), [0 0], [], 'equipment', '');
        p.representative = true;
        p.mass_kg = a.m;
        add(place(p, x.xy, 0), half);
        if f.stand_in
            F(end + 1) = finding('pad_stand_in', {a.name_tr, a.name_en}, f.id);
        end
    end

    function seal(id, of, s, at, xy, on)
        q = B.seals(strcmp(strcat('agb_seal_', cellfun(@clean, {B.seals.id}, 'UniformOutput', false)), id));
        key = 'seal';                       % drawn with the size of a lip seal, whatever its kind
        if ~isempty(q) && ~strcmp(q(1).kind, 'lip')
            key = 'seal_face';
        end
        p = turned(id, say(key, of), [at, s.D / 2], [at, s.d / 2], [], ...
            {'d', s.d, 'mm', 'data/agb/seals.csv'; 'D', s.D, 'mm', 'data/agb/seals.csv'; 'b', s.b, 'mm', 'data/agb/seals.csv'}, ...
            cell(0, 5), [0 0], [], 'equipment', '');
        add(place(p, xy, 0), on);
    end

    function mainQuill()
        % The quill between the shaft of the reducer and the drive shaft.
        q = B.quill;
        x = L.shaft(1);
        a = L.take.end - 1 - q.big.L;       % 1 mm of play at both ends
        e = x.ends(1) + 1 + q.L;
        rows = [a, a + q.big.L, q.big.D_ee / 2; a + q.big.L, x.ends(1) + 1, q.d_body / 2; x.ends(1) + 1, e, q.D_ee / 2];
        p = turned('agb_quill', say('main_quill'), rows, [a, e, 0], [], ...
            {'d_o', q.big.D_ee, 'mm', 'calc:gbd.agb.run'; 'spline_z_reducer', q.big.z, '–', 'calc:gbd.agb.run'
            'spline_z_box', q.z, '–', 'calc:gbd.agb.run'; 'spline_m', q.m, 'mm', 'MS3326(AS)'
            'length', e - a, 'mm', 'layout'}, cell(0, 5), [0.5 0.5]);
        p.grade = '4340';                   % its neck breaks as gbd.agb.quillSteel says: no other steel
        add(place(p, x.xy, 0), L.take.part);
        L.quill = struct('D_ei', q.big.D_ei, 'depth', q.big.L + 3);
    end

% ================================================================ the housing

    function housing()
        names = {'agb_base', 'agb_cover'};
        M = L.mount;
        ends = [-w, L.joint; B.depth + w, L.joint];
        for half = 1:2
            [bosses, pads, cores, holes, seat] = deal(zeros(0, 5));
            groups = {};
            surf = cell(0, 6);
            extra = {'t_boss', r.boss, 'mm', 'rule:boss'};
            face = ends(half, 1);           % the outer face of the wall
            out = 2 * half - 3;             % the way out of the box: -1 for the base
            for j = 1:numel(L.shaft)
                x = L.shaft(j);
                through = j == 1 && ~strcmp(L.take.drive, 'own');
                floor_ = face - out * w;    % the inner face of the wall
                D_in = 0;
                if x.own
                    b = x.brg(half);
                    at = x.at(half, :);
                    floor_ = at(1 + (half == 2));       % the bearing stands against it
                    mouth = at(1 + (half == 1));
                    R = b.D / 2 + r.boss;
                    if ~isempty(x.pad) && x.pad.far == (half == 2)
                        R = max(R, x.pad.seal.D / 2 + w);
                    end
                    bosses(end + 1, :) = [x.xy, 2 * R, mouth, face]; %#ok<AGROW>
                    hole('Bore', j, [x.xy, b.D, floor_, mouth]);
                    % the floor of the seat carries the outer ring only: the inner one and the end
                    % of the shaft turn free of it
                    ring = b.D - gbd.cad.rule('shoulder_ratio') * (b.D - x.d);
                    hole('Relief', j, [x.xy, ring, floor_, floor_ + out * c]);
                    seat(end + 1, :) = [x.xy, b.D, floor_, mouth]; %#ok<AGROW>
                    D_in = b.D;
                end
                if ~isempty(x.pad) && x.pad.far == (half == 2)
                    f = x.pad.f;
                    y = face + out * x.pad.out;
                    pads(end + 1, :) = [x.xy, f.outline, face, y]; %#ok<AGROW>
                    core = f.pilot - 2 * w;
                    if core / 2 - R > 10    % the floor of a large pilot recess is cored
                        cores(end + 1, :) = [x.xy, core, face - out * w, face + out * x.pad.seal.b - out * w]; %#ok<AGROW>
                        bosses(end, 5) = face + out * x.pad.seal.b;
                    end
                    hole('Pass', j, [x.xy, x.d + 2 * c, floor_, face]);
                    hole('Seal', j, [x.xy, x.pad.seal.D, face, face + out * x.pad.seal.b]);
                    hole('Pilot', j, [x.xy, f.pilot, face + out * x.pad.seal.b, y]);
                    n = size(f.studs, 1);
                    hole('Studs', j, [x.xy + f.studs, repmat([f.d_stud, y - out * min(1.5 * f.d_stud, x.pad.out + w - 3), y], n, 1)]);
                    surf(end + 1, :) = {['pad_' clean(x.name)], 'seal_face', NaN, L.Z(y), L.Z(y), x.xy}; %#ok<AGROW>
                    extra = [extra; {['pad_' clean(x.name)], f.outline, 'mm', f.standard}]; %#ok<AGROW>
                elseif through && half == 2
                    % the shaft of the reducer leaves the box through the cover: its seal stands
                    % outside the bearing of a sleeve, and inside the wall where there is none
                    s = sealOf(L.take.d_o);
                    at = sort([face, face + out * s.b]);
                    if ~x.own
                        at = sort([face - out * s.b, face]);
                    end
                    bosses(end + 1, :) = [x.xy, max(s.D, D_in) + 2 * r.boss, min(at(1), face - out * w), max(at(2), face)]; %#ok<AGROW>
                    hole('Pass', j, [x.xy, L.take.d_o + 2 * c, floor_, at(1)]);
                    hole('Seal', j, [x.xy, s.D, at]);
                    seal('agb_seal_drive', say('take', takeName()), s, at, x.xy, names{half});
                    L.take.far = max(at(2), face);
                    closedOver(s.D);
                elseif through && x.own
                    hole('Pass', j, [x.xy, 2 * (max(L.take.d_o / 2, L.take.collar(2)) + c), floor_, face]);
                elseif through
                    hole('Pass', j, [x.xy, 2 * (max(L.take.R_ring, L.take.collar(2)) + c), floor_, face]);
                elseif j == 1 && half == 1
                    hole('Pass', j, [x.xy, min(B.quill.big.D_ee + 2 * c, D_in - 4), floor_, face]);
                end
            end
            for k = 1:numel(M.kind)
                if strcmp(M.kind{k}, 'through')
                    bosses(end + 1, :) = [M.bolts(k, :), 2 * M.R(k), ends(half, 2), face]; %#ok<AGROW>
                    hole('MountHoles', 0, [M.bolts(k, :), M.hole, ends(half, 2), face]);
                elseif half == 1
                    bosses(end + 1, :) = [M.bolts(k, :), 2 * M.R(k), face, face + M.foot_t]; %#ok<AGROW>
                    hole('FootHoles', 0, [M.bolts(k, :), M.hole, face, face + M.foot_t]);
                end
            end
            q = spigotOf(P, L);
            if half == 1 && ~isempty(q)     % the collar that reaches back to the reducer
                at = [face, face + q.z(1) - q.z(2)];
                bosses(end + 1, :) = [L.take.xy, q.D(2), at];
                hole('Spigot', 0, [L.take.xy, q.D(1), at]);
                surf(end + 1, :) = {'spigot', 'seal_face', NaN, q.z(2), q.z(2), L.take.xy};
                extra = [extra; {'spigot_d', q.D(2), 'mm', 'calc:gbd.cad.plan.linerHold'; 'spigot_l', diff(q.z), 'mm', 'layout'}];
            end
            q = M.pins;
            if half == 1 && ~strcmp(q.state, 'none')    % the pins that set the box in its place
                at = repmat([face, face + q.t], 2, 1);
                bosses = [bosses; q.xy, repmat(3 * q.d, 2, 1), at];
                foot = strcmp(q.kind, 'foot');              % as thick as the feet of the bolts,
                bosses = [bosses; q.xy(foot, :), 2 * q.R(foot).', ...       % whose heads may stand on it
                    repmat([face, face + M.foot_t], nnz(foot), 1)];
                hole('PinHoles', 0, [q.xy, repmat(q.d, 2, 1), at]);
                surf(end + 1, :) = {'mount_pins', 'dowel_hole', q.d, L.Z(at(1)), L.Z(at(3)), [0 0]};
                extra = [extra; {'mount_pins_n', 2, '–', 'calc:gbd.cad.agb.mount'; 'mount_pins_d', q.d, 'mm', 'calc:gbd.cad.agb.mount'}];
            end
            z = @(X) [X(:, 1:3), L.Z(X(:, 4:5))];
            p = gbd.cad.part.agbHousing(names{half}, struct('name', {say(names{half}(5:end))}, 'circles', L.circles, ...
                'z', L.Z(ends(half, :)), 'wall', w, 'bosses', z(bosses), 'pads', z(pads), 'cores', z(cores), ...
                'holes', z(holes), 'groups', {groups}, 'seats', z(seat), 'axes', vertcat(L.shaft.xy), ...
                'params', {extra}, 'surfaces', {surf}));
            p = gbd.cad.plan.place(p, [0 0 0]);
            on = {'housing_rear', 'agb_base'};
            if L.front
                on{1} = 'housing_front';
            end
            add(p, on{half});
        end

            function hole(kind, j, rows)
                % Rows of holes with one name.
                name = kind;
                if j > 0
                    name = sprintf('%s_%d', kind, j);
                end
                rows = rows(abs(rows(:, 5) - rows(:, 4)) > 1e-6, :);
                holes = [holes; rows];
                groups = [groups, repmat({name}, 1, size(rows, 1))];
            end
    end

    function closedOver(hole)
        % A box in front of the reducer has no parting line through the propeller shaft: where the
        % flange of the shaft is wider than the hole D of the box, it goes on from the rear.
        shaft = P.parts(strcmp({P.parts.id}, L.take.part));
        flange = strcmp({shaft.params.name}, 'flange_d');
        if L.front && any(flange) && shaft.params(flange).value > hole
            F(end + 1) = finding('front_order', round(shaft.params(flange).value), round(hole));
        end
    end

% ================================================================ small things

    function add(p, on)
        parts{end + 1} = gbd.cad.plan.gradeParts(p, in);
        seats(end + 1, :) = {p.id, on};
    end

    function p = place(p, xy, turn)
        % Its one instance: at z = p.at in the assembly.
        z = p.at;
        p = gbd.cad.plan.place(rmfield(p, 'at'), [xy, z], turn);
    end

    function p = turned(id, name, steps, bores, G, extra, surf, chamfer, neck, kind, material)
        % A turned part from places s; its first end is the one of smaller z.
        if nargin < 9
            neck = [];
        end
        if nargin < 10
            [kind, material] = deal('shaft', 'carb_steel');
        end
        lo = min(L.Z(steps([1, end], [1 2])), [], 'all');
        own = @(X) toOwn(X, lo);
        if ~isempty(G)
            q = own([G.z0, G.z0 + G.b]);
            G.z0 = q(1);
        end
        if ~isempty(neck)
            neck = own(neck);
        end
        for i = 1:size(surf, 1)
            [surf{i, 4:5}] = both(num2cell(own([surf{i, 4:5}])));
        end
        if L.dir < 0
            chamfer = fliplr(chamfer);
        end
        edge = 0;                          % of the bore, for a gear that is put on a shaft
        if any(strcmp(extra(:, 1), 'chamfer'))
            edge = extra{strcmp(extra(:, 1), 'chamfer'), 2};
        end
        p = gbd.cad.part.agbTurned(id, struct('kind', kind, 'name', {name}, 'steps', sortrows(own(steps)), ...
            'bores', sortrows(own(bores)), 'gear', G, 'chamfer', chamfer, 'bore_chamfer', edge, ...
            'neck', neck, 'params', {extra}, 'surfaces', {surf}, 'bought', strcmp(kind, 'equipment'), ...
            'material', material));
        p.at = lo;
    end

    function X = toOwn(X, lo)
        % Rows [s0 s1 ...] as rows [z0 z1 ...] in the frame of a part that starts at lo.
        X(:, 1:2) = sort(L.Z(X(:, 1:2)) - lo, 2);
    end

    function G = gearSpec(e, at)
        g = W.gears(e);
        mate = '';
        if g.parent > 0
            mate = idOf{g.parent};
        end
        G = struct('z', g.z, 'mn', g.mn, 'alpha_n', in.alpha_n, 'b', diff(at), 'mate', mate, 'z0', at(1), 'src', ...
            struct('z', 'calc:gbd.agb.speedPlans', 'mn', 'calc:gbd.agb.speedPlans', 'alpha_n', 'in.alpha_n', ...
            'beta', 'calc:gbd.agb.mesh', 'x', 'calc:gbd.agb.mesh', 'b', 'calc:gbd.agb.mesh'));
    end

    function phaseOf()
        % The turn that puts every gear in mesh with the one that drives it.
        for e = 1:numel(W.gears)            % a gear stands behind its parent
            g = W.gears(e);
            if g.parent > 0
                h = W.gears(g.parent);
                v = W.shafts(g.shaft).xy - W.shafts(h.shaft).xy;
                phase(e) = gbd.cad.plan.meshPhase(atan2d(v(2), v(1)), h.z, phase(g.parent), g.z, false);
            end
        end
    end

    function T = torqueOf(e)
        % The rated torque the gear e takes from its shaft or gives to it [N·m]: what comes in
        % from the gear that drives it, less what goes on to those it drives.
        g = W.gears(e);
        F_net = 0;
        for q = B.meshes
            F_net = F_net + q.F * ((q.gear == e) - (q.parent == e));
        end
        T = abs(F_net) * g.z * g.mn / 2000;
    end

    function s = sealOf(d)
        T = gbd.agb.data('seals');
        i = find(T.d_mm == d, 1);
        s = struct('d', d, 'D', d + 25, 'b', 12, 'known', false);
        if ~isempty(i)
            s = struct('d', d, 'D', T.D_mm(i), 'b', T.b_mm(i), 'known', true);
        end
    end

    function t = shaftName(j)
        x = L.shaft(j);
        if j == 1
            t = say('drive');
            if strcmp(L.take.drive, 'shaft')
                t = say('take', takeName());
            end
        elseif x.acc > 0
            t = say('shaft', {A(x.acc).name_tr, A(x.acc).name_en});
        else
            t = say('idler', str2double(extractAfter(x.name, 'idler_')));
        end
    end

    function t = takeName()
        t = gbd.calc.shared.say(['agb_t_' B.takeoff.id]);
    end
end

function R = over(R, new)
% The rows [z0 z1 r] with the new one laid over them; pieces without length are left out.
if new(2) - new(1) < 1e-9
    return
end
keep = zeros(0, 3);
for q = R.'
    if q(1) < new(1) - 1e-9
        keep(end + 1, :) = [q(1), min(q(2), new(1)), q(3)]; %#ok<AGROW>
    end
    if q(2) > new(2) + 1e-9
        keep(end + 1, :) = [max(q(1), new(2)), q(2), q(3)]; %#ok<AGROW>
    end
end
R = sortrows([keep; new]);
end

function id = clean(name)
id = regexprep(lower(name), '[^a-z0-9_]', '_');
end

function varargout = both(c)
varargout = c;
end

function s = choice(yes, a, b)
s = b;
if yes
    s = a;
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['cadagb_' key], varargin{:});
end

function f = finding(code, varargin)
msg = gbd.calc.shared.say(['cadagb_f_' code], varargin{:});
f = struct('code', ['agb_' code], 'msg_tr', msg{1}, 'msg_en', msg{2});
end
