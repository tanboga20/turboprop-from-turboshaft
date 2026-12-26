classdef CadAgbPlanTest < matlab.unittest.TestCase
    %CADAGBPLANTEST The parts of the accessory gearbox in the part plan (gbd.cad.agb, the option
    %   agb of gbd.cad.partPlan), on three engines of the library and on a box in front of the
    %   reducer. Independent checks: sections of the whole assembly (cadClashes), areas of
    %   polygons for the volumes, the sizes the pad standards print, statics by hand.

    properties (TestParameter)
        engine = {'study_t700', 't56_a1', 'ct7_9', 'M2', 'M0'}
    end

    properties (Constant)
        IN = 25.4
    end

    methods (Test)
        function testPlanWithoutTheAccessoryGearboxIsUnchanged(tc)
            [res, P] = agbDesign('study_t700');
            alone = gbd.cad.partPlan(designCase('M1'));
            tc.verifyTrue(isequaln(gbd.cad.partPlan(res), alone), 'the box is in the plan only when asked for');
            tc.verifyTrue(isequaln(gbd.cad.partPlan(res, struct('agb', false)), alone));
            tc.verifyFalse(any([alone.parts.group] == 6));
            % the parts of the reducer keep their order and numbers
            n = numel(alone.parts);
            tc.verifyEqual({P.parts(1:n).id}, {alone.parts.id});
            tc.verifyEqual({P.parts(1:n).partNo}, {alone.parts.partNo});
            tc.verifyTrue(all([P.parts(n + 1:end).group] == 6));
        end

        function testTheOilSystemIsPlannedBesideTheBox(tc)
            % the detailed check asks for both at once
            for n = {'study_t700', 'M2'}
                [res, P] = agbDesign(n{1});
                oil = gbd.cad.partPlan(res, struct('lube', true));
                both = gbd.cad.partPlan(res, struct('lube', true, 'agb', true));
                % the tubes go round the box, so their clamps are others: which of them find no
                % place, the findings tube_clamp and tube_long say
                fixed = @(ids) ids(~startsWith(ids, 'oil_clamp_'));
                tc.verifyEqual(fixed(sort({both.parts.id})), fixed(unique([{P.parts.id}, {oil.parts.id}])), n{1});
                places = @(P, ids) arrayfun(@(p) {vertcat(p.instances.explode)}, P.parts(ismember({P.parts.id}, ids)));
                own = {P.parts.id};
                % a rib round an oil drilling reaches past the joint of its housing half by a few mm
                tc.verifyEqual(places(both, own), places(P, own), 'AbsTol', 12, 'the exploded view as without oil');
                pipes = fixed({oil.parts([oil.parts.group] == 5).id});
                tc.verifyEqual(places(both, pipes), places(oil, pipes));
            end
        end

        function testWithoutACalculatedBoxThePlanSaysSo(tc)
            res = designCase('M1');
            P = gbd.cad.partPlan(res, struct('agb', true));
            alone = gbd.cad.partPlan(res);
            tc.verifyEqual({P.parts.id}, {alone.parts.id});
            f = P.findings(strcmp({P.findings.code}, 'agb_missing'));
            tc.verifySubstring(f.msg_en, 'not been calculated');
            tc.verifySubstring(f.msg_tr, 'henüz hesaplanmadı');
        end

        function testEveryPartOfTheTrainIsPlanned(tc, engine)
            [res, P] = agbDesign(engine);
            [B, W] = deal(res.agb, res.agb.W);
            ids = {P.parts.id};
            tc.verifyEqual(numel(unique(ids)), numel(ids));
            tc.verifyTrue(all(ismember({'agb_base', 'agb_cover'}, ids)));
            box = P.parts([P.parts.group] == 6);
            % every gear once, with its teeth, module and width, on the axis of its shaft
            G = box(~cellfun(@isempty, {box.gear}));
            tc.verifyNumElements(G, numel(W.gears));
            left = true(1, numel(G));
            for g = W.gears
                at = arrayfun(@(p) p.gear.z == g.z && abs(p.gear.mn - g.mn) < 1e-9 && abs(p.gear.b - g.b) < 1e-9 ...
                    && norm(p.instances(1).t(1:2) - W.shafts(g.shaft).xy) < 1e-9, G);
                tc.verifyTrue(any(at & left), sprintf('%d teeth', g.z));
                left(find(at & left, 1)) = false;
            end
            % the bearings of every shaft: the ones calculated, their width in the plan
            for j = find([B.shafts.own])
                mine = box(startsWith({box.id}, 'brg_agb_'));
                mine = mine(arrayfun(@(p) norm(p.instances(1).t(1:2) - W.shafts(j).xy) < 1e-9, mine));
                got = sort(repelem(arrayfun(@(p) string(p.bearing.designation), mine), [mine.qty]));
                tc.verifyEqual(got, sort(string({B.shafts(j).b.brg.designation})), W.shafts(j).name);
            end
            % a quill, a seal and the room of the unit for every accessory
            for a = B.duties
                for kind = {'agb_quill_', 'agb_seal_', 'agb_unit_'}
                    tc.verifyTrue(any(strcmp(ids, [kind{1} a.id])), [kind{1} a.id]);
                end
            end
            tc.verifyEqual(any(strcmp(ids, 'agb_quill')), strcmp(B.takeoff.drive, 'own'));
            for p = box
                tc.verifyNotEmpty(p.name_tr, p.id);
                tc.verifyNotEqual(p.name_tr, p.name_en, p.id);
                tc.verifyFalse(contains([p.name_tr p.name_en], '%'), p.id);
                tc.verifyGreaterThan(p.volume_mm3, 0, p.id);
                tc.verifyTrue(all(ismember({p.features.type}, {'Shaft', 'Pad', 'Pocket', 'CircPattern'})), p.id);
            end
        end

        function testABoxInFrontGoesOnBeforeTheFlange(tc, engine)
            % the flange of the propeller shaft and the smallest hole of the cover round it
            [res, P] = agbDesign(engine);
            f = P.findings(strcmp({P.findings.code}, 'agb_front_order'));
            if ~strcmp(res.agb.takeoff.side, 'front')
                tc.verifyEmpty(f);
                return
            end
            shaft = P.parts(strcmp({P.parts.id}, 'prop_shaft'));
            seal = P.parts(strcmp({P.parts.id}, 'agb_seal_drive'));
            wide = shaft.params(strcmp({shaft.params.name}, 'flange_d')).value;
            hole = seal.params(strcmp({seal.params.name}, 'D')).value;
            tc.verifyEqual(numel(f), double(wide > hole));
            for k = 1:numel(f)
                tc.verifySubstring(f(k).msg_en, sprintf('%.0f mm', wide));
                tc.verifySubstring(f(k).msg_tr, sprintf('%.0f mm', hole));
            end
        end

        function testNoPartRunsIntoAnother(tc, engine)
            [res, P] = agbDesign(engine);
            C = cadClashes(P);
            pair = @(C) unique(strcat({C.a}, {' / '}, {C.b}));
            own = cadClashes(gbd.cad.partPlan(res));
            told = arrayfun(@(c) sprintf('%s / %s at z %.2f mm, %.1f mm2', c.a, c.b, c.z, c.area), C, 'UniformOutput', false);
            tc.verifyEmpty(setdiff(pair(C), pair(own)), strjoin(told, newline));
        end

        function testTheOtherArchitecturesAreDrawnToo(tc)
            % M3 drives its box from a shaft with a wide bore, M4 from the front as M2 does
            for arch = {'M3', 'M4'}
                [res, P] = agbDesign(arch{1});
                pair = @(C) unique(strcat({C.a}, {' / '}, {C.b}));
                more = setdiff(pair(cadClashes(P)), pair(cadClashes(gbd.cad.partPlan(res))));
                tc.verifyEmpty(more, [arch{1} ': ' strjoin(more, ', ')]);
            end
        end

        function testTheBoxReachesBackToItsShaft(tc)
            % behind the reducer the base has a collar. It ends on the ring before the liner of
            % the shaft that drives the box: outside the bore of the ring, inside its screws, and
            % off the rings of the other shafts
            seen = 0;
            for name = {'study_t700', 't56_a1', 'ct7_9', 'M0', 'M3'}
                [res, P] = agbDesign(name{1});
                if strcmp(res.agb.takeoff.side, 'front')
                    continue                               % its nose has the collar
                end
                L = P.layout.agb;
                H = [P.layout.liners.hold];
                H = H([H.side] < 0);
                base = P.parts(strcmp({P.parts.id}, 'agb_base'));
                hole = base.features(strcmp({base.features.name}, 'Spigot'));
                i = base.instances(1);
                z = @(a) sort(i.t(3) + i.R(3, 3) * [a.z0, a.z1]);
                top = max(z(base.features(strcmp({base.features.name}, 'Shell')).args));   % the wall towards the reducer
                if isempty(hole)                           % it stands on the end of the shaft: no way to bridge
                    tc.verifyEqual(top, L.take.z, 'AbsTol', 1e-6, name{1});
                    continue
                end
                hole = hole.args;
                on = arrayfun(@(f) startsWith(f.name, 'Boss_') && isequal(f.args.circles(:, 1:2), L.take.xy) && ...
                    abs(f.args.z0 - hole.z0) < 1e-9 && abs(f.args.z1 - hole.z1) < 1e-9, base.features);
                D = base.features(on).args.circles(3);
                tc.verifyEqual(min(z(hole)), top, 'AbsTol', 1e-9, name{1});
                for h = H
                    a = norm(h.xy - L.take.xy);
                    if a < 1e-6
                        tc.verifyEqual(max(z(hole)), h.ring.z(1), 'AbsTol', 1e-9, name{1});
                        tc.verifyEqual(hole.circles(3), h.ring.D_i, 'AbsTol', 1e-9, name{1});
                        tc.verifyLessThanOrEqual(D, h.screw.D_bc - 2 * h.screw.d, name{1});
                        tc.verifyGreaterThan(D, h.ring.D_i + 6, name{1});
                        seen = seen + 1;
                    else
                        edge = min([h.ring.D_o / 2; h.ring.flats(:, 2)]);
                        tc.verifyGreaterThan(a - edge - D / 2, 0, name{1});
                    end
                end
            end
            tc.verifyGreaterThan(seen, 1);
        end

        function testAccessoriesBesideTheNoseClearItsRibs(tc)
            % an accessory that hangs back beside the nose, against the height of the ribs where
            % it ends: straight from the shell at the wall down to the nose at their tip
            [res, P] = agbDesign('M2');
            Y = gbd.agb.site(res);
            tc.assertGreaterThan(Y.nose.ribs, 0, 'the nose of this design has ribs');
            h = P.parts(strcmp({P.parts.id}, 'housing_front'));
            rib = h.features(arrayfun(@(f) isfield(f.args, 'angle'), h.features));
            units = P.parts(startsWith({P.parts.id}, 'agb_unit_'));
            tc.assertNotEmpty(units);
            for p = units
                q = p.instances(1).t;
                a = rib(1).args;
                r = interp1(a.z, a.r(2:3), q(3), 'linear', 'extrap');
                D = p.params(strcmp({p.params.name}, 'D')).value;
                tc.verifyGreaterThan(norm(q(1:2)) - D / 2, max(r, Y.nose.D / 2), p.id);
            end
        end

        function testRibsEndBeforeTheBox(tc)
            % the ribs of the rear nose of an M0: the box stands behind the nose and leaves them as
            % they are; a box that is one shaft over the second rib, its plane pushed to the middle
            % of the rib's length, takes height from that rib alone
            [res, P] = agbDesign('M0');
            own = gbd.cad.partPlan(res);
            tc.verifyFalse(any(strcmp({P.parts(strcmp({P.parts.id}, 'housing_rear')).params.name}, 'agb_ribs_cut')));
            [~, ~, L] = gbd.cad.agb.plan(own, res);
            F = own.parts(strcmp({own.parts.id}, 'housing_rear')).features;
            F = F(arrayfun(@(f) isfield(f.args, 'angle'), F));
            a = F(2).args;                                 % r(2) at the wall, r(3) of the nose
            L.z_face = mean(a.z);
            half = (a.r(2) - a.r(3)) / 2;                  % its height in that plane
            wide = gbd.cad.rule('housing_flange_width') + gbd.cad.rule('running_clearance');
            at = a.r(3) + half / 2 + wide + 20;            % the outer half of it is in the way
            L.circles = [at * cosd(a.angle), at * sind(a.angle), 40];
            [L.mount.kind(:), L.mount.pins.kind(:)] = deal({'through'});    % feet would take ribs as well
            P = gbd.cad.agb.rework(own, L, res.agb);
            ribs = @(P) P.parts(strcmp({P.parts.id}, 'housing_rear')).features;
            height = @(F) arrayfun(@(f) f.args.r(2), F(arrayfun(@(f) isfield(f.args, 'angle'), F)));
            [before, now] = deal(height(ribs(own)), height(ribs(P)));
            h = P.parts(strcmp({P.parts.id}, 'housing_rear'));
            cut = h.params(strcmp({h.params.name}, 'agb_ribs_cut'));
            tc.assertNumElements(cut, 1, 'a rib of this design stands in the way of the box');
            tc.verifyEqual(cut.value, 1);
            tc.assertNumElements(now, numel(before));
            tc.verifyEqual(find(abs(now - before) > 1e-9), 2);
            tc.verifyLessThan(now(2), before(2));
            tc.verifyEqual(h.params(strcmp({h.params.name}, 'ribs_n')).value, numel(now));
        end

        function testTheShoulderOfThePropellerShaftHasRoom(tc)
            % the shoulder that holds the last bearing of the propeller shaft stands out of the
            % housing, into a box in front: the first spacer begins behind it, the base is open round it
            [res, P] = agbDesign('M2');
            L = P.layout.agb;
            part = @(id) P.parts(strcmp({P.parts.id}, id));
            shaft = part('prop_shaft');
            q = vertcat(shaft.profile.p);
            q(:, 2) = q(:, 2) + shaft.instances(1).t(3);
            flange = shaft.surfaces(strcmp({shaft.surfaces.type}, 'flange_face')).z1 + shaft.instances(1).t(3);
            wide = q(q(:, 1) > L.take.d_o / 2 + 0.01 & q(:, 2) > L.take.z + 0.01 & ...
                q(:, 2) < flange - gbd.cad.rule('flange_t') - 0.01, :);
            tc.assertNotEmpty(wide, 'the shaft of this design has a shoulder there');
            begins = L.take.z + L.take.collar(1) - L.take.end;      % along the assembly, from the wall
            tc.verifyEqual(begins, max(wide(:, 2)), 'AbsTol', 1e-9);
            tc.verifyEqual(L.take.collar(2), max(wide(:, 1)), 'AbsTol', 1e-9);
            ring = part('agb_drive_ring1');
            tc.verifyEqual(ring.instances(1).t(3), max(wide(:, 2)), 'AbsTol', 1e-9);
            base = part('agb_base');
            name = sprintf('Pass_%d', find(~[res.agb.shafts.own], 1));
            pass = base.features(endsWith({base.features.name}, name));
            tc.assertNumElements(pass, 1, strjoin({base.features.name}, ', '));
            tc.verifyGreaterThan(pass.args.circles(3) / 2, max(wide(:, 1)));
        end

        function testTheBoxOfTheFullSearchFits(tc)
            % the box the user gets for the T700; the others come from a short search. Here a
            % spacer once stood under the tip of the gear beside it.
            res = agbDesign('study_t700');
            res.agb = gbd.agb.run(res, gbd.agb.list(gbd.agb.defaults('study_t700'), res));
            P = gbd.cad.partPlan(res, struct('agb', true));
            pair = @(C) unique(strcat({C.a}, {' / '}, {C.b}));
            C = cadClashes(P);
            own = cadClashes(gbd.cad.partPlan(res));
            tc.verifyEmpty(setdiff(pair(C), pair(own)), strjoin(pair(C), newline));
            tc.verifyEqual(P.layout.agb.mount.state, 'ok');
        end

        function testGearsStandInMesh(tc, engine)
            % on the line of centres a tooth of one gear faces a space of the other: the shares
            % of a pitch from that line to a space add up to a half
            [~, P] = agbDesign(engine);
            box = P.parts([P.parts.group] == 6);
            n = 0;
            for p = box(~cellfun(@isempty, {box.gear}))
                if isempty(p.gear.mate)
                    continue
                end
                q = P.parts(strcmp({P.parts.id}, p.gear.mate));
                [a, b] = deal(p.instances(1), q.instances(1));
                v = b.t(1:2) - a.t(1:2);
                tc.verifyEqual(norm(v), (p.gear.d + q.gear.d) / 2, 'AbsTol', 1e-9, p.id);
                psi = atan2d(v(2), v(1));
                s = (90 + a.phase - psi) * p.gear.z / 360 + (90 + b.phase - psi - 180) * q.gear.z / 360;
                tc.verifyEqual(abs(mod(s, 1) - 0.5), 0, 'AbsTol', 1e-6, p.id);
                % and the teeth stand beside each other
                z = @(x) x.instances(1).t(3) + [x.surfaces(strcmp({x.surfaces.type}, 'gear_teeth')).z0, ...
                    x.surfaces(strcmp({x.surfaces.type}, 'gear_teeth')).z1];
                [zp, zq] = deal(z(p), z(q));
                tc.verifyEqual(min(zp(2), zq(2)) - max(zp(1), zq(1)), min(p.gear.b, q.gear.b), 'AbsTol', 1e-9, p.id);
                n = n + 1;
            end
            tc.verifyGreaterThan(n, 1);
        end

        function testVolumes(tc, engine)
            % every part against its sections, cut as polygons
            [~, P] = agbDesign(engine);
            changed = {'housing_rear', 'housing_front', 'pinion', 'mid_shaft', 'prop_shaft'};
            for p = P.parts([P.parts.group] == 6 | ismember({P.parts.id}, changed))
                if strcmp(p.kind, 'housing')
                    V = bySections(p);
                    tc.verifyEqual(p.volume_mm3, V, 'RelTol', 3e-4, p.id);
                elseif isempty(p.gear) && numel(p.features) == 1
                    [A, rc] = gbd.cad.profileArea(p.profile);
                    tc.verifyEqual(p.volume_mm3, 2 * pi * rc * A, 'RelTol', 1e-9, p.id);
                elseif ~isempty(p.gear)
                    g = gbd.cad.gearData(p.gear.z, p.gear.mn, p.gear.beta, p.gear.alpha_n, p.gear.x, false);
                    [A, rc] = gbd.cad.profileArea(p.profile);
                    tc.verifyEqual(p.volume_mm3, 2 * pi * rc * A - p.gear.z * gbd.cad.toothSpace(g, p.gear.z).area * p.gear.b, ...
                        'RelTol', 1e-9, p.id);
                end
                if ~isempty(p.material)
                    tc.verifyEqual(p.mass_kg, p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill, 'RelTol', 1e-12, p.id);
                end
            end
        end

        function testPadGeometryIsTheStandards(tc)
            % MS3326: four studs at 1.768 in on both sides, pilot 3.188 in and at least 0.343 in
            % deep; AND20002: six studs on 5.000 in, pilot 4.125 in
            f = gbd.agb.padFace(struct('pad', gbd.agb.pads('MS3326-2'), 'T', 5, 'n', 12000));
            tc.verifyFalse(f.stand_in);
            tc.verifyEqual(sort(abs(f.studs(:))), repmat(1.768 * tc.IN, 8, 1), 'AbsTol', 0.02);
            tc.verifyEqual(f.pilot, 3.188 * tc.IN, 'AbsTol', 0.05);
            tc.verifyGreaterThanOrEqual(f.pilot_depth, 0.343 * tc.IN - 1e-9);
            % MS3335, 12 teeth: the mouth of the bore 0.749 in, 0.620 to 0.630 in long, the shaft
            % round the chamfer of 0.823 in
            tc.verifyEqual([f.hole.D, f.hole.F], [0.749 0.625] * tc.IN, 'AbsTol', 1e-3);
            tc.verifyGreaterThan(f.d_end, 0.823 * tc.IN);
            f = gbd.agb.padFace(struct('pad', gbd.agb.pads('AND20002-XII-K'), 'T', 113, 'n', 3500));
            tc.verifyEqual(vecnorm(f.studs, 2, 2), repmat(63.5, 6, 1), 'AbsTol', 1e-9);
            tc.verifyEqual(f.pilot, 104.775, 'AbsTol', 1e-3);
            % the pad of the CT7-9's generator: its size is not published
            f = gbd.agb.padFace(struct('pad', gbd.agb.pads('AS963A-12V'), 'T', 41.8, 'n', 12023));
            tc.verifyTrue(f.stand_in);
            tc.verifyEqual(f.standard, 'MS3327');
            % in the parts: the studs of a pad in its housing half
            [~, P] = agbDesign('ct7_9');
            h = P.parts(ismember({P.parts.id}, {'agb_base', 'agb_cover'}));
            F = [h.features];
            studs = F(startsWith({F.name}, 'Studs_'));
            tc.verifyNumElements(studs, 4);
        end

        function testNeckIsTheCalculatedOne(tc, engine)
            [res, P] = agbDesign(engine);
            for a = res.agb.duties
                p = P.parts(strcmp({P.parts.id}, ['agb_quill_' a.id]));
                q = cat(3, p.profile.p);
                r = q(:, 1, :);
                tc.verifyEqual(2 * min(r(r > 0.1)), a.q.neck.d, 'AbsTol', 1e-9, a.id);
                tc.verifyEqual(p.params(strcmp({p.params.name}, 'd_neck')).value, a.q.neck.d);
                % the calculation weighs the quill that is drawn; the drawing has chamfers too
                tc.verifyEqual(p.volume_mm3, a.q.V, 'RelTol', 0.03, a.id);
            end
        end

        function testTheReducerFitsTheBox(tc)
            % a box with a drive shaft of its own on the rear face: a bore for the quill in the
            % intermediate shaft, bosses on the housing
            [res, P] = driven(tc, 'mid', true);
            alone = gbd.cad.partPlan(res);
            of = @(P, id) P.parts(strcmp({P.parts.id}, id));
            [s, s0] = deal(of(P, 'mid_shaft'), of(alone, 'mid_shaft'));
            q = res.agb.quill;
            d_i = s0.params(strcmp({s0.params.name}, 'd_i')).value;
            tc.verifyEqual(s0.volume_mm3 - s.volume_mm3, pi / 4 * (q.big.D_ei^2 - d_i^2) * (q.big.L + 3), 'RelTol', 1e-9);
            tc.verifyGreaterThan(1.27 * (q.big.z - 1), d_i - 1e-9, 'the teeth begin outside the bore');
            M = P.layout.agb.mount;
            [h, h0] = deal(of(P, 'housing_rear'), of(alone, 'housing_rear'));
            names = {h.features.name};
            more = startsWith(names, 'Agb');
            tc.verifyEqual(names(~more), {h0.features.name});
            tc.verifyEqual(names(more), {'AgbBosses', 'AgbPinBosses', 'AgbHoles', 'AgbPinHoles'});
            holes = h.features(strcmp(names, 'AgbHoles')).args.circles;
            tc.verifySize(holes, [size(M.bolts, 1), 3]);
            tc.verifyEqual(P.layout.agb.mass.longer_kg, sum([P.parts(1:numel(alone.parts)).qty] .* ...
                [P.parts(1:numel(alone.parts)).mass_kg]) - alone.mass.cad_kg, 'AbsTol', 1e-9);
            % the holes of the box and of the reducer lie on one line
            base = of(P, 'agb_base');
            c = zeros(0, 3);
            for f = base.features(ismember({base.features.name}, {'MountHoles', 'FootHoles'}))
                c = [c; f.args.circles]; %#ok<AGROW>
            end
            tc.verifyEqual(sortrows(c(:, 1:2)), sortrows(holes(:, 1:2)), 'AbsTol', 1e-9);
            pins = base.features(strcmp({base.features.name}, 'PinHoles')).args;
            other = h.features(strcmp(names, 'AgbPinHoles')).args;
            tc.verifyEqual(pins.circles, other.circles, 'AbsTol', 1e-9);
            tc.verifyEqual(pins.circles, [M.pins.xy, M.pins.d * [1; 1]], 'AbsTol', 1e-9);
            % both holes begin in the plane of the joint and go deeper than half of the pin
            z = [sort([pins.z0, pins.z1]); sort([other.z0, other.z1])];
            tc.verifyLessThan(min(abs(z(1, :) - fliplr(z(2, :)))), 1e-9);
            tc.verifyGreaterThan(diff(z, 1, 2), M.pins.l / 2);
            for p = {base, h}
                s = p{1}.surfaces(strcmp({p{1}.surfaces.id}, 'mount_pins'));
                tc.verifyEqual({s.type, s.d}, {'dowel_hole', M.pins.d});
            end
            % the sheet of the reducer's housing shows their size and places, and the position
            % tolerance of dowel holes. Both parts are drilled together, so one of them has it
            D = gbd.cad.drawingPlan(P, struct('res', res, 'include', {{'housing_rear'}})).sheets;
            of = D.dims(arrayfun(@(d) any(strcmp(d.surfaceId, 'mount_pins')), D.dims));
            tc.verifyTrue(any(strcmp({of.kind}, 'hole')));
            places = D.dims(contains({D.dims.source}, 'AgbPinHoles'));
            tc.verifyEqual({places.kind}, repmat({'linear'}, 1, 4));      % two pins, two directions
            tc.verifyTrue(any(contains({D.frames.key}, '/mount_pins/position')));
        end

        function testShaftThroughTheBoxGetsLonger(tc)
            % a box about the input shaft: the spline for the engine comes out behind the box,
            % 60 mm behind it as it was behind the reducer
            [res, P] = driven(tc, 'in', false);
            p = P.parts(strcmp({P.parts.id}, 'pinion'));
            alone = gbd.cad.partPlan(res);
            p0 = alone.parts(strcmp({alone.parts.id}, 'pinion'));
            seal = P.parts(strcmp({P.parts.id}, 'agb_seal_drive'));
            behind = seal.instances.t(3) - p.instances.t(3);
            tc.verifyEqual(behind, 60, 'AbsTol', 1e-6);
            tc.verifyGreaterThan(p.mass_kg, p0.mass_kg);
            % the teeth stay where they were
            z = @(p) p.instances.t(3) + p.surfaces(strcmp({p.surfaces.type}, 'gear_teeth')).z0;
            tc.verifyEqual(z(p), z(p0), 'AbsTol', 1e-9);
        end

        function testMountingBoltsHold(tc, engine)
            [res, P] = agbDesign(engine);
            M = P.layout.agb.mount;
            tc.verifyEqual(M.state, 'ok', engine);
            tc.verifyEqual(M, res.agb.mount, 'RelTol', 1e-9, 'the bolts drawn are those of the calculation');
            tc.verifyGreaterThanOrEqual(M.S_boss, 1);
            H = P.layout.hardware(strcmp({P.layout.hardware.id}, 'agb_mount'));
            tc.verifyEqual(sum([H.qty]), numel(M.kind));
            class = strrep(M.class(2:end), '_', '.');
            for h = H                       % the parts list says what to buy
                tc.verifyTrue(startsWith(h.size, [M.thread ' x ']) && endsWith(h.size, class), h.size);
            end
            tc.verifyEqual(sum([H.qty] .* [H.mass_kg]), M.bolts_kg, 'RelTol', 1e-9);
            tc.verifyGreaterThanOrEqual(numel(M.kind), 3);
            tc.verifyGreaterThanOrEqual(M.S, 1.5);
            % the largest force by hand: 20 g downwards, tilted about the middle of the bolts, is
            % no larger than the force it was sized for; and all of it straight off
            g = 9.80665;
            v = M.bolts - mean(M.bolts, 1);
            down = M.m_kg * 20 * g * M.arm_mm * max(abs(v(:, 2))) / sum(v(:, 2).^2);
            tc.verifyLessThanOrEqual(M.m_kg * 20 * g / numel(M.kind), M.F * (1 + 1e-9));
            if abs(sum(v(:, 1) .* v(:, 2))) < 1e-6 * sum(v(:).^2)
                tc.verifyLessThanOrEqual(down, M.F * (1 + 1e-9));
            end
            % two pins to ISO 8734: they only set the place where friction holds the box, else
            % they carry the load; 1.5 d of metal about them, clear of the bosses of the bolts
            q = M.pins;
            tc.verifySize(q.xy, [2 2]);
            H = P.layout.hardware(strcmp({P.layout.hardware.id}, 'agb_mount_pin'));
            tc.verifyEqual({H.qty, H.size, H.standard}, {2, sprintf('%g x %g mm', q.d, q.l), 'ISO 8734'});
            if M.slip.S >= 1.5 && M.slip.S_cut >= 1
                tc.verifyEqual({q.state, q.d}, {'locate', 6}, engine);
            else
                tc.verifyEqual(q.state, 'carry', engine);
                tc.verifyGreaterThanOrEqual([q.load.S, q.load.S_c], [1.5, 1]);
            end
            tc.verifyGreaterThanOrEqual([q.R, q.R_boss], 1.5 * q.d);
            for k = 1:2
                tc.verifyGreaterThanOrEqual(vecnorm(M.bolts - q.xy(k, :), 2, 2), M.R_boss + q.R_boss - 1e-9);
            end
            % no bolt passes a gear, a bearing or another bolt
            W = res.agb.W;
            for k = 1:size(M.bolts, 1)
                tc.verifyGreaterThan(min([Inf; vecnorm(M.bolts([1:k - 1, k + 1:end], :) - M.bolts(k, :), 2, 2)]), 2 * M.R_boss);
                if strcmp(M.kind{k}, 'through')
                    for e = W.gears
                        tc.verifyGreaterThan(norm(M.bolts(k, :) - W.shafts(e.shaft).xy), (e.z + 2) * e.mn / 2 + M.R(k));
                    end
                end
            end
        end

        function testTheOilSystemPassesTheBox(tc, engine)
            % points on the skin of every tube, jet and bought part of the oil system, none of
            % them in the box or in an accessory; the same jets as without the box
            res = agbDesign(engine);
            P = gbd.cad.partPlan(res, struct('agb', true, 'lube', true));
            box = P.parts([P.parts.group] == 6 & (strcmp({P.parts.kind}, 'housing') | startsWith({P.parts.id}, 'agb_unit_')));
            tc.verifyGreaterThan(numel(box), 2);
            for p = P.parts([P.parts.group] == 5)
                X0 = oilPoints(p, 3);
                for i = reshape(p.instances, 1, [])
                    X = X0 * i.R.' + i.t;
                    for q = box
                        for k = reshape(q.instances, 1, [])
                            x = (X - k.t) * k.R;
                            b = gbd.cad.partBox(q);
                            x = x(all(x > b(1:3) & x < b(4:6), 2), :);
                            tc.verifyFalse(any(partHolds(q, x, 0.05)), [i.name ' in ' k.name]);
                        end
                    end
                end
            end
            alone = gbd.cad.partPlan(res, struct('lube', true));
            tc.verifyEqual([P.oil.fed.jets], [alone.oil.fed.jets]);
            tc.verifyFalse(any(ismember({P.findings.code}, {'no_room_tube', 'no_room_unit'})));
            tc.verifyFalse(isfield(P.layout, 'keep'));
        end

        function testMassesAreListedApart(tc, engine)
            [res, P] = agbDesign(engine);
            alone = gbd.cad.partPlan(res);
            a = P.layout.agb.mass;
            tc.verifyEqual(P.mass.cad_kg, alone.mass.cad_kg + a.longer_kg, 'RelTol', 1e-9);
            box = P.parts([P.parts.group] == 6 & ~startsWith({P.parts.id}, 'agb_unit_'));
            tc.verifyEqual(P.mass.agb_kg, sum([box.qty] .* [box.mass_kg], 'omitnan'), 'RelTol', 1e-12);
            tc.verifyEqual(P.mass.both_kg, res.agb.mass.both);
            % the parts list sums to the same, the accessories left out and named
            [T, S] = gbd.cad.bom(P, [], 'en');
            tc.verifyFalse(isnan(S.cad_kg));
            tc.verifyEqual(S.cad_kg, P.mass.cad_kg + P.mass.agb_kg + sum(T.mass_total_kg(T.file == "")), 'RelTol', 1e-9);
            tc.verifySubstring(S.note_en, 'not in the totals');
            tc.verifyEqual(nnz(startsWith(T.id, "agb_stud_")), numel(res.agb.duties));
        end
    end
end

function [res, P] = driven(tc, from, own)
% The first engine whose box is driven from this shaft, by a drive shaft of its own or not.
% Which engine that is can change with the calculation of the train.
for name = {'study_t700', 't56_a1', 'ct7_9'}
    [res, P] = agbDesign(name{1});
    if strcmp(res.agb.takeoff.id, from) && strcmp(res.agb.takeoff.drive, 'own') == own
        return
    end
end
tc.assertFail(['No engine has a box on the ' from ' shaft.']);
end

function V = bySections(p)
% The volume of a part from the areas of its sections.
z = [];
for f = p.features
    if isfield(f.args, 'z0')
        z = [z, f.args.z0, f.args.z1]; %#ok<AGROW>
    end
end
z = uniquetol(sort(z), 1e-9, 'DataScale', 1);
if any(arrayfun(@(f) isfield(f.args, 'angle'), p.features))
    % a rib slopes and dives into the bosses it meets: between two heights the area is no line
    z = unique([interp1(1:numel(z), z, 1:1/8:numel(z)), z]);
end
V = 0;
for k = 1:numel(z) - 1
    V = V + area(cadSection(p, (z(k) + z(k + 1)) / 2)) * (z(k + 1) - z(k));
end
end
