classdef CadPartPlanTest < matlab.unittest.TestCase
    %CADPARTPLANTEST The part plan of a design (gbd.cad.partPlan): the parts of each
    %   architecture, their sizes from the design, their places against the 3-D view, their
    %   masses beside the mass model, and that nothing runs into anything else.
    %
    %   The designs are those of designCase and plainCase. cadClashes cuts the whole assembly
    %   and compares every two sections.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        function testEveryArchitectureHasAPartPlan(tc, arch)
            P = gbd.cad.partPlan(designCase(arch));
            tc.verifyEqual({P.version, P.arch, P.units, P.project}, {1, arch, 'mm', 'RGB'});
            tc.verifyNotEmpty(regexp(P.design_line, 'z_\S* = .*mm$', 'once'));
            ids = {P.parts.id};
            tc.verifyEqual(numel(unique(ids)), numel(ids));
            for p = P.parts
                tc.verifyGreaterThanOrEqual(numel(p.features), 1, p.id);
                tc.verifyGreaterThan(p.volume_mm3, 0, p.id);
                tc.verifyGreaterThan(p.mass_kg, 0, p.id);
                tc.verifyEqual(gbd.cad.material(p.material).id, p.material);
                tc.verifyEqual(p.qty, numel(p.instances), p.id);
                tc.verifyNotEmpty([p.params.source], p.id);
                tc.verifyFalse(any(cellfun(@isempty, {p.params.source})), p.id);
                tc.verifyNotEmpty(p.name_tr);
                tc.verifyNotEmpty(p.name_en);
                tc.verifyTrue(ismember(p.make_buy, {'make', 'buy'}), p.id);
                tc.verifyTrue(ismember(p.group, [1 2 3 4 9]), p.id);
                if strcmp(p.kind, 'housing')
                    tc.verifyEmpty(p.findings, p.id);
                end
                refs = {p.refs.name};
                tc.verifyTrue(all(ismember({'AXIS_Z', 'REF_A'}, refs)), p.id);
                tc.verifyEqual(numel(unique(refs)), numel(refs), p.id);
                tc.verifySize(vertcat(p.refs.center), [numel(refs), 2]);
                for q = p.instances
                    tc.verifyEqual(q.R.' * q.R, eye(3), 'AbsTol', 1e-12);
                    tc.verifyEqual(q.R(:, 1).', [cosd(q.phase), sind(q.phase), 0], 'AbsTol', 1e-12);
                    tc.verifySize(q.t, [1 3]);
                end
            end
            names = [P.parts.instances];
            tc.verifyEqual(numel(unique({names.name})), numel(names));
            % every part but the rear half sits on a part of the plan
            on = P.layout.seats;
            tc.verifyEqual({on.part}, ids);
            held = ~strcmp(ids, 'housing_rear');
            tc.verifyTrue(all(ismember({on(held).on}, ids)));
            tc.verifyEqual(on(~held).on, '');
        end

        function testPartListPerArchitecture(tc, arch)
            planets = @(k) strcat({'sun', 'planet', 'planet_pin', 'planet_rollers', 'ring', 'carrier'}, k);
            both = {'prop_shaft', 'housing_rear', 'housing_front'};
            joined = {'prop_shaft', 'coupling', 'housing_rear', 'housing_front'};
            three = {'housing_rear', 'housing_mid', 'housing_front'};
            prop = {'brg_prop_roller', 'brg_prop_qj', 'liner_prop_in', 'liner_prop_out', 'retainer_prop', 'spacer_prop'};
            of = @(s) {['brg_' s '_roller'], ['brg_' s '_qj'], ['liner_' s '_rear'], ['liner_' s '_front'], ['spacer_' s]};
            held = @(s) [subsref(of(s), substruct('()', {1:4})), {['retainer_' s], ['spacer_' s]}];   % helical gears push along the shaft
            lists = struct( ...
                'M0', {[{'pinion', 'gear'}, both, held('pinion'), prop]}, ...
                'M1', {[{'pinion', 'gear', 'mid_shaft'}, planets(''), {'prop_shaft', 'coupling'}, three, held('pinion'), ...
                    held('mid'), prop]}, ...
                'M2', {[{'quill'}, planets('1'), {'inter'}, planets('2'), joined, prop]}, ...
                'M3', {[{'pinion', 'idler_gear', 'idler_pinion', 'gear', 'prop_shaft'}, three, setdiff(of('pinion'), {'liner_pinion_front'}, 'stable'), ...    % the output gear leaves no room for it
                    of('idler'), prop]}, ...
                'M4', {[planets(''), joined, prop]});
            res = designCase(arch);
            if strcmp(arch, 'M4')                   % the shaft of the sun: a part of its own where the sun has rim enough
                [s, d] = deal(res.R.best.s, res.R.best.quill.sh.d_o);
                if (s.ds - 2.5 * s.m - d) / 2 >= 1.2 * 2.25 * s.m
                    lists.M4 = [{'quill'}, lists.M4];
                end
            end
            P = gbd.cad.partPlan(res);
            ids = {P.parts.id};                     % the rings that stand for a shoulder have their test in SizingTest
            tc.verifyEqual(ids(cellfun(@isempty, regexp(ids, '^spacer_\w+_[a-z]$'))), lists.(arch));
            rollers = P.parts(endsWith({P.parts.id}, '_roller'));
            tc.verifyEqual([rollers.qty], 2 + 2 * strcmp({rollers.id}, 'brg_idler_roller'));
        end

        function testGearDataFromTheDesign(tc, arch)
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            L = res.R.best;
            % id, z, module, width, helix angle [deg], group, number
            switch arch
                case 'M0'
                    rows = {'pinion', L.t.z1, L.s.mn, L.s.b, 15, 1, 1; 'gear', L.t.z2, L.s.mn, L.s.b, 15, 1, 1};
                case 'M1'
                    [s, t] = deal(L.s1, L.t);
                    rows = [{'pinion', t.z1, s.mn, s.b, 15, 1, 1; 'gear', t.z2, s.mn, s.b, 15, 1, 1}; ...
                        planetary('', [t.zs t.zp t.zr t.N], L.s2, 2)];
                case 'M2'
                    rows = [planetary('1', [L.t1.zs L.t1.zp L.t1.zr L.t1.N], L.s1, 1); ...
                        planetary('2', [L.t2.zs L.t2.zp L.t2.zr L.t2.N], L.s2, 2)];
                case 'M3'
                    [s, q, t] = deal(L.s1, L.s2, L.t);
                    rows = {'pinion', t.z1, s.mn, s.b, 0, 1, 1; 'idler_gear', t.z2, s.mn, s.b, 0, 1, 2; ...
                        'idler_pinion', t.z3, q.mn, q.b, 0, 2, 2; 'gear', t.z4, q.mn, q.b, 0, 2, 1};
                case 'M4'
                    rows = planetary('', [L.t.zs L.t.zp L.t.zr L.t.N], L.s, 1);
            end
            for k = 1:size(rows, 1)
                p = P.parts(strcmp({P.parts.id}, rows{k, 1}));
                g = p.gear;
                tc.verifyEqual([g.z, g.mn, g.b, g.beta, p.group, p.qty], [rows{k, 2:7}], 'AbsTol', 1e-9, p.id);
                tc.verifyEqual(g.alpha_n, 20);
                mate = P.parts(strcmp({P.parts.id}, g.mate)).gear;
                tc.verifyNotEmpty(mate, p.id);
                if g.beta > 0
                    tc.verifyEqual(sort({g.hand, mate.hand}), {'left', 'right'});
                end
            end
            isGear = arrayfun(@(p) ~isempty(p.gear), P.parts);
            tc.verifyEqual({P.parts(isGear).id}, rows(:, 1).');
        end

        function testPlanetPositionsMatchThe3DView(tc)
            % the view has x along the axis; its y and z are x and y of the plan
            for code = {'M1', 'M2', 'M4'}
                res = designCase(code{1});
                P = gbd.cad.partPlan(res);
                seen = drawnGears(tc, res, 'planet');
                planets = P.parts(~cellfun(@isempty, regexp({P.parts.id}, '^planet\d?$', 'once')));
                at = zeros(0, 3);
                for p = planets
                    at = [at; vertcat(p.instances.t)]; %#ok<AGROW>
                    % the pin and the rollers of a planet stand where it does
                    for other = {'planet_pin', 'planet_rollers'}
                        q = P.parts(strcmp({P.parts.id}, [other{1}, p.id(7:end)]));
                        t = vertcat(q.instances.t);
                        tc.verifyEqual(t(:, 1:2), at(end - p.qty + 1:end, 1:2));
                    end
                end
                tc.verifySize(seen, [sum([planets.qty]), 4]);
                tc.verifyEqual(sortrows(round(at(:, 1:2), 5)), sortrows(round(seen(:, 1:2), 5)), 'AbsTol', 2e-5);
            end
        end

        function testGearStationsMatchThe3DView(tc, arch)
            % every toothed part: its axis and its faces are those of the drawing. The view has the
            % lengths of the mass model. Where the hub of the first carrier is longer than there
            % (gbd.cad.plan.longerHub), the second stage of the plan stands that much further on
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            more = 0;
            hub = P.layout.sized(strcmp({P.layout.sized.id}, 'hub_length'));
            if ~isempty(hub)
                more = hub.to - hub.from;
            end
            for tag = {'pinion', 'gear', 'sun', 'planet', 'ring', 'idler_gear', 'idler_pinion'}
                mine = zeros(0, 4);
                for p = P.parts(~cellfun(@isempty, regexp({P.parts.id}, ['^' tag{1} '\d?$'], 'once')))
                    teeth = p.surfaces(strcmp({p.surfaces.type}, 'gear_teeth'));
                    for q = p.instances
                        back = more * endsWith(p.id, '2');
                        mine(end + 1, :) = [q.t(1:2), q.t(3) - back + [teeth.z0, teeth.z1]]; %#ok<AGROW>
                    end
                end
                seen = drawnGears(tc, res, tag{1});
                tc.verifyEqual(sortrows(round(mine, 5)), sortrows(round(seen, 5)), 'AbsTol', 2e-5, tag{1});
            end
        end

        function testHousingOutlineIsTheMassModelStadium(tc, arch)
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            env = res.R.best.env;
            for half = P.parts(ismember({P.parts.id}, {'housing_rear', 'housing_front'}))
                % the shell round the stages; the noses are round the output axis
                shells = half.features(startsWith({half.features.name}, 'Shell'));
                [~, k] = max(arrayfun(@(f) gbd.cad.profileArea(f.args.outline), shells));
                a = shells(k).args;
                U = 0;
                for s = a.outline
                    v = diff(s.p);
                    L = hypot(v(1), v(2));
                    if strcmp(s.type, 'arc')
                        w = s.p - s.c;
                        turn = mod(diff(atan2(w(:, 2), w(:, 1))), 2 * pi);
                        L = hypot(w(1, 1), w(1, 2)) * (turn + 2 * pi * (turn < 1e-9));
                    end
                    U = U + L;
                end
                % P and A_u of rgb_mass 'housing'
                tc.verifyEqual(U, 2 * env.a + pi * env.D_z, 'RelTol', 1e-9);
                tc.verifyEqual(gbd.cad.profileArea(a.outline), pi / 4 * env.D_z^2 + env.a * env.D_z, 'RelTol', 1e-9);
            end
            % the parts follow each other, from the rearmost to the front face
            H = P.parts(strcmp({P.parts.kind}, 'housing'));
            z = arrayfun(@(p) faceOf(p), H, 'UniformOutput', false);
            z = vertcat(z{:});
            tc.verifyEqual(z(2:end, 1), z(1:end - 1, 2), 'AbsTol', 1e-9);
            tc.verifyEqual(P.layout.joints, unique(z(2:end, 1)).', 'AbsTol', 1e-9);
            h = P.layout.housing;
            tc.verifyEqual([h.cad_mm, h.estimate_mm], [z(end) - z(1), env.L_g], 'AbsTol', 1e-9);
            tc.verifyEqual([h.cad_kg, h.estimate_kg], [sum([H.mass_kg]), res.R.best.mass.housing], 'RelTol', 1e-12);
            % a departure of more than a tenth is said, with the four numbers
            said = P.findings(strcmp({P.findings.code}, 'housing_differs'));
            off = max(abs([h.cad_mm / h.estimate_mm, h.cad_kg / h.estimate_kg] - 1)) > 0.1;
            tc.verifyEqual(~isempty(said), off);
            if off
                tc.verifySubstring(said.msg_en, [gbd.ui.fmt(round(h.cad_mm, 1), 'en') ' mm']);
                tc.verifySubstring(said.msg_tr, [gbd.ui.fmt(round(env.L_g, 1), 'tr') ' mm']);
            end
        end

        function testMeshPhaseOfPlanets(tc)
            % on every line of centres the middle of a tooth lies over the middle of a space:
            % the turns of the plan against the tooth thickness of gbd.cad.gearData
            for code = {'M1', 'M2', 'M4'}
                P = gbd.cad.partPlan(designCase(code{1}));
                for ring = P.parts(strcmp({P.parts.kind}, 'ring'))
                    tag = ring.id(5:end);
                    sun = P.parts(strcmp({P.parts.id}, ['sun' tag]));
                    planet = P.parts(strcmp({P.parts.id}, ['planet' tag]));
                    for q = planet.instances
                        psi = atan2d(q.t(2), q.t(1));
                        % place of a space on the pitch circle, along the common tangent, in pitches
                        s = (90 + sun.instances.phase - psi) * sun.gear.z / 360;
                        p = -(90 + q.phase - psi - 180) * planet.gear.z / 360;
                        tc.verifyEqual(abs(mod(s - p, 1) - 0.5), 0, 'AbsTol', 1e-9);
                        p = (90 + q.phase - psi) * planet.gear.z / 360;
                        r = (90 + ring.instances.phase - psi) * ring.gear.z / 360;
                        tc.verifyEqual(abs(mod(p - r, 1) - 0.5), 0, 'AbsTol', 1e-9);
                    end
                end
            end
        end

        function testM3IdlersAreTwoInstancesOfOnePart(tc)
            res = designCase('M3');
            P = gbd.cad.partPlan(res);
            g = res.R.best.g;
            a = [res.R.best.s1.g.a, res.R.best.s2.g.a];
            for id = {'idler_gear', 'idler_pinion'}
                p = P.parts(strcmp({P.parts.id}, id{1}));
                tc.verifyEqual(p.qty, 2);
                t = vertcat(p.instances.t);
                % the centre distances to the input and to the output axis
                tc.verifyEqual(hypot(t(:, 1), t(:, 2) - g.e), a([1 1]).', 'AbsTol', 1e-9);
                tc.verifyEqual(hypot(t(:, 1), t(:, 2)), a([2 2]).', 'AbsTol', 1e-9);
                tc.verifyEqual(t(:, 1), [g.y; -g.y], 'AbsTol', 1e-9);
                tc.verifyEqual(t(1, 2:3), t(2, 2:3), 'AbsTol', 1e-12);
            end
            tc.verifyEqual({P.layout.axes.name}, {'output', 'input', 'idler_1', 'idler_2'});
        end

        function testM3IdlerPhasingFromTheDesign(tc)
            % the four meshes at once, with both idlers alike: gear and pinion turned together
            res = designCase('M3');
            P = gbd.cad.partPlan(res);
            of = @(id) P.parts(strcmp({P.parts.id}, id));
            [in, idler, pin, out] = deal(of('pinion'), of('idler_gear'), of('idler_pinion'), of('gear'));
            tc.verifyEqual([pin.instances.phase], [idler.instances.phase]);
            for k = 1:2
                tc.verifyEqual(mismatch(in, 1, idler, k), 0, 'AbsTol', 1e-6);
                tc.verifyEqual(mismatch(pin, k, out, 1), 0, 'AbsTol', 1e-6);
            end
            tc.verifyFalse(any(strcmp({P.findings.code}, 'idler_phase')));
            % the turn between the two idlers follows from the angles of the design, up to
            % whole pitches of the gear of the idler: -2 alpha (1 + z1/z2)
            t = res.R.best.t;
            turn = diff([idler.instances.phase]) * t.z2 / 360;
            want = -rad2deg(2 * res.R.best.g.alpha) * (1 + t.z1 / t.z2) * t.z2 / 360;
            tc.verifyEqual(abs(mod(turn - want + 0.5, 1) - 0.5), 0, 'AbsTol', 1e-9);
            % another offset does not let the second idler in
            g = res.R.best.g;
            for e = g.e + [0.2 0.4 0.6]
                [a1, a2] = deal(res.R.best.s1.g.a, res.R.best.s2.g.a);
                [q, L] = deal(g, res);
                q.e = e;
                q.alpha = acos((a1^2 + e^2 - a2^2) / (2 * a1 * e));
                q.beta = acos((a2^2 + e^2 - a1^2) / (2 * a2 * e));
                q.y = a1 * sin(q.alpha);
                H = (t.z2 / gcd(t.z2, t.z3)) * (t.z3 + t.z4) * q.beta / pi ...
                    + (t.z3 / gcd(t.z2, t.z3)) * (t.z1 + t.z2) * q.alpha / pi;
                off = abs(H - round(H)) * gcd(t.z2, t.z3) / t.z2;       % pitches at the output gear
                L.R.best.g = q;
                L.R.best.env.a = e;
                P = gbd.cad.partPlan(L);
                F = P.findings(strcmp({P.findings.code}, 'idler_phase'));
                tc.verifyEqual(~isempty(F), off > 1e-3);
            end
        end

        function testM3InputBearingNarrowerThanTheWall(tc)
            % a bearing of 4 mm in walls of 5 and 10 mm: the holes go through both
            res = designCase('M3');
            narrow = selection('pinion_roller', res.R.best.inp.sh.d_o);
            narrow.B = 4;
            P = gbd.cad.partPlan(res, struct('bearings', narrow));
            input = P.layout.axes(2).xy;
            for one = {'housing_rear', [0 5]; 'housing_mid', P.layout.joints}.'
                s = P.parts(strcmp({P.parts.id}, one{1})).surfaces;
                s = s(strcmp({s.type}, 'bearing_seat_housing'));
                s = s(vecnorm(vertcat(s.center) - input, 2, 2) < 1e-9);
                tc.verifyLessThanOrEqual(min([s.z0]), one{2}(1) + 1e-9);
                tc.verifyGreaterThanOrEqual(max([s.z1]), one{2}(2) - 1e-9);
            end
            tc.verifyEmpty(cadClashes(P));
        end

        function testM3HousingWrapsFourAxes(tc)
            res = designCase('M3');
            P = gbd.cad.partPlan(res);
            for half = P.parts(ismember({P.parts.id}, {'housing_rear', 'housing_front'}))
                shell = half.features(strcmp({half.features.name}, 'Shell')).args.outline;
                S = polyshape(outlinePoints(shell));
                for id = {'pinion', 'idler_gear', 'idler_pinion', 'gear'}
                    p = P.parts(strcmp({P.parts.id}, id{1}));
                    for q = p.instances
                        a = (0:5:355).';
                        rim = q.t(1:2) + (p.gear.da / 2 + 10) * [cosd(a), sind(a)];
                        tc.verifyTrue(all(isinterior(S, rim)), id{1});
                    end
                end
            end
            % each idler has a liner with a roller and the QJ in the rear half and one with a
            % roller in the front one
            seats = {};
            for id = {'housing_rear', 'housing_front'}
                s = P.parts(strcmp({P.parts.id}, id{1})).surfaces;
                seats{end + 1} = vertcat(s(strcmp({s.type}, 'bearing_seat_housing')).center); %#ok<AGROW>
            end
            for k = 3:4
                at = P.layout.axes(k).xy;
                n = cellfun(@(c) nnz(hypot(c(:, 1) - at(1), c(:, 2) - at(2)) < 1e-9), seats);
                tc.verifyEqual(n, [1 1]);
            end
            % the front roller of the input shaft stands beside the output gear, clear of its
            % tips, and the plate gives that gear room
            r = P.parts(strcmp({P.parts.id}, 'brg_pinion_roller'));
            z = max(arrayfun(@(q) q.t(3), r.instances));
            gear = P.parts(strcmp({P.parts.id}, 'gear'));
            tc.verifyGreaterThan(z + r.bearing.B, gear.instances.t(3));
            tc.verifyGreaterThan(res.R.best.g.e - r.bearing.D / 2, gear.gear.da / 2);
            plate = P.parts(strcmp({P.parts.id}, 'housing_mid'));
            cut = plate.features(startsWith({plate.features.name}, 'Relief')).args;
            tc.verifyGreaterThanOrEqual(cut.circles(3), gear.gear.da + 4 - 1e-9);
            % no room is left for a liner, and the app says so; the seat is clear of the gear by
            % 2 mm and lies open there: no edge of aluminium thinner than a liner is left
            tc.verifyFalse(any(strcmp({P.parts.id}, 'liner_pinion_front')));
            tc.verifyTrue(any(strcmp({r.findings.code}, 'liner_left_out')));
            R = r.bearing.D / 2;
            tc.verifyGreaterThanOrEqual(res.R.best.g.e - R - gear.gear.da / 2, 2 - 1e-9);
            left = res.R.best.g.e - R - cut.circles(3) / 2;
            tc.verifyTrue(left < 0 || left >= 2.5);
            tc.verifyEqual(cut.z0, gear.instances.t(3) - 2, 'AbsTol', 1e-9);
        end

        function testMassesShownBesideTheMassModel(tc, arch)
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            m = res.R.best.mass;
            tc.verifyTrue(all(isfinite([P.parts.mass_model_kg])));
            tc.verifyEqual(P.mass.model_kg, m.total);
            tc.verifyEqual(P.mass.cad_kg, sum([P.parts.qty] .* [P.parts.mass_kg]), 'RelTol', 1e-12);
            of = @(list) sum([P.parts(ismember({P.parts.id}, list)).qty] ...
                .* [P.parts(ismember({P.parts.id}, list)).mass_model_kg]);
            tc.verifyEqual(of({'housing_rear', 'housing_mid', 'housing_front'}), m.housing, 'RelTol', 1e-9);
            brg = P.parts(startsWith({P.parts.id}, 'brg_'));
            tc.verifyEqual(of({brg.id}), m.bearings, 'RelTol', 1e-9);
            if strcmp(arch, 'M1')
                tc.verifyEqual(of({'planet', 'planet_rollers'}), m.planets, 'RelTol', 1e-9);
                tc.verifyEqual(of({'carrier', 'planet_pin'}), m.carrier, 'RelTol', 1e-9);
            end
            % the shafts of the estimate have shoulders and rings: group by group against the
            % drawn parts in MassModelTest
            tc.verifyEqual(P.mass.cad_kg, m.total - m.fasteners, 'RelTol', 0.02);
        end

        function testBearingsStandWhereTheShaftCalculationHasThem(tc, arch)
            % every span is that of the calculation, and the gear of a propeller shaft sits
            % midway between its rollers; so none of the findings about them
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            ids = {P.parts.id};
            s = P.layout.spans;
            tc.verifyEqual([s.cad_mm], [s.design_mm], 'AbsTol', 1e-9);
            tc.verifyEqual([s.rel], zeros(1, numel(s)), 'AbsTol', 1e-12);
            tc.verifyEqual(s(end).design_mm, res.R.in.prop_span);
            r = P.parts(strcmp(ids, 'brg_prop_roller'));
            z = arrayfun(@(q) q.t(3), r.instances) + r.bearing.B / 2;
            tc.verifyEqual(abs(diff(z)), res.R.in.prop_span, 'AbsTol', 1e-9);
            if ismember(arch, {'M0', 'M3'})
                g = P.parts(strcmp(ids, 'gear'));
                tc.verifyEqual(mean(z), g.instances.t(3) + g.gear.b / 2, 'AbsTol', 1e-9);
            end
            codes = {P.findings.code};
            tc.verifyFalse(any(ismember({'span_differs', 'gear_overhung', 'wall_closes_stage'}, codes)));
            if ~ismember(arch, {'M0', 'M3'})
                Q = gbd.cad.partPlan(plainCase(arch));
                tc.verifyFalse(any(ismember({'span_differs', 'gear_overhung', 'wall_closes_stage'}, {Q.findings.code})));
            end
        end

        function testInnerBearingInFrontOfTheRearWallHasItsSeat(tc)
            % M3 with a wide second stage or a short span: the inner roller of the propeller shaft
            % stands 12 mm in front of the outer face of the rear wall, whose boss reaches to it
            res = designCase('M3');
            r = gbd.cad.partPlan(res).parts;
            z = min(arrayfun(@(q) q.t(3), r(strcmp({r.id}, 'brg_prop_roller')).instances));
            res.R.in.prop_span = res.R.in.prop_span - 2 * (12 - z);
            P = gbd.cad.partPlan(res);
            ids = {P.parts.id};
            q = P.parts(strcmp(ids, 'brg_prop_roller'));
            tc.assertEqual(min(arrayfun(@(i) i.t(3), q.instances)), 12, 'AbsTol', 1e-9);
            s = P.parts(strcmp(ids, 'housing_rear')).surfaces;
            liner = P.parts(strcmp(ids, 'liner_prop_in'));
            [at, D] = deal(liner.instances.t(3), liner.params(strcmp({liner.params.name}, 'D_out')).value);
            on = strcmp({s.type}, 'bearing_seat_housing') & abs([s.d] - D) < 1e-6 & cellfun(@(c) norm(c) < 1e-6, {s.center});
            tc.verifyEqual(nnz(on), 1);
            tc.verifyLessThanOrEqual(s(on).z0, at + 1e-9);
            tc.verifyGreaterThan(s(on).z1, at + 1);
            tc.verifyEmpty(cadClashes(P));
            % so every part has one it sits on, and the oil finds the way to every liner
            L = P.layout.seats;
            tc.verifyEqual({L(cellfun(@isempty, {L.on})).part}, {'housing_rear'});
            tc.verifyNotEmpty(gbd.cad.oil.system(P, gbd.cad.oil.supply(res)));
        end

        function testFaultsOfALayoutAreStillSaid(tc)
            % a span too short for the gear between the rollers: they give way, and it is said
            res = designCase('M0');
            res.R.in.prop_span = 100;
            P = gbd.cad.partPlan(res);
            s = P.layout.spans(2);
            tc.verifyGreaterThan(s.cad_mm, 110);
            F = P.findings(strcmp({P.findings.code}, 'span_differs'));
            tc.verifyNumElements(F, 1);
            for lang = {'tr', 'en'}
                msg = F.(['msg_' lang{1}]);
                tc.verifySubstring(msg, P.parts(strcmp({P.parts.id}, 'prop_shaft')).(['name_' lang{1}]));
                tc.verifySubstring(msg, '100 mm');
                tc.verifySubstring(msg, [gbd.ui.fmt(s.cad_mm, lang{1}) ' mm']);
            end
            tc.verifyEmpty(cadClashes(P));
            % a gear behind both rollers: by the moments about the outer one the inner takes
            % F (1 + o/s) = F (1 + 60/240)
            b = struct('kind', {'roller', 'qj', 'roller'}, 'z', {90, 280, 330}, 'B', {20, 50, 20});
            f = gbd.cad.plan.overhung(P.parts(strcmp({P.parts.id}, 'prop_shaft')), 40, b);
            tc.verifySubstring(f.msg_en, 'takes 1.25 times');
            tc.verifyEmpty(gbd.cad.plan.overhung(P.parts(1), 200, b));
            % the plate between the stages made one with the rear half shuts the gear in
            P = gbd.cad.partPlan(designCase('M1'));
            wall = gbd.cad.plan.wall('rear', 'stage', 107, [0 0 92 20 97; 0 148 84 18 98]);
            f = gbd.cad.plan.closedIn(P.parts, wall, [0 554]);
            tc.verifyEqual({f.code}, {'wall_closes_stage'});
            % 90 x 2/cos(15 deg) and the two addenda of 2 mm
            tc.verifySubstring(f.msg_tr, 'Çark gövdeye takılamaz. Çapı 190,35 mm');
            tc.verifySubstring(f.msg_tr, 'z = 107 mm');
            wall.part = 'mid';
            tc.verifyEmpty(gbd.cad.plan.closedIn(P.parts, wall, [0 554]));
        end

        function testPlateBetweenTheStages(tc)
            % M1 and M3: a plate of its own between the halves, with their bolts and dowels, a
            % sealing face to each and the seats of the front rollers
            for code = {'M1', 'M3'}
                P = gbd.cad.partPlan(designCase(code{1}));
                of = @(id) P.parts(strcmp({P.parts.id}, id));
                [rear, mid, front] = deal(of('housing_rear'), of('housing_mid'), of('housing_front'));
                tc.verifyEqual({mid.kind, mid.material, mid.make_buy, mid.group}, {'housing', 'a357', 'make', 4});
                tc.verifyEqual(diff(P.layout.joints), gbd.cad.rule('housing_plate_t'), 'AbsTol', 1e-9);
                for f = {'FlangeHoles', 'DowelHoles'}
                    c = arrayfun(@(p) p.features(strcmp({p.features.name}, f{1})).args.circles, ...
                        [rear, mid, front], 'UniformOutput', false);
                    tc.verifyEqual(c{2}, c{1}, 'AbsTol', 1e-9);
                    tc.verifyEqual(c{3}, c{1}, 'AbsTol', 1e-9);
                end
                tc.verifySize(c{1}, [2 3]);
                % the bolts and dowels as bought parts, through 10 + 10 + 10 mm
                h = P.layout.hardware;
                n = size(rear.features(strcmp({rear.features.name}, 'FlangeHoles')).args.circles, 1);
                tc.verifyEqual({h(1:4).id}, {'joint_bolt', 'joint_nut', 'joint_washer', 'joint_dowel'});
                tc.verifyEqual([h([1 4]).qty; h([1 4]).grip_mm], [n 2; 30 30], 'AbsTol', 1e-9);
                face = @(p, type) p.surfaces(strcmp({p.surfaces.type}, type)).z0;
                tc.verifyEqual([face(mid, 'joint_face'), face(mid, 'seal_face')], ...
                    [face(rear, 'joint_face'), face(front, 'joint_face')], 'AbsTol', 1e-9);
                on = P.layout.seats;
                held = @(id) on(strcmp({on.part}, id)).on;
                tc.verifyEqual({held('housing_mid'), held('housing_front')}, {'housing_rear', 'housing_mid'});
                tc.verifyEqual(mid.name_tr, 'Ara gövde plakası');
            end
        end

        function testIncludeSubset(tc)
            res = designCase('M4');
            whole = gbd.cad.partPlan(res);
            ids = {whole.parts.id};
            keep = ids(~startsWith(ids, 'housing_'));
            P = gbd.cad.partPlan(res, struct('include', {keep}, 'project', 'Dişli Kutusu'));
            tc.verifyEqual({P.parts.id}, keep);
            n = arrayfun(@(p) sscanf(p.partNo(end - 2:end), '%d'), P.parts);
            tc.verifyEqual(n, 1:numel(keep));
            group = 1 + 2 * strcmp(keep{1}, 'quill');       % a sun cut on its shaft is a gear, a shaft of its own is in group 3
            tc.verifyEqual(P.parts(1).partNo, sprintf('Dişli Kutusu-%02d-001', group));
            tc.verifyEqual(P.parts(1).file, sprintf('Disli_Kutusu-%02d-001', group));
            tc.verifyEqual(P.project, 'Dişli Kutusu');
            tc.verifyEqual(P.mass.model_kg, whole.mass.model_kg);
            tc.verifyLessThan(P.mass.cad_kg, whole.mass.cad_kg);
            tc.verifyError(@() gbd.cad.partPlan(res, struct('include', {{'sun', 'turbine'}})), 'gbd:cad:include');
            P = gbd.cad.partPlan(res, struct('template', '<proje>_<sıra:2>'));
            tc.verifyEqual(P.parts(2).partNo, 'RGB_02');
            % what is wrong with the numbering is a finding of the plan
            P = gbd.cad.partPlan(res, struct('template', '<proje>'));
            tc.verifyTrue(any(strcmp({P.findings.code}, 'cadnumbering_sequence')));
        end

        function testNoDesignRefused(tc)
            res = designCase('M4');
            bad = res;
            bad.ok = false;
            for one = {bad, [], struct('ok', true)}
                try
                    gbd.cad.partPlan(one{1});
                    tc.verifyFail('a run without a design was taken');
                catch err
                    tc.verifyEqual(err.identifier, 'gbd:cad:noDesign');
                    tc.verifySubstring(err.message, 'önce geçerli bir tasarım');
                end
            end
            res.arch = 'M9';
            tc.verifyError(@() gbd.cad.partPlan(res), 'gbd:cad:arch');
        end

        function testStudyDesignPlan(tc)
            res = designCase('M1', 'search');
            P = gbd.cad.partPlan(res);
            n = @(id) numel(P.parts(strcmp({P.parts.id}, id)).instances);
            tc.verifyEqual([n('planet'), n('planet_pin'), n('planet_rollers')], [4 4 4]);
            tc.verifyEqual(P.parts(1).partNo, 'RGB-01-001');
            tc.verifyEqual(P.parts(4).partNo, 'RGB-02-004');
            tc.verifyEqual({P.layout.axes.name}, {'output', 'input'});
            L = res.R.best;                         % (z1 + z2) mn/(2 cos(beta))
            tc.verifyEqual(P.layout.axes(2).xy, [0, (L.t.z1 + L.t.z2) * L.s1.mn / 2 / cosd(15)], 'AbsTol', 1e-4);
            tc.verifyEqual({P.layout.walls.name}, {'rear', 'stage', 'ring', 'inner', 'front'});
            % the inner roller 2 mm behind the end of the coupling (testCouplingOfTheStudyByHand),
            % 30.8 mm wide, the outer one 300 mm further
            z = [P.layout.walls.z];
            tc.verifyTrue(issorted(z, 'strictascend'));
            tc.verifyEqual(z([1 4 5]) - P.layout.coupling.from, [-P.layout.coupling.from, 2.5, 30.8 + 300], 'AbsTol', 1e-9);
        end

        % ---- the ring gear in its half, the flange for the propeller
        function testRingOfTheStudyIsHeldByHand(tc)
            % A ring of 101 teeth of 2.25 mm with 4998 N m for seconds. On the outside of
            % 248.625 mm 40.2 kN. The rim behind the teeth is 7.875 mm, so the pins are 5 mm:
            % half of one is less than a third of the rim. The ring is 56 mm wide, and pins of 5 mm are
            % sold up to 50 mm. Twelve of these press with 40 206/(12 x 50 x 2.5) = 26.8 MPa on the
            % aluminium; allowed are 240/(1.25 x 1.5) = 128 MPa. Their shear is half the pressure.
            T = 4998;
            H = gbd.cad.plan.ringHold(struct('z', 101, 'mn', 2.25), 248.625, [141 197], -1, T, 0);
            tc.verifyEqual([H.d, H.n, H.L], [5, 12, 50]);
            tc.verifyEqual([H.p, H.p_all, H.tau], [2000 * T / 248.625 / (12 * 50 * 2.5), 128, H.p / 2], 'RelTol', 1e-12);
            tc.verifyEqual(H.p, 26.8, 'AbsTol', 0.1);
            % open towards the joint: the lip ahead of the ring, the snap ring behind it
            tc.verifyEqual([H.lip_z, H.groove_z, H.z_sleeve], [197 202, 139 141, 133 202], 'AbsTol', 1e-9);
            tc.verifyEqual([H.sleeve_d, H.lip_d, H.groove_d], [263.625, 240.75, 252.625], 'AbsTol', 1e-9);
            % more torque than twelve pins carry: more pins
            M = gbd.cad.plan.ringHold(struct('z', 101, 'mn', 2.25), 248.625, [141 197], -1, 10 * T, 0);
            tc.verifyEqual(M.n, ceil(12 * 10 * H.p / 128));

            % the study: 388.48 x 90/31 x 121/35 x 1.375 = 5361 N m on the ring of 121 teeth of
            % 2 mm. Its rim is 7 mm, so the pins are 4 mm, and these are sold up to 40 mm
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            ring = P.parts(strcmp({P.parts.id}, 'ring'));
            half = P.parts(strcmp({P.parts.id}, 'housing_front'));
            s = res.R.best.s2;
            T = 1.375 * s.Ft_mesh * s.ds * 4 / 2000 * 121 / 35;
            tc.verifyEqual(T, 5361.3, 'AbsTol', 1);
            D = 2 * (121 + 2.5) + 2 * 7;
            H = gbd.cad.plan.ringHold(struct('z', 121, 'mn', 2), D, [141 197], -1, T, 0);
            tc.verifyEqual([H.d, H.n, H.L], [4, 12, 40]);
            tc.verifyEqual(P.layout.hardware(strcmp({P.layout.hardware.id}, 'ring_pin')).size, '4 x 40 mm');
            tc.verifyEqual(ring.params(strcmp({ring.params.name}, 'D_out')).value, D, 'AbsTol', 1e-9);
            % the same grooves in both parts, where the plan puts the ring
            a = ring.features(strcmp({ring.features.name}, 'PinGrooves')).args.circles;
            b = half.features(strcmp({half.features.name}, 'PinGrooves')).args.circles;
            tc.verifySize(a, [12 3]);
            R = ring.instances.R(1:2, 1:2);
            tc.verifyEqual((R * a(:, 1:2).').', b(:, 1:2), 'AbsTol', 1e-9);
            % those of the sleeve run on to its open end, and leave most of the shoulder that
            % holds the snap ring: 12 x 4 mm of 820 mm
            slot = half.features(strcmp({half.features.name}, 'PinGrooves')).args;
            tc.verifyEqual([slot.z0, slot.z1], [133 197], 'AbsTol', 1e-9);
            tc.verifyEqual(H.shoulder, 1 - 48 / (pi * D), 'RelTol', 1e-12);
            % a groove of 4 mm on the outside, as long as the ring is wide, takes a little less than half its circle
            lost = pi / 4 * 4^2 * 12 * 56 / 2;
            bare = gbd.cad.part.ring('ring', struct('z', 121, 'mn', 2, 'alpha_n', 20, 'b', 56, ...
                'mate', 'planet', 'da', ring.gear.da), D);
            tc.verifyEqual(bare.volume_mm3 - ring.volume_mm3, lost, 'RelTol', 0.02);
        end

        function testPinsAreThoseThatAreSold(tc)
            % ISO 8734:1997, Table 1: the shortest and the longest length of some diameters. The rim of
            % the ring here takes pins of 8 mm, which start at 18 mm. It is only 16 mm wide, so it gets
            % the next thinner ones, of 6 mm
            for k = [3 8 30; 4 10 40; 5 12 50; 6 14 60; 8 18 80; 16 40 100].'
                L = gbd.cad.plan.pinLengths(k(1));
                tc.verifyEqual([L(1), L(end)], k(2:3).');
                tc.verifyTrue(issorted(L, 'strictascend'));
            end
            [L, c] = gbd.cad.plan.pinLengths(7);
            tc.verifyEmpty(L);
            tc.verifyEqual(c, NaN);
            H = gbd.cad.plan.ringHold(struct('z', 101, 'mn', 2.25), 257, [0 16], -1, 1000, 0);
            tc.verifyEqual([H.d, H.L], [6 16]);
            tc.verifyEqual(H.n, max(12, ceil(2e6 / 257 / (16 * 3 * 128))));
            % what the plan of each study buys is on the list of the standard
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                P = gbd.cad.partPlan(designCase(code{1}), struct('lube', true));
                for h = P.layout.hardware(strcmp({P.layout.hardware.standard}, 'ISO 8734'))
                    x = sscanf(h.size, '%f x %f mm');
                    tc.verifyTrue(any(gbd.cad.plan.pinLengths(x(1)) == x(2)), [code{1} ' ' h.id ' ' h.size]);
                end
            end
        end

        function testEveryRingGearIsHeld(tc)
            % the lip stops ring and pins and lets planets and carrier turn; the sleeve stays inside
            % the shell; the ring can come in from the open end
            for code = {'M1', 'M2', 'M4'}
                res = designCase(code{1});
                P = gbd.cad.partPlan(res);
                for ring = P.parts(strcmp({P.parts.kind}, 'ring'))
                    on = P.layout.seats;
                    half = P.parts(strcmp({P.parts.id}, on(strcmp({on.part}, ring.id)).on));
                    what = [code{1} ' ' ring.id];
                    of = @(name) half.features(strcmp({half.features.name}, name)).args;
                    [lip, groove, entry] = deal(of('RingLip'), of('RingGroove'), of('RingEntry'));
                    D = ring.params(strcmp({ring.params.name}, 'D_out')).value;
                    pin = ring.params(strcmp({ring.params.name}, 'pin_groove_d')).value;
                    tc.verifyLessThan(lip.circles(3), D - pin, what);
                    tag = ring.id(5:end);
                    planet = P.parts(strcmp({P.parts.id}, ['planet' tag]));
                    carrier = P.parts(strcmp({P.parts.id}, ['carrier' tag]));
                    reach = 2 * norm(planet.instances(1).t(1:2)) + planet.gear.da;
                    turning = max(reach, carrier.params(strcmp({carrier.params.name}, 'plate_d')).value);
                    tc.verifyGreaterThan(lip.circles(3), turning + 2 * gbd.cad.rule('running_clearance'), what);
                    tc.verifyEqual(entry.circles(3), D, 'AbsTol', 1e-9, what);
                    tc.verifyGreaterThan(groove.circles(3), D, what);
                    z = ring.instances.t(3) + [0, ring.gear.b];
                    open = 1 - 2 * strcmp(half.id, 'housing_front');           % towards the joint
                    if open > 0
                        tc.verifyEqual([lip.z1, groove.z0, entry.z0], [z(1), z(2), groove.z1], 'AbsTol', 1e-9, what);
                    else
                        tc.verifyEqual([lip.z0, groove.z1, entry.z1], [z(2), z(1), groove.z0], 'AbsTol', 1e-9, what);
                    end
                    tc.verifyEmpty(half.findings, what);
                end
            end
        end

        function testPropellerFlangeHasThePublishedPattern(tc)
            % the reference propeller is the Hartzell HC-E5A-3A/NC10245B: flange A, twelve 9/16 in
            % bolts on 5.125 in (EASA TCDS IM.P.125). 1.5 bolt diameters to the edge ask for
            % 130.175 + 3 x 14.2875 = 173.04 mm, more than twice the shaft of 75 mm
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            F = P.layout.prop_flange;
            tc.verifyEqual({F.state, F.propeller, F.flange, F.n}, {'known', 'study_pc12', 'A', 12});
            tc.verifyEqual([F.circle, F.d_bolt, F.d], [130.175, 14.2875, 173.0375], 'AbsTol', 1e-9);
            shaft = P.parts(strcmp({P.parts.id}, 'prop_shaft'));
            f = shaft.features(strcmp({shaft.features.name}, 'PropellerHoles'));
            tc.verifyEqual({f.type, size(f.args.circles, 1)}, {'Pocket', 12});
            tc.verifyEqual(hypot(f.args.circles(:, 1), f.args.circles(:, 2)), repmat(130.175 / 2, 12, 1), 'AbsTol', 1e-9);
            face = shaft.surfaces(strcmp({shaft.surfaces.id}, 'flange'));
            tc.verifyEqual([f.args.z1, f.args.z1 - f.args.z0], [face.z0, 20], 'AbsTol', 1e-9);
            tc.verifyFalse(any(startsWith({P.findings.code}, 'prop_flange')));
            % the bolts go in from behind: 20 mm of flange, 2.5 x 14.2875 mm, 2 mm clearance
            tc.verifyEqual(F.gap, 57.71875, 'AbsTol', 1e-9);
            % the holes are taken off the mass
            [A, rc] = gbd.cad.profileArea(shaft.profile);
            tc.verifyEqual(shaft.volume_mm3, 2 * pi * rc * A - 12 * pi / 4 * 14.2875^2 * 20, 'RelTol', 1e-12);
            % a propeller the library does not know: the lightest published pattern that holds
            own = res;
            own.params.prop_mass_kg = 80;
            Q = gbd.cad.partPlan(own);
            F = Q.layout.prop_flange;
            tc.verifyEqual({F.state, F.taken, F.given, isempty(F.class)}, {'known', true, false, false});
            tc.verifyLessThanOrEqual(F.d^2 * F.t, P.layout.prop_flange.d^2 * P.layout.prop_flange.t);
            tc.verifyGreaterThanOrEqual(F.dowels, F.dowels_needed);
            q = Q.findings(strcmp({Q.findings.code}, 'prop_flange_taken'));
            tc.verifySubstring(q.msg_en, 'lightest published flange');
            % the torque of M2 is more than any published one holds: the app sizes its own
            own = designCase('M2');
            Q = gbd.cad.partPlan(own);
            F = Q.layout.prop_flange;
            d = F.nose;
            tc.verifyEqual({F.state, F.class}, {'own', '10.9'});
            tc.verifyTrue(any(strcmp({Q.findings.code}, 'prop_flange_own')));
            shaft = Q.parts(strcmp({Q.parts.id}, 'prop_shaft'));
            c = shaft.features(strcmp({shaft.features.name}, 'PropellerHoles')).args.circles;
            tc.verifySize(c, [F.n + F.dowels, 3]);
            % seven tenths of the dowels carry the limit torque in shear within the shaft steel, and
            % a whole diameter of steel is left between two holes. The flange as a plate held by
            % the shaft bends under the most loaded bolt
            in = own.R.in;
            % and that of the propeller fault: twice the torque without yielding, three times it
            % without breaking
            tau = 2000 * in.T_prop / F.circle / (F.dowels * pi / 4 * F.d_dowel^2);
            used = [in.K_over * 1.5, 2, 3] * tau * sqrt(3) ./ [in.shaft_sy, in.shaft_sy, in.shaft_su];
            tc.verifyEqual(F.tau / F.tau_all, max(used) / 0.7, 'RelTol', 1e-12);
            tc.verifyLessThanOrEqual(max(used) / 0.7, 1);
            M = in.M_gyro + in.nz_gyro * in.m_prop * in.g * in.prop_overhang / 1000;
            bend = (4000 * M / (F.n * F.circle) + in.thrust / F.n) * (F.circle - d) / 2 / (pi * d / F.n * F.t^2 / 6);
            tc.verifyLessThanOrEqual(bend, in.shaft_sy / 1.5);
            gap = hypot(c(:, 1) - c(:, 1).', c(:, 2) - c(:, 2).') + 1e3 * eye(size(c, 1));
            tc.verifyGreaterThanOrEqual(min(gap(:)), 1.98 * F.d_bolt);
            set = gbd.calc.bolt.designSets(own);
            out = gbd.calc.bolt.compute(withSet(gbd.calc.bolt.spec(), set(2)));
            tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')));
            own.params.prop_mass_kg = 80;
            tc.verifyEqual(gbd.cad.plan.propFlange(own.params, 75).state, 'unknown');   % no load given
            % the small flange of the HC-D4N-3 round a shaft of 100 mm: its bolts have no room
            own.params.D_prop_m = 2.362;
            [own.params.prop_mass_kg, own.params.prop_blades] = deal(61.7, 4);
            tc.verifyEqual(gbd.cad.plan.propFlange(own.params, 75).n, 8);
            F = gbd.cad.plan.propFlange(own.params, 100);
            tc.verifyEqual({F.state, isempty(F.holes)}, {'tight', true});
            tc.verifySubstring(F.text_en, 'do not fit round the shaft');
        end

        function testPublishedDowelsAreCheckedAgainstTheTorque(tc)
            % by hand: two dowels of 5/8 in on 130.175 mm under 1.375 x 5027.4 N m carry 53.1 kN
            % each, 268 MPa; the shaft steel allows 1100/sqrt(3)/1.5 = 423 MPa: 0.634 of it. Under 3
            % times the torque, the fault of the propeller control, they have 585 MPa and break at
            % 1240/sqrt(3) = 716 MPa: 0.818 of it, the worse of the two. The 13,675 N m of the M2 case
            % ask for 0.818 x 2 x 13675/5027.4 = 4.45 dowels, so for five of them
            F = gbd.cad.partPlan(designCase('M1', 'search')).layout.prop_flange;
            tc.verifyEqual([F.tau, F.tau_all], [585.4, 715.9], 'AbsTol', 0.1);
            tc.verifyEqual({F.worst, F.nose, F.class}, {'break', 75, '8.8'});
            tc.verifyEqual({F.state, F.dowels_needed}, {'known', 2});
            % The propeller of the example stands for a class, so the app takes a pattern that holds. The
            % flange of a real propeller stays, with the finding
            res = designCase('M2');
            in = res.R.in;
            P = gbd.cad.partPlan(res);
            tc.verifyEqual({P.layout.prop_flange.state, P.layout.prop_flange.given}, {'own', false});
            tc.verifySubstring(P.layout.prop_flange.text_en, 'a class of propellers');
            tc.verifyFalse(any(strcmp({P.findings.code}, 'prop_flange_weak')));
            [res.params.D_prop_m, res.params.prop_mass_kg, res.params.prop_blades] = deal(3.353, 76.2, 5);
            load = struct('T', in.K_over * in.T_prop, 'M', 3000, 'F', in.thrust, 'sy', in.shaft_sy, 'T0', in.T_prop, ...
                'su', in.shaft_su, 'holds', @(d) true);
            F = gbd.cad.plan.propFlange(res.params, 100, load);
            tc.verifyEqual({F.state, F.given, F.dowels, F.dowels_needed}, {'weak', true, 2, 5});
            tc.verifySize(F.holes, [12 3]);
            tc.verifySubstring(F.text_en, 'A pattern of the app does');    % B is as large as any published one
        end

        function testTheHubOfTheFirstCarrierIsAsLongAsItsSplineNeeds(tc)
            % by hand, a shaft of 48 mm with a bore of 28 mm under 4,000 N m at limit load: 48 >= 26 x
            % 1.75 gives the module 1.75 mm, 48/1.75 - 1 = 26 teeth and D = 45.5 mm. The force at
            % that diameter is 2 x 4e6/45.5 = 175,824 N. Three quarters of the 26 flanks of the
            % working height h_w carry it at 120 MPa: L = 175824/(0.75 x 26 x 120 h_w)
            S = gbd.cad.plan.plainSpline(4000, 48, 28, 1100);
            tc.verifyEqual([S.m, S.z], [1.75, 26]);
            g = gbd.calc.shafthub.spline(1.75, 26, 'flat', 0);
            tc.verifyEqual(S.L, ceil(175824.2 / (0.75 * 26 * 120 * g.h_w)));
            in = gbd.calc.defaults(gbd.calc.shafthub.spec());
            [in.joint, in.m_mm, in.z, in.dis_mm, in.T_Nm, in.Re_MPa] = deal('spline', 1.75, 26, 28, 4000, 1100);
            in.Ls_mm = S.L;
            C = gbd.calc.shafthub.compute(in).checks;
            tc.verifyTrue(all(strcmp({C(1:2).state}, 'pass')));
            tc.verifyEqual([S.p, S.p_all], [C(1).value, C(1).limit], 'RelTol', 1e-12);
            in.Ls_mm = S.L - 1;                                    % a millimetre less is too short
            C = gbd.calc.shafthub.compute(in).checks;
            tc.verifyFalse(all(strcmp({C(1:2).state}, 'pass')));
            % a hub that is long enough stays, a shorter one gets what it lacks and a record
            [more, r] = gbd.cad.plan.longerHub('carrier1', 4000, struct('d_o', 48, 'd_i', 28), 1100, S.L + 3);
            tc.verifyEqual({more, numel(r)}, {0, 0});
            [more, r] = gbd.cad.plan.longerHub('carrier1', 4000, struct('d_o', 48, 'd_i', 28), 1100, S.L - 5);
            tc.verifyEqual({more, r.id, r.part, r.to}, {5, 'hub_length', 'carrier1', S.L});
            tc.verifyGreaterThan(r.was, r.limit);
            tc.verifyLessThanOrEqual(r.is, r.limit);
            % in the plan of a design the joint passes its page, and the two parts share that length
            res = designCase('M2');
            P = gbd.cad.partPlan(res);
            for s = gbd.calc.shafthub.designSets(res)
                if ~contains(s.label_en, 'Planet carrier') || ~strcmp(s.values.joint, 'spline')
                    continue
                end
                v = gbd.calc.defaults(gbd.calc.shafthub.spec());
                for f = fieldnames(s.values)'
                    v.(f{1}) = s.values.(f{1});
                end
                C = gbd.calc.shafthub.compute(v).checks;
                tc.verifyTrue(all(strcmp({C.state}, 'pass')), s.label_en);
            end
            tc.verifyTrue(all(ismember({P.layout.sized.id}, {'hub_length', 'spline_length'})));
        end

        function testAThickShaftGetsAThinnerEndBehindThePublishedFlange(tc)
            % by hand: bolts of 9/16 in on 130.175 mm leave 130.175 - 2 x 14.2875 = 101.6 mm for the
            % shaft, so 101 mm in whole millimetres. A shaft whose end holds that gets it, one whose
            % end does not keeps its diameter and has no holes
            res = designCase('M1');
            [res.params.D_prop_m, res.params.prop_mass_kg] = deal(3.353, 76.2);    % that of the HC-E5B-5
            load = struct('T', 6912.7, 'M', 3000, 'F', 15000, 'sy', 1100, 'T0', 5027.4, 'su', 1240, 'holds', @(d) d >= 80);
            F = gbd.cad.plan.propFlange(res.params, 110, load);
            tc.verifyEqual({F.state, F.nose}, {'known', 101});
            tc.verifySize(F.holes, [12 3]);
            load.holds = @(d) false;
            F = gbd.cad.plan.propFlange(res.params, 110, load);
            tc.verifyEqual({F.state, F.nose, isempty(F.holes)}, {'tight', 110, true});
            tc.verifySubstring(F.text_en, 'A pattern of the app does');
            % the shaft itself: 110 mm to the end of the last shoulder, 101 mm from there to the flange
            st = struct('z0', {50, 200}, 'z1', {80, 230}, 'role', 'journal', 'D_brg', 180);
            spec = struct('d_o', 110, 'd_i', 66, 'stations', st, 'flange', struct('d', 175, 't', 20, 'z', 300, ...
                'holes', [65.0875 0 14.2875], 'dowels', zeros(0, 3), 'nose', 110));
            thick = gbd.cad.part.shaft('prop_shaft', spec);
            spec.flange.nose = 101;
            thin = gbd.cad.part.shaft('prop_shaft', spec);
            z = thin.surfaces(strcmp({thin.surfaces.type}, 'shoulder'));
            from = max([z.z0]) + (thin.params(strcmp({thin.params.name}, 'd_shoulder_1')).value - 110) / 2;
            % the fillets of 1 mm at both ends of that length stand on the smaller diameter too
            r = gbd.cad.rule('shoulder_fillet');
            tc.verifyEqual(thick.volume_mm3 - thin.volume_mm3, pi / 4 * (110^2 - 101^2) * (300 - from) + ...
                2 * (1 - pi / 4) * r^2 * pi * (110 - 101), 'RelTol', 1e-9);
            tc.verifyEqual(thin.params(strcmp({thin.params.name}, 'd_nose')).value, 101);
        end

        function testBoltsHoldTheJointOfTheHousing(tc, arch)
            % the page of the bolts, fed from the design, passes with thread, class and number of
            % the plan; one step weaker it does not. Flange and holes follow the bolts
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            tc.verifyFalse(any(strcmp({P.findings.code}, 'joint_weak')), arch);
            h = P.layout.hardware(1);
            sets = gbd.calc.bolt.designSets(res);
            in = withSet(gbd.calc.bolt.spec(), sets(1));
            tc.verifyEqual({in.thread, in.strength_class, in.nb}, {h.thread, ['c' strrep(h.class, '.', '_')], h.qty}, arch);
            tc.verifyTrue(all(strcmp({gbd.calc.bolt.compute(in).checks.state}, 'pass')), arch);
            d = sscanf(h.thread, 'M%d');
            if strcmp(h.class, '10.9')
                in.strength_class = 'c8_8';
                tc.verifyFalse(all(strcmp({gbd.calc.bolt.compute(in).checks.state}, 'pass')), arch);
            end
            for p = P.parts(strcmp({P.parts.kind}, 'housing'))
                value = @(name) p.params(strcmp({p.params.name}, name)).value;
                tc.verifyEqual([value('flange_w'), value('n_bolts')], [3 * d, h.qty], 'AbsTol', 1e-9, p.id);
            end
            % they are chosen before the housing is drawn, for the holes it then has
            rear = P.parts(strcmp({P.parts.id}, 'housing_rear'));
            holes = rear.features(strcmp({rear.features.name}, 'FlangeHoles')).args.circles;
            tc.verifyEqual(gbd.cad.plan.jointHoles(P.layout.cast, struct('thread', h.thread, 'class', h.class)), holes(:, 1:2), arch);
        end

        function testAPlanForWeighingHasTheSameMass(tc, arch)
            % it stops before the names, the findings and the exploded view
            res = designCase(arch);
            [P, W] = deal(gbd.cad.partPlan(res), gbd.cad.partPlan(res, struct('weigh', true)));
            tc.verifyEqual(gbd.cad.designMass(res, W).drawn, gbd.cad.designMass(res, P).drawn);
            tc.verifyEqual({W.parts.id}, {P.parts.id});
            tc.verifyFalse(isfield(W, 'findings'));
        end

        function testPinsBoltsAndRingsGoInAlongTheirAxis(tc, arch)
            % what a drawing does not show: each of them pushed along its axis from where the hand
            % holds it to its place, against every part that is there by then
            P = gbd.cad.partPlan(designCase(arch));
            c = P.layout.cast;
            ids = {P.parts.id};
            of = @(id) P.parts(strcmp(ids, id));
            housing = P.parts(strcmp({P.parts.kind}, 'housing'));
            on = P.layout.seats;
            for w = c.walls(~cellfun(@isempty, {c.walls.hold}))
                h = w.hold;
                half = of(['housing_' w.part]);
                ring = P.parts(strcmp({P.parts.kind}, 'ring') & ismember(ids, {on(strcmp({on.on}, half.id)).part}));
                tc.assertNumElements(ring, 1);
                if strcmp(w.part, 'rear')                       % open towards the joint
                    way = [w.seats(5), c.joint(1)];
                    snap = [h.groove_z(1), c.joint(1)];
                else
                    way = [c.joint(end), w.seats(5) + w.seats(4)];
                    snap = [c.joint(end), h.groove_z(2)];
                end
                tc.verifyGreaterThan(h.shoulder, 0.85, half.id);
                s = rotate(cadSection(ring, ring.gear.b / 2), ring.instances.phase);
                tc.verifyEqual(cutAlong(half, s, way), 0, 'AbsTol', 1e-6, [arch ': the ring gear']);
                pins = polyshape();
                for a = h.at
                    pins = union(pins, round_(h.d - 1e-3, w.seats(3) / 2 * [cosd(a), sind(a)]));
                end
                tc.verifyEqual(cutAlong(half, pins, way), 0, 'AbsTol', 1e-6, [arch ': the pins of the ring gear']);
                tc.verifyLessThan(area(intersect(pins, s)), 1e-3 * area(pins), [arch ': the pins in the ring']);
                % the snap ring, pressed together until it passes the bore ahead of its groove, has
                % to clear the pins' ends and spring out behind the shoulder
                tight = subtract(round_(w.seats(3) - 1e-3, [0 0]), round_(h.snap_d_i - 4, [0 0]));
                tc.verifyEqual(cutAlong(half, tight, snap), 0, 'AbsTol', 1e-6, [arch ': the snap ring']);
                tc.verifyGreaterThan(h.groove_d, w.seats(3));
                tc.verifyLessThan(h.snap_d_i, w.seats(3) - h.d);
            end

            % the bolts of the joint with washers on both sides, the dowels between the halves
            flange = arrayfun(@(p) p.features(strcmp({p.features.name}, 'Flange')).args, housing);
            faces = [min([flange.z0]), max([flange.z1])];
            ends = [c.zones(1, 1) - 60, c.zones(end, 2) + 60];
            bolts = housing(1).features(strcmp({housing(1).features.name}, 'FlangeHoles')).args.circles;
            dowels = housing(1).features(strcmp({housing(1).features.name}, 'DowelHoles')).args.circles;
            % the washers of M6 to M12 (ISO 7089) are twice as wide as the bolt
            [shank, washer] = deal(polyshape());
            d = sscanf(P.layout.hardware(1).thread, 'M%d');
            tc.verifyGreaterThan(bolts(1, 3), d);
            for q = bolts.'
                shank = union(shank, round_(d, q(1:2).'));
                washer = union(washer, round_(2 * d, q(1:2).'));
            end
            pin = union(round_(dowels(1, 3) - 1e-3, dowels(1, 1:2)), round_(dowels(2, 3) - 1e-3, dowels(2, 1:2)));
            for p = housing
                tc.verifyEqual(cutAlong(p, shank, faces), 0, 'AbsTol', 1e-6, [arch ': bolts in ' p.id]);
                tc.verifyEqual(cutAlong(p, washer, [ends(1), faces(1)]), 0, 'AbsTol', 1e-6, [arch ': bolt heads beside ' p.id]);
                tc.verifyEqual(cutAlong(p, washer, [faces(2), ends(2)]), 0, 'AbsTol', 1e-6, [arch ': nuts beside ' p.id]);
                tc.verifyEqual(cutAlong(p, pin, faces), 0, 'AbsTol', 1e-6, [arch ': dowels in ' p.id]);
            end

            % the bolts of the propeller stand behind the flange before they go in, 1 diameter for
            % the head, 1.5 wide, and 1.5 for the thread
            F = P.layout.prop_flange;
            tc.assertNotEmpty(F.holes, arch);
            shaft = of('prop_shaft');
            face = shaft.instances.t(3) + shaft.features(strcmp({shaft.features.name}, 'PropellerHoles')).args.z0;
            from = face - F.t - 2.5 * F.d_bolt;
            tc.verifyGreaterThan(from, c.zones(end, 2), arch);
            [prop, head] = deal(polyshape());
            for q = F.holes.'
                prop = union(prop, round_(q(3) - 1e-3, q(1:2).'));
                head = union(head, round_(1.5 * q(3), q(1:2).'));
            end
            tc.verifyEqual(cutAlong(shaft, prop, [from, face + F.t]), 0, 'AbsTol', 1e-6, [arch ': the bolts of the propeller']);
            tc.verifyEqual(cutAlong(shaft, head, [from, face]), 0, 'AbsTol', 1e-6, [arch ': the heads of its bolts']);

            % the pins of the planets, through both plates of their carrier; where its hub does not
            % fit between them, which the plan says as a finding, they go in at the other plate
            for q = P.parts(startsWith(ids, 'planet_pin'))
                carrier = of(on(strcmp({on.part}, q.id)).on);
                d = q.params(strcmp({q.params.name}, 'd')).value;
                all = polyshape();
                for i = q.instances
                    all = union(all, round_(d - 1e-3, i.t(1:2)));
                end
                z = carrier.instances.t(3);
                way = z + [-1 1] * 500;
                if any(strcmp({carrier.findings.code}, 'carrier_hub_over_pins'))
                    way(2) = z + q.params(strcmp({q.params.name}, 'L')).value;
                end
                tc.verifyEqual(cutAlong(carrier, all, way), 0, 'AbsTol', 1e-6, [arch ': ' q.id]);
            end
        end

        function testCrownOfThePlanets(tc)
            % the planet that drives the propeller carries the crown in mm; without one the plan
            % says where to compute it; no planets, no crown
            for arch = {'M1', 'M2', 'M4'}
                res = designCase(arch{1});
                P = gbd.cad.partPlan(res);
                tc.verifyEqual({P.layout.crown.state, isempty(P.layout.crown.um)}, {'open', true}, arch{1});
                tc.verifyEqual(nnz(strcmp({P.findings.code}, 'planet_crown_open')), 1, arch{1});
                Q = gbd.cad.partPlan(res, struct('crown', 11));
                tc.verifyFalse(any(strcmp({Q.findings.code}, 'planet_crown_open')), arch{1});
                C = Q.layout.crown;
                tc.verifyEqual({C.state, C.um}, {'known', 11}, arch{1});
                tc.verifySubstring(C.text_en, '11');
                p = Q.parts(strcmp({Q.parts.id}, C.part));
                row = p.params(strcmp({p.params.name}, 'lead_crown'));
                tc.verifyEqual({p.gear.crown, row.value, row.unit}, {0.011, 0.011, 'mm'}, arch{1});
                tc.verifyEqual(sum(arrayfun(@(q) isstruct(q.gear) && isfield(q.gear, 'crown'), Q.parts)), 1, arch{1});
                tc.verifyEqual(p.volume_mm3, P.parts(strcmp({P.parts.id}, C.part)).volume_mm3);
            end
            tc.verifyEqual(C.part, 'planet');
            tc.verifyEqual(gbd.cad.partPlan(designCase('M2'), struct('crown', 5)).layout.crown.part, 'planet2');
            P = gbd.cad.partPlan(designCase('M0'));
            tc.verifyEqual(P.layout.crown.state, 'none');
            tc.verifyFalse(any(strcmp({P.findings.code}, 'planet_crown_open')));
        end

        % ---- the ribs that tie a nose to its wall
        function testRibVolumeByHand(tc)
            % a rib 6 mm thick from the radius r at the wall down to the nose of the radius R over
            % 200 mm: 6 x (r + R) / 2 x 200 mm³ less what the nose fills of it, 200 x (R² asin(3/R)
            % + 3 sqrt(R² - 3²)); CATIA V5 R19 gave the same volume for three of them on a full
            % nose of 77 mm, 137 mm at the wall, to 1e-11 (22 December 2026)
            c = gbd.cad.partPlan(designCase('M4')).layout.cast;
            R = c.zones(2, 3) / 2;
            under = 200 * (R^2 * asin(3 / R) + 3 * sqrt(R^2 - 9));
            c.walls = rmfield(c.walls, 'holds');           % no pad of a ring, which would swallow their ends
            c.ribs = [];
            bare = gbd.cad.plan.housingParts(c);
            c.ribs = struct('n', 6, 't', 6, 'L', 200);
            ribbed = gbd.cad.plan.housingParts(c);
            tc.verifyEqual(ribbed(1).volume_mm3, bare(1).volume_mm3);
            Q = gbd.cad.plan.ribs(c);
            tc.verifyEqual({Q.part}, repmat({'front'}, 1, 6));
            r = Q(1).args.r;
            tc.verifyEqual(r([1 3]), [R - 2.5, R], 'AbsTol', 1e-9);
            % the corners 3 mm beside the middle line lie half a wall inside the shell
            tc.verifyEqual(r(2), sqrt((c.circles(3) / 2)^2 - 9) - 2.5, 'AbsTol', 1e-9);
            one = 6 * (r(2) + R) / 2 * 200 - under;
            tc.verifyEqual(ribbed(2).volume_mm3 - bare(2).volume_mm3, 6 * one, 'RelTol', 1e-9);
            % the planned feature is what a CAD system cuts and joins: its section halfway
            f = ribbed(2).features(strcmp({ribbed(2).features.name}, 'Rib_1'));
            tc.verifyEqual(f.type, 'Pad');
            path = gbd.cad.part.gussetAt(f.args, mean(f.args.z));
            tc.verifyEqual(gbd.cad.profileArea(path), 6 * ((r(2) + R) / 2 - (R - 2.5)), 'RelTol', 1e-12);
            tc.verifyEmpty(gbd.cad.part.gussetAt(f.args, f.args.z1 + 1));
        end

        function testRibsKeepClearAndMirrored(tc, arch)
            % the ribs stand evenly round each nose with a mirror image about the plane of the
            % axes; none reaches out of the shell or over the hole of another bearing
            P = gbd.cad.partPlan(designCase(arch));
            c = P.layout.cast;
            R = gbd.cad.plan.ribs(c);
            tc.assertNotEmpty(R);
            noses = nnz(~isnan(c.zones(:, 3)));
            tc.verifyLessThanOrEqual(numel(R), noses * gbd.cad.rule('rib_n'));
            tc.verifyGreaterThanOrEqual(numel(R), noses * gbd.cad.rule('rib_n') / 2);
            [~, A] = gbd.cad.hullOutline(c.circles);
            for k = 1:numel(R)
                a = R(k).args;
                u = [cosd(a.angle), sind(a.angle)];
                corners = a.r(2) * u + [-1; 1] * a.t / 2 * [-u(2), u(1)];
                [~, B] = gbd.cad.hullOutline([c.circles; corners, [1e-3; 1e-3]]);
                tc.verifyEqual(B, A, 'RelTol', 1e-9, sprintf('%s: a rib out of the shell', arch));
                twin = arrayfun(@(q) strcmp(q.part, R(k).part) && abs(mod(q.args.angle + a.angle - 180 + 180, 360) - 180) < 1e-6 ...
                    && abs(q.args.r(2) - a.r(2)) < 1e-6, R);
                tc.verifyTrue(any(twin), sprintf('%s: no twin of the rib at %g', arch, a.angle));
                for w = c.walls(strcmp({c.walls.part}, R(k).part))
                    for q = [w.seats(:, 1:3); w.passes].'
                        far = norm(q(1:2));
                        if far > 1 && abs(w.z - a.z(1)) < 1 + gbd.cad.rule('housing_wall')
                            along = min(max(u * q(1:2), 0), a.r(2));
                            tc.verifyGreaterThan(norm(along * u.' - q(1:2)), q(3) / 2 + a.t / 2, arch);
                        end
                    end
                end
            end
            housing = P.parts(strcmp({P.parts.kind}, 'housing'));
            names = arrayfun(@(p) nnz(startsWith({p.features.name}, 'Rib_')), housing);
            tc.verifyEqual(sum(names), numel(R));
            % none without a rule for them
            c.ribs = [];
            tc.verifyEmpty(gbd.cad.plan.ribs(c));
        end

        % ---- the coupling between the carrier and the propeller shaft
        function testCouplingOfTheStudyByHand(tc)
            % 5027.4 N m on the shaft of 75/45 mm. Module 2.5: z = 75/2.5 - 1 = 29, D = 72.5
            % mm. Springer (15.86): p L = 2000 T/(D z m 0.75) = 2550.6 N/mm, so 120 MPa ask for
            % 21.3 mm, 22 whole ones; the hub 10 mm ahead of the plate of 14 mm gives 24. The
            % crown at 0.001 rad: R = 0.25 x 24/sin(0.001) = 6000 mm, its ends 24²/(8 R) = 12 um
            % lower, jamming at twice the angle.
            res = designCase('M1', 'search');
            P = gbd.cad.partPlan(res);
            K = P.layout.coupling;
            tc.verifyEqual({K.type, K.part, K.m, K.z, K.D, K.L}, {'coupling', 'coupling', 2.5, 29, 72.5, 30});
            tc.verifyEqual(K.p, 2000 * 1.375 * res.R.in.T_prop / (72.5 * 29 * 2.5 * 0.75) / 30, 'RelTol', 1e-12);
            tc.verifyEqual(K.p, 116.9, 'AbsTol', 0.1);
            tc.verifyEqual([K.p_all, K.T, K.T_over / K.T], [120, res.R.in.T_prop, 1.375]);
            tc.verifyEqual([K.crown_R, K.crown_drop], [7500, 0.015], 'AbsTol', 1e-2);
            tc.verifyEqual([K.angle_max, K.angle_jam], [0.001, 0.002], 'AbsTol', 1e-12);
            tc.verifyTrue(K.ok);
            % the length is that of the pressure at the short-time torque; at the rated torque the
            % hub would have set it
            tc.verifyEqual(gbd.cad.plan.crownedSpline(75, 45, res.R.in.T_prop, 1.375).L, 30);
            tc.verifyEqual(gbd.cad.plan.crownedSpline(75, 45, res.R.in.T_prop, 1).L, 22);
            % along the axis, from the inside of the carrier's plate: a mouth 9.375 mm thick, 2 mm
            % of play and the two rows of teeth of 30 mm
            tc.verifyEqual([K.arm, K.shaft - K.z0, K.from - K.z0], [43.375, 43.375, 73.375, 75.375], 'AbsTol', 1e-9);
            % the part: a tube 75/45 of 30 + 2 mm less its chamfer, the bottom of the mouth, the
            % mouth 93.75/75 of 2 + 30 mm; the fillet at the mouth adds under 0.1 %
            p = P.parts(strcmp({P.parts.id}, 'coupling'));
            V = pi / 4 * ((75^2 - 45^2) * 32 + (93.75^2 - 45^2) * 9.375 + (93.75^2 - 75^2) * 32);
            tc.verifyEqual(p.volume_mm3, V, 'RelTol', 2e-3);
            tc.verifyEqual(p.instances.t, [0 0 K.z0], 'AbsTol', 1e-9);
            tc.verifyEqual({p.kind, p.make_buy, p.name_tr}, {'shaft', 'make', 'Bombeli kamalı kaplin'});
        end

        function testShaftIsJoinedSoThatItCanTilt(tc, arch)
            % M1, M2, M4: the carrier sits on the coupling, the coupling on the propeller shaft,
            % nothing else joins the two; every spline carries its torque with the calculator's
            % own checks. M3: the output gear on a crowned spline as wide as its teeth. M0: why not
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            K = P.layout.coupling;
            on = P.layout.seats;
            sitsOn = @(id) on(strcmp({on.part}, id)).on;
            T = P.layout.coupling;
            tc.verifyNotEmpty(T.text_tr);
            tc.verifyNotEmpty(T.text_en);
            switch arch
                case 'M0'
                    tc.verifyEqual(K.type, 'none');
                    tc.verifySubstring(K.text_en, 'would tip the gear over');
                    return
                case 'M3'
                    tc.verifyEqual({K.type, K.part, sitsOn('gear')}, {'gear', 'gear', 'prop_shaft'});
                    shaft = P.parts(strcmp({P.parts.id}, 'prop_shaft'));
                    teeth = shaft.surfaces(strcmp({shaft.surfaces.type}, 'spline_seat'));
                    tc.verifyEqual([teeth.z1 - teeth.z0, K.L], res.R.best.s2.b * [1 1], 'AbsTol', 1e-9);
                otherwise
                    tag = P.parts(find(strcmp({P.parts.kind}, 'carrier'), 1, 'last')).id;
                    tc.verifyEqual({K.type, sitsOn(tag), sitsOn('coupling')}, {'coupling', 'coupling', 'prop_shaft'});
                    p = P.parts(strcmp({P.parts.id}, 'coupling'));
                    c = P.parts(strcmp({P.parts.id}, tag));
                    shaft = P.parts(strcmp({P.parts.id}, 'prop_shaft'));
                    tc.verifyEqual(shaft.instances.t(3), K.shaft(1), 'AbsTol', 1e-9);
                    hub = c.surfaces(strcmp({c.surfaces.id}, 'hub'));
                    male = p.surfaces(strcmp({p.surfaces.id}, 'spline_1'));
                    tc.verifyEqual([hub.z0, hub.z1] + c.instances.t(3), [male.z0, male.z1] + p.instances.t(3), 'AbsTol', 1e-9);
                    % the two joints stand apart, or the shaft could not move sideways
                    tc.verifyGreaterThan(K.z_shaft - K.z_carrier, K.L);
                    tc.verifyGreaterThanOrEqual(hub.z1 - hub.z0, c.params(strcmp({c.params.name}, 'plate_t')).value + 10 - 1e-9);
            end
            in = gbd.calc.defaults(gbd.calc.shafthub.spec());
            [in.joint, in.m_mm, in.z, in.Ls_mm, in.dis_mm, in.T_Nm] = deal('spline', K.m, K.z, K.L, K.d_i, res.R.in.T_prop);
            tc.verifyEqual(gbd.calc.shafthub.compute(in).headline.state, 'pass');
            tc.verifyLessThanOrEqual(K.p, 120);
            tc.verifyTrue(K.ok);
        end

        function testEveryShaftReachesWhatItCarries(tc, arch)
            % the bore of a gear, a hub or a bearing lies on the shaft over its whole length,
            % and the shaft has its diameter there
            P = gbd.cad.partPlan(designCase(arch));
            ids = {P.parts.id};
            shafts = ids(ismember({P.parts.kind}, 'shaft') | ismember(ids, {'pinion', 'idler_pinion'}));
            seen = 0;
            for s = P.layout.seats
                if ~ismember(s.on, shafts)
                    continue
                end
                p = P.parts(strcmp(ids, s.part));
                shaft = P.parts(strcmp(ids, s.on));
                [d, z] = boreOf(p);
                for q = p.instances
                    at = vertcat(shaft.instances.t);       % the shaft on the axis of the part
                    k = find(abs(at(:, 1) - q.t(1)) < 1e-9 & abs(at(:, 2) - q.t(2)) < 1e-9);
                    tc.assertNumElements(k, 1, p.id);
                    r = cadSection(shaft, mean(z) + q.t(3) - at(k, 3));
                    [bx, ~] = boundingbox(r);
                    tc.verifyEqual(diff(bx), d, 'AbsTol', 1e-9, [p.id ' on ' s.on]);
                    ends = at(k, 3) + profileEnds(shaft);
                    tc.verifyGreaterThanOrEqual(z(1) + q.t(3), ends(1) - 1e-9, p.id);
                    if ~startsWith(p.id, 'carrier')        % its shaft ends short of the sun
                        tc.verifyLessThanOrEqual(z(2) + q.t(3), ends(2) + 1e-9, p.id);
                    end
                    seen = seen + 1;
                end
            end
            tc.verifyGreaterThanOrEqual(seen, 4);
            % the sun is driven, the pinion shaft and the shaft of a sun come out of the housing
            first = P.parts(find(ismember(ids, {'pinion', 'quill', 'sun'}), 1));    % a sun may be cut on its shaft
            tc.verifyLessThan(first.instances.t(3), -20);
            % the flange stands in front of the housing
            f = P.parts(strcmp(ids, 'prop_shaft'));
            face = f.surfaces(strcmp({f.surfaces.type}, 'flange_face'));
            ahead = face.z0 + f.instances.t(3) - P.layout.walls(end).z - P.layout.prop_flange.gap - P.layout.prop_flange.t;
            collar = f.params(strncmp({f.params.name}, 'd_shoulder_', 11)).value / 2 - f.params(strcmp({f.params.name}, 'd_o')).value / 2;
            % the ring that holds the liner and the heads of its screws lie in between
            h = P.layout.liners(strcmp({P.layout.liners.part}, 'liner_prop_out')).hold;
            beside = h.ring.t + h.screw.head;
            clear = gbd.cad.rule('running_clearance');
            steps = [beside, max(0, beside + clear - P.layout.prop_flange.gap)] + [0; collar];
            tc.verifyLessThan(min(abs(ahead - steps(:))), 1e-9);
            tc.verifyGreaterThanOrEqual(ahead + P.layout.prop_flange.gap, beside + clear - 1e-9);
        end

        function testShaftsSitOnTheHalfWithTheirBearings(tc, arch)
            % every bearing lies in a seat of one part of the housing; a shaft sits on the half
            % with its QJ
            P = gbd.cad.partPlan(designCase(arch));
            ids = {P.parts.id};
            on = P.layout.seats;
            parts = P.parts(strcmp({P.parts.kind}, 'housing'));
            for b = P.parts(startsWith(ids, 'brg_'))
                for q = b.instances
                    mid = q.t(3) + b.bearing.B / 2;
                    in = arrayfun(@(h) any(arrayfun(@(s) strcmp(s.type, 'bearing_seat_housing') ...
                        && norm(s.center - q.t(1:2)) < 1e-9 && s.z0 < mid && s.z1 > mid, h.surfaces)), parts);
                    tc.assertEqual(nnz(in), 1, q.name);
                    if endsWith(b.id, '_qj')
                        shaft = on(strcmp(ids, b.id)).on;
                        tc.verifyEqual(on(strcmp(ids, shaft)).on, parts(in).id, shaft);
                    end
                end
            end
            tc.verifyEqual(on(strcmp(ids, 'prop_shaft')).on, 'housing_front');
        end

        function testPartsDoNotRunIntoEachOther(tc, arch)
            C = cadClashes(gbd.cad.partPlan(designCase(arch)));
            tc.verifyEmpty(C, clashText(C));
            % the check itself sees a clash: the first planet moved by half a millimetre
            if strcmp(arch, 'M4')
                P = gbd.cad.partPlan(designCase(arch));
                k = strcmp({P.parts.id}, 'planet');
                P.parts(k).instances(1).t(1) = P.parts(k).instances(1).t(1) + 0.5;
                C = cadClashes(P);
                tc.verifyTrue(all(ismember({'planet.1'}, [{C.a}, {C.b}])));
                tc.verifyTrue(any(ismember({'sun.1', 'ring.1', 'planet_pin.1', 'planet_rollers.1'}, [{C.a}, {C.b}])));
            end
        end

        function testNoClashInTheReducersOfTheLibrary(tc)
            % the design cases have their own sizes: the reducers of real engines too. In that of
            % the T56 the corner of a collar once stood in the edge of the gear's bore
            for engine = {'t56_a1', 'ct7_9', 'pt6a_1971'}
                res = gbd.run(gbd.accept.inputsOf(engine{1}));
                tc.assertTrue(res.ok, engine{1});
                C = cadClashes(gbd.cad.partPlan(res));
                tc.verifyEmpty(C, [engine{1} ': ' clashText(C)]);
            end
        end

        function testPlanetsRunClearOfTheCarrier(tc)
            % 1 mm between each face of a planet and the plate beside it, the pins flush with
            % the plates; the length of the housing and the mass model stay the design's
            for code = {'M1', 'M2', 'M4'}
                res = designCase(code{1});
                P = gbd.cad.partPlan(res);
                for c = P.parts(strcmp({P.parts.kind}, 'carrier'))
                    tag = c.id(8:end);
                    planet = P.parts(strcmp({P.parts.id}, ['planet' tag]));
                    pin = P.parts(strcmp({P.parts.id}, ['planet_pin' tag]));
                    face = @(id) c.surfaces(strcmp({c.surfaces.id}, id)).z0 + c.instances.t(3);
                    z = planet.instances(1).t(3) + [0, planet.gear.b];
                    tc.verifyEqual([z(1) - face('plate_a'), face('plate_b') - z(2)], [1 1], 'AbsTol', 1e-9, c.id);
                    ends = pin.instances(1).t(3) + profileEnds(pin);
                    tc.verifyEqual(ends, [c.instances.t(3), face('face_b')], 'AbsTol', 1e-9, pin.id);
                    seat = pin.surfaces(strcmp({pin.surfaces.id}, 'race'));
                    tc.verifyEqual(pin.instances(1).t(3) + [seat.z0, seat.z1], ...
                        [face('plate_a'), face('plate_b')], 'AbsTol', 1e-9, pin.id);
                end
                tc.verifyEqual(P.layout.housing.estimate_mm, res.R.best.env.L_g);
            end
        end

        function testRingCutClearOfThePlanets(tc)
            % the ring of the plan is the one of the calculator's page, and its teeth pass the
            % sweep; those of a stage that cannot be assembled do not
            res = designCase('M4');
            P = gbd.cad.partPlan(res);
            ring = P.parts(strcmp({P.parts.id}, 'ring'));
            v = gbd.calc.planetary.designSets(res).values;
            v.dar_mm = [];
            in = gbd.calc.defaults(gbd.calc.planetary.spec());
            for f = fieldnames(v)'
                in.(f{1}) = v.(f{1});
            end
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(ring.gear.da, out.rows(strcmp({out.rows.id}, 'd_ar')).value, 'AbsTol', 1e-12);
            s = res.R.best.s;
            tc.verifyGreaterThan(ring.gear.da, s.dr - 2 * s.m);
            tc.verifyFalse(any(strcmp({P.findings.code}, 'mesh_overlap')));
            four = res;
            four.R.best.t.N = 4;
            F = gbd.cad.partPlan(four).findings;
            tc.verifySubstring(F(strcmp({F.code}, 'mesh_overlap')).msg_en, 'Ring gear: the teeth run into each other');
            % the posts of the carrier keep clear of the ring as it is cut
            post = P.parts(strcmp({P.parts.id}, 'carrier')).features(3).args.outline;
            r = max(arrayfun(@(e) max(hypot(e.p(:, 1), e.p(:, 2))), post));
            tc.verifyLessThanOrEqual(r, ring.gear.da / 2 - gbd.cad.rule('running_clearance') + 1e-9);
        end

        function testEverySourceLeadsToAValue(tc, arch)
            % 'L.<field>' and 'in.<field>' name fields of the run, 'rule:<id>' a rule; a
            % parameter with one plain source has its value
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            rules = gbd.cad.rule();
            for p = P.parts
                for q = p.params
                    for one = strsplit(q.source, ', ')
                        s = one{1};
                        at = [p.id ' ' q.name ': ' s];
                        if startsWith(s, 'L.')
                            v = fieldOf(res.R.best, s(3:end));
                            tc.verifyNotEmpty(v, at);
                            if strcmp(s, q.source) && ~contains(at, 'outline_d')
                                if strcmp(q.name, 'beta')
                                    v = rad2deg(v);
                                end
                                tc.verifyEqual(q.value, v, 'RelTol', 1e-12, at);
                            end
                        elseif startsWith(s, 'in.')
                            tc.verifyEqual(q.value, fieldOf(res.R.in, s(4:end)), at);
                        elseif startsWith(s, 'rule:')
                            tc.verifyTrue(any(rules.id == s(6:end)), at);
                        else
                            tc.verifyTrue(strcmp(s, 'layout') || startsWith(s, 'calc:'), at);
                        end
                    end
                end
            end
        end

        % ---- bearings
        function testBearingsRepresentativeWithoutSelection(tc, arch)
            P = gbd.cad.partPlan(designCase(arch));
            brg = P.parts(strcmp({P.parts.kind}, 'bearing'));
            tc.verifyTrue(all([brg.representative]));
            tc.verifyTrue(all(endsWith({brg.name_tr}, '(temsili)')));
            tc.verifyEqual(nnz(strcmp({P.findings.code}, 'brg_representative')), 1);
            % the sizes of the mass model
            q = P.parts(strcmp({P.parts.id}, 'brg_prop_qj')).bearing;
            d = designCase(arch).R.best.prop.sh.d_o;
            tc.verifyEqual([q.d, q.D, q.B], [d, 1.6 * d + 20, 0.22 * (1.6 * d + 20) * 1.2], 'RelTol', 1e-12);
        end

        function testSelectedBearingUsedForItsPosition(tc)
            res = designCase('M1', 'search');
            sel = selection('prop_roller_in', 75);
            P = gbd.cad.partPlan(res, struct('bearings', sel));
            ids = {P.parts.id};
            p = P.parts(strcmp(ids, 'brg_prop_roller_in'));
            tc.verifyEqual([p.bearing.d, p.bearing.D, p.bearing.B], [sel.d, sel.D, sel.B]);
            tc.verifyEqual({p.bearing.position, p.bearing.source, p.bearing.designation, p.bearing.catalog_ref}, ...
                {'prop_roller_in', 'catalog', sel.designation, sel.catalog_ref});
            tc.verifyFalse(p.representative);
            tc.verifyEqual(p.name_tr, ['Pervane mili makaralı rulmanı, iç ' sel.designation]);
            tc.verifyEqual(p.name_en, ['Propeller shaft roller bearing, inner ' sel.designation]);
            tc.verifyEqual(p.qty, 1);
            tc.verifyEmpty(p.findings);
            out = P.parts(strcmp(ids, 'brg_prop_roller_out'));
            tc.verifyEqual(out.name_tr, 'Pervane mili makaralı rulmanı, dış (temsili)');
            others = P.parts(startsWith(ids, 'brg_') & ~strcmp(ids, p.id));
            tc.verifyTrue(all([others.representative]));
            tc.verifyTrue(any(strcmp({P.findings.code}, 'brg_representative')));
            tc.verifyEqual(P.mass.model_kg, gbd.cad.partPlan(res).mass.model_kg);
            % its seats in the liner and on the shaft have its sizes
            seat = P.parts(strcmp(ids, 'liner_prop_in')).surfaces;
            tc.verifyTrue(any(strcmp({seat.type}, 'bearing_seat_housing') & abs([seat.d] - sel.D) < 1e-9 ...
                & abs([seat.z1] - [seat.z0] - sel.B) < 1e-9));
            tc.verifyEmpty(cadClashes(P));
            % both rollers selected alike are one part again
            both = gbd.cad.partPlan(res, struct('bearings', selection('prop_roller', 75)));
            q = both.parts(strcmp({both.parts.id}, 'brg_prop_roller'));
            tc.verifyEqual({q.qty, q.representative, q.bearing.D}, {2, false, sel.D});
        end

        function testSelectedBearingBoreMismatchIsAFinding(tc)
            sel = selection('pinion_roller', 50);
            P = gbd.cad.partPlan(designCase('M1', 'search'), struct('bearings', sel));
            p = P.parts(strcmp({P.parts.id}, 'brg_pinion_roller'));
            tc.verifyEqual({p.findings.code}, {'brg_bore_mismatch'});
            tc.verifySubstring(p.findings.msg_tr, '50 mm');
            tc.verifySubstring(p.findings.msg_tr, '40 mm');
            tc.verifySubstring(p.findings.msg_en, sel.designation);
            tc.verifyEqual([p.bearing.d, p.bearing.D], [50, sel.D]);
            % a bearing no larger than the shaft still gives a plan
            sel.D = 38;
            sel.d = 20;
            P = gbd.cad.partPlan(designCase('M1', 'search'), struct('bearings', sel));
            tc.verifyEqual(P.parts(strcmp({P.parts.id}, 'brg_pinion_roller')).bearing.D, 38);
            % a selection for no bearing of the design
            sel.position = 'idler_qj';
            P = gbd.cad.partPlan(designCase('M1', 'search'), struct('bearings', sel));
            F = P.findings(strcmp({P.findings.code}, 'brg_unknown_position'));
            tc.verifySubstring(F.msg_en, sel.designation);
            tc.verifyTrue(all([P.parts(startsWith({P.parts.id}, 'brg_')).representative]));
        end

        function testSelectionFromTheCalculator(tc)
            % the calculator run on every bearing of the study: each selection finds its place
            res = designCase('M1', 'search');
            sets = gbd.calc.bearing.designSets(res);
            positions = {'pinion_roller', 'pinion_qj', 'mid_roller', 'mid_qj', 'prop_qj', ...
                'prop_roller_out', 'prop_roller_in'};
            all = gbd.cad.bearingSelections([], [], res);
            for k = 1:numel(sets)
                in = gbd.calc.defaults(gbd.calc.bearing.spec());
                for f = fieldnames(sets(k).values)'
                    in.(f{1}) = sets(k).values.(f{1});
                end
                out = gbd.calc.bearing.compute(in);
                B = gbd.cad.bearingSelections(in, out, res);
                fits = ~isempty(out.pick.designation);
                tc.verifyEqual(numel(B), double(fits), positions{k});
                if fits
                    tc.verifyEqual(B.position, positions{k});
                    tc.verifySubstring(out.headline.label_tr, B.designation);
                    tc.verifyEqual(B.d, in.d_mm);
                    file = 'bearings.csv';
                    if strcmp(out.pick.result, 'order')
                        file = 'bearings_aero.csv';
                    end
                    tc.verifySubstring(B.catalog_ref, ['data/' file ', https://']);
                    all = [all, B]; %#ok<AGROW>
                    % without the design, or on another duty, it belongs nowhere
                    tc.verifyEqual(gbd.cad.bearingSelections(in, out).position, '');
                    in.n_rpm = in.n_rpm + 1;
                    tc.verifyEqual(gbd.cad.bearingSelections(in, out, res).position, '');
                end
            end
            tc.assertNumElements(all, 7, 'the study has a bearing for each position');
            P = gbd.cad.partPlan(res, struct('bearings', all));
            % those of the input shaft are not on the shelf: the plan and the parts list say so
            order = @(id) P.parts(strcmp({P.parts.id}, id)).bearing.order;
            tc.verifyEqual({order('brg_pinion_roller'), order('brg_pinion_qj'), order('brg_mid_roller')}, ...
                {'brass', 'brass', ''});
            F = @(code) P.findings(strcmp({P.findings.code}, code));
            tc.verifySubstring(F('brg_order').msg_tr, 'RUB 308');
            tc.verifySubstring(F('brg_ask').msg_en, all(strcmp({all.position}, 'pinion_qj')).designation);
            tc.verifyEmpty(F('brg_fast'));
            for lang = {'tr', 'en'}
                list = gbd.cad.bom(P, [], lang{1});
                cage = gbd.ui.str('bearing_cage_brass', lang{1});
                of = @(id) char(list.source(list.id == id));
                tc.verifySubstring(of('brg_pinion_roller'), cage);
                tc.verifySubstring(of('brg_pinion_qj'), cage);
                tc.verifyFalse(contains(of('brg_mid_roller'), cage));
            end
            tc.verifyFalse(any(strcmp({P.findings.code}, 'brg_unknown_position')));
            tc.verifyEmpty([P.parts(startsWith({P.parts.id}, 'brg_')).findings]);
            tc.verifyEmpty(cadClashes(P));
        end

        function testBearingSelectionsWithoutAResult(tc)
            tc.verifyEmpty(gbd.cad.bearingSelections([], []));
            tc.verifyEmpty(gbd.cad.bearingSelections(struct('a', 1), struct('b', 2)));
            in = gbd.calc.defaults(gbd.calc.bearing.spec());
            in.brg_mode = 'check';
            tc.verifyEmpty(gbd.cad.bearingSelections(in, gbd.calc.bearing.compute(in)));
            in.brg_mode = 'select';
            in.L10req_h = 1e6;
            in.load_spectrum.Fr_N = 1e6;
            tc.verifyEmpty(gbd.cad.bearingSelections(in, gbd.calc.bearing.compute(in)));
            tc.verifyEqual(fieldnames(gbd.cad.bearingSelections([], [])).', ...
                {'position', 'designation', 'd', 'D', 'B', 'catalog_ref'});
        end

        % ---- other designs
        function testPlainPlanetBearingsHaveNoRollers(tc)
            for code = {'M1', 'M2'}
                res = plainCase(code{1});
                P = gbd.cad.partPlan(res);
                tc.verifyFalse(any(contains({P.parts.id}, 'rollers')));
                pins = P.parts(startsWith({P.parts.id}, 'planet_pin'));
                planets = P.parts(~cellfun(@isempty, regexp({P.parts.id}, '^planet\d?$', 'once')));
                for k = 1:numel(pins)
                    tc.verifyEqual(pins(k).params(1).value, planets(k).surfaces(1).d, 'AbsTol', 1e-9);
                end
                tc.verifyEmpty(cadClashes(P));
            end
        end

        function testGearCutOnItsShaft(tc)
            % a sun too thin for a hub is one part with its shaft; a gear on the shaft with
            % the flange stays a disc and says so
            res = designCase('M4');
            res.R.best.quill.sh.d_o = 58;
            P = gbd.cad.partPlan(res);
            tc.verifyEqual({P.parts(1:2).id}, {'sun', 'planet'});
            sun = P.parts(1);
            tc.verifyEqual(nnz(strcmp({sun.surfaces.type}, 'spline_seat')), 1);
            teeth = sun.surfaces(strcmp({sun.surfaces.type}, 'gear_teeth'));
            tc.verifyEqual([teeth.z0, teeth.z1] + sun.instances.t(3), [28.25 81.25], 'AbsTol', 1e-9);
            tc.verifyEmpty(cadClashes(P));

            % M1: the shaft with the gear and the bearings becomes the sun; 3 mm of rim are left
            % under its root circle
            res = designCase('M1');
            res.R.best.mid.sh.d_o = res.R.best.s2.ds - 2.5 * res.R.best.s2.m - 6;
            P = gbd.cad.partPlan(res);
            tc.verifyEqual({P.parts(1:4).id}, {'pinion', 'gear', 'sun', 'planet'});
            on = P.layout.seats;
            tc.verifyEqual({on(ismember({on.part}, {'gear', 'brg_mid_roller', 'brg_mid_qj'})).on}, {'sun', 'sun', 'sun'});
            sun = P.parts(3);
            tc.verifyEqual(nnz(strcmp({sun.surfaces.type}, 'bearing_seat_shaft')), 3);
            tc.verifyEqual({P.layout.spans.shaft}, {'pinion', 'sun', 'prop_shaft'});

            % a rim of 2.5 mm under the root circle, 5.4 mm wanted
            [cut, F] = gbd.cad.plan.rimOf({'Çark', 'Gear'}, 100, 2, 90);
            tc.verifyTrue(cut);
            tc.verifySubstring(F.msg_en, 'Gear is too thin above its shaft');
            tc.verifySubstring(F.msg_en, '2.5 mm are left');
            tc.verifySubstring(F.msg_tr, 'en az 5,4 mm');
            tc.verifyFalse(gbd.cad.plan.rimOf({'Çark', 'Gear'}, 100, 2, 80));
            tc.verifyFalse(any(strcmp({gbd.cad.partPlan(designCase('M0')).findings.code}, 'thin_rim')));
        end

        function testBearingsWithoutRoomAreNamed(tc)
            % a bearing too wide for the gap before the carrier is a finding
            res = designCase('M1');
            wide = selection('mid_roller', res.R.best.mid.sh.d_o);
            wide.B = 45;
            P = gbd.cad.partPlan(res, struct('bearings', wide));
            F = P.findings(strcmp({P.findings.code}, 'bearing_tight'));
            tc.verifySubstring(F.msg_tr, 'Ara mil: ');
            tc.verifySubstring(F.msg_en, '45 mm');
            tc.verifySubstring(F.msg_en, '40 mm');         % 30 + 15 mm, less 1 mm and 2 x 2 mm
            % the propeller shaft keeps its span with a wide bearing as well
            wide = selection('prop_roller', res.R.best.prop.sh.d_o);
            wide.B = 90;
            P = gbd.cad.partPlan(res, struct('bearings', wide));
            tc.verifyEqual(P.layout.spans(end).rel, 0, 'AbsTol', 1e-12);
        end

        function testFindingsReadInBothLanguages(tc)
            T = {gbd.ui.str('tr'), gbd.ui.str('en')};
            ids = fieldnames(T{1});
            ids = ids(startsWith(ids, 'cadplan_'));
            tc.verifyGreaterThanOrEqual(numel(ids), 10);
            for k = 1:numel(ids)
                t = cellfun(@(S) S.(ids{k}), T, 'UniformOutput', false);
                tc.verifyFalse(any(cellfun(@isempty, t)));
                tc.verifyEqual(numel(strfind(t{1}, '%s')), numel(strfind(t{2}, '%s')), ids{k});
                tc.verifyEmpty(notationLeaks([t{:}]), ids{k});
            end
            for code = {'M0', 'M1'}
                P = gbd.cad.partPlan(designCase(code{1}));
                for F = [P.findings, P.parts.findings]
                    tc.verifyFalse(contains([F.msg_tr F.msg_en], '%s'));
                    tc.verifyEmpty(notationLeaks([F.msg_tr ' ' F.msg_en]));
                end
            end
        end
    end
end

function rows = planetary(tag, z, s, group)
rows = {['sun' tag], z(1), s.m, s.b, 0, group, 1; ['planet' tag], z(2), s.m, s.b, 0, group, z(4); ...
    ['ring' tag], z(3), s.m, s.b, 0, group, 1};
end

function G = drawnGears(tc, res, tag)
% The gears the 3-D view draws under a tag, rows [x y z0 z1] in the frame of the plan.
fig = figure('Visible', 'off');
close = onCleanup(@() delete(fig));
ax = axes(fig);
a = gbd.arch.byCode(gbd.arch.catalog(), res.arch);
a.draw(ax, res.R.best);
G = zeros(0, 4);
for h = findobj(ax, 'Type', 'surface', 'Tag', tag).'
    if size(h.YData, 2) < 200                 % a cylinder, no teeth
        continue
    end
    xy = [mean(h.YData(1, 1:end - 1)), mean(h.ZData(1, 1:end - 1))];
    G(end + 1, :) = [xy, min(h.XData(:)), max(h.XData(:))]; %#ok<AGROW>
end
if strcmp(tag, 'ring') && ~isempty(G)         % its outer and its inner surface
    G = sortrows(round(G, 5), [3 4 1 2]);
    tc.assertEqual(G(1:2:end, :), G(2:2:end, :), 'AbsTol', 2e-5);
    G = G(1:2:end, :);
end
end

function A = cutAlong(p, s, way)
% The largest area [mm²] in which the section s, moved along Z over the way [z0 z1] of the
% assembly, meets the part p.
A = 0;
t = p.instances(1).t;
z = [];
for f = p.features
    if isfield(f.args, 'profile')
        q = cat(1, f.args.profile.p);
        z = [z; q(:, 2)]; %#ok<AGROW>
    elseif isfield(f.args, 'z0')
        z = [z; f.args.z0; f.args.z1]; %#ok<AGROW>
    end
end
z = uniquetol([z + t(3); way(:)], 1e-7, 'DataScale', 1);
z = z(z >= way(1) - 1e-9 & z <= way(2) + 1e-9);
for k = 1:numel(z) - 1
    m = (z(k) + z(k + 1)) / 2 - t(3);
    own = translate(rotate(cadSection(p, m), p.instances(1).phase), t(1:2));
    if own.NumRegions > 0
        both = intersect(own, s);
        if area(both) > 0 && 2 * area(both) / perimeter(both) > 0.01     % polygons of equal circles touch
            A = max(A, area(both));
        end
    end
end
end

function s = round_(d, at)
a = (0:359).';
s = polyshape(at(1) + d / 2 * cosd(a), at(2) + d / 2 * sind(a), 'Simplify', false);
end

function [d, z] = boreOf(p)
% The diameter and the ends of the bore a part sits on its shaft with.
if ~isempty(p.bearing)
    d = p.bearing.d;
    z = [0, p.bearing.B];
elseif strcmp(p.kind, 'spacer')
    d = p.params(strcmp({p.params.name}, 'bore')).value;
    z = [0, p.params(strcmp({p.params.name}, 'W')).value];
elseif strcmp(p.kind, 'carrier')
    s = p.surfaces(strcmp({p.surfaces.id}, 'hub'));
    d = s.d;
    z = [s.z0 + gbd.cad.rule('running_clearance'), s.z1];
else
    s = p.surfaces(strcmp({p.surfaces.type}, 'gear_bore') | strcmp({p.surfaces.id}, 'spline_2'));
    d = s.d;
    z = [s.z0, s.z1];
end
end

function z = faceOf(p)
% The first and the last face of a part of the housing, its bosses and bores left out.
f = p.features(startsWith({p.features.name}, 'Shell'));
if isempty(f)
    f = p.features(strcmp({p.features.name}, 'Flange'));
end
a = [f.args];
z = [min([a.z0]), max([a.z1])];
end

function z = profileEnds(p)
q = cat(1, p.profile.p);
z = [min(q(:, 2)), max(q(:, 2))];
end

function v = fieldOf(s, path)
v = s;
for f = strsplit(path, '.')
    v = v.(f{1});
end
end

function e = mismatch(p, i, q, j)
% How far two external gears in mesh are from tooth over space, in pitches.
[a, b] = deal(p.instances(i), q.instances(j));
psi = atan2d(b.t(2) - a.t(2), b.t(1) - a.t(1));
s = (90 + a.phase - psi) * p.gear.z / 360 + (90 + b.phase - psi - 180) * q.gear.z / 360;
e = mod(s, 1) - 0.5;
end

function xy = outlinePoints(seg)
% Corners of a path of lines and arcs, an arc in steps of a degree.
xy = zeros(0, 2);
for e = seg
    v = e.p - e.p(1, :);
    if strcmp(e.type, 'line')
        xy = [xy; e.p(1, :) + [0; 1] .* v(2, :)]; %#ok<AGROW>
        continue
    end
    w = e.p - e.c;
    a = atan2d(w(:, 2), w(:, 1));
    turn = mod(diff(a), 360);
    a = a(1) + linspace(0, turn, ceil(turn) + 1).';
    xy = [xy; e.c + hypot(w(1, 1), w(1, 2)) * [cosd(a), sind(a)]]; %#ok<AGROW>
end
end

function sel = selection(position, bore)
% The first cylindrical roller bearing of the catalogue with a bore.
T = gbd.calc.bearing.catalog();
t = T(T.type == "cyl_roller" & T.d == bore, :);
t = t(1, :);
sel = struct('position', position, 'designation', char(t.designation), 'd', t.d, 'D', t.D, 'B', t.B, ...
    'catalog_ref', sprintf('data/bearings.csv, %s, %s', t.source_url, t.read_date));
end

function s = clashText(C)
s = strjoin(arrayfun(@(c) sprintf('%s / %s at %.1f mm: %.2f mm2', c.a, c.b, c.z, c.area), C, ...
    'UniformOutput', false), newline);
end
