classdef CadPartBodyTest < matlab.unittest.TestCase
    %CADPARTBODYTEST The shaft, the planet carrier and the housing halves of the part plan, and
    %   the outline around a set of circles (gbd.cad.part.shaft, carrier, housing,
    %   gbd.cad.hullOutline).
    %
    %   Volumes are checked twice: against closed forms written out here for simple parts, and
    %   against the planned features carried out one after the other on polygons (builtVolume),
    %   as a CAD system would, for the parts with walls, steps and overlaps.

    properties (Constant)
        % zs, zp, N, m, b, d_pin: the stage of the T700 study, and three planets of a small sun,
        % where a post is wide
        STUDY = {39, 31, 5, 2.25, 40, 28}
        WIDE = {24, 36, 3, 2, 44, 34}
    end

    methods (Test)

        % ---- the shaft
        function testShaftProfileStepsAtSeats(tc)
            % two journals, bearings of 100 and 120 mm on 50 mm: collars of 62.5 and 67.5 mm
            % that face each other, 1 x 45° on both ends
            p = gbd.cad.part.shaft('mid_shaft', shaftSpec(50, 30, ...
                {0, 22, 'journal', 100; 22, 150, 'free', NaN; 150, 176, 'journal', 120}));
            [r, z] = radii(p.profile);
            tc.verifyEqual(max(r(z > 22 - 1e-9 & z < 60)), 31.25, 'AbsTol', 1e-12);
            tc.verifyEqual(max(r(z > 100 & z < 150 + 1e-9)), 33.75, 'AbsTol', 1e-12);
            tc.verifyEqual(max(r(z < 20)), 25, 'AbsTol', 1e-12);
            S = p.surfaces(strcmp({p.surfaces.type}, 'shoulder'));
            tc.verifyEqual([S.z0], [22 150]);
            % the collars are as wide as high
            tc.verifyEqual(max(z(r > 25 + 2 & z < 60)), 22 + 6.25, 'AbsTol', 1e-12);
            tc.verifyEqual(min(z(r > 25 + 2 & z > 60)), 150 - 8.75, 'AbsTol', 1e-12);
            % r falls by 1 mm over the last millimetre of both ends
            tc.verifyEqual(max(r(abs(z) < 1e-9)), 24, 'AbsTol', 1e-12);
            tc.verifyEqual(max(r(abs(z - 176) < 1e-9)), 24, 'AbsTol', 1e-12);
            tc.verifyEqual(min(z(abs(r - 25) < 1e-9)), 1, 'AbsTol', 1e-12);
            tc.verifyEqual(max(z(abs(r - 25) < 1e-9)), 175, 'AbsTol', 1e-12);
            J = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_shaft'));
            tc.verifyEqual([J.d; J.z0; J.z1], [50 50; 0 150; 22 176]);
            tc.verifyEqual({p.features.name, p.features.type}, {'Body', 'Shaft'});
            tc.verifyEmpty(p.findings);
        end

        function testShaftVolumeClosedForm(tc)
            % the tube, two collars, four fillets, two chamfers; with a flange its disc, one
            % collar against the bearing and the fillet at the flange
            two = {0, 22, 'journal', 100; 150, 176, 'journal', 100};
            p = gbd.cad.part.shaft('mid_shaft', shaftSpec(50, 30, two));
            tube = @(d, d_i, L) pi / 4 * (d^2 - d_i^2) * L;
            % a chamfer of 1 mm: a triangle with its centroid 1/3 mm below the edge
            chamfer = @(r) 2 * pi * (r - 1 / 3) / 2;
            V = tube(50, 30, 176) + 2 * tube(62.5, 50, 6.25) + 4 * fillet(25) - 2 * chamfer(25);
            tc.verifyEqual(p.volume_mm3, V, 'RelTol', 1e-9);
            tc.verifyEqual(p.mass_kg, V * 7.85e-6, 'RelTol', 1e-9);

            spec = shaftSpec(100, 60, {20, 60, 'journal', 180; 260, 300, 'journal', 180});
            spec.flange = struct('d', 200, 't', 20, 'z', 330);
            p = gbd.cad.part.shaft('prop_shaft', spec);
            % the shaft from 20 to 330 mm, a collar of 120 mm at 300 mm, 10 mm wide
            V = tube(100, 60, 310) + tube(200, 60, 20) + tube(120, 100, 10) ...
                + 3 * fillet(50) - chamfer(50) - chamfer(100);
            tc.verifyEqual(p.volume_mm3, V, 'RelTol', 1e-9);
            F = p.surfaces(strcmp({p.surfaces.type}, 'flange_face'));
            tc.verifyEqual([F.z0, F.z1], [350 350]);
            % the same shaft the other way round
            turned = shaftSpec(100, 60, {50, 90, 'journal', 180; 290, 330, 'journal', 180});
            turned.flange = struct('d', 200, 't', 20, 'z', 0);
            q = gbd.cad.part.shaft('prop_shaft', turned);
            tc.verifyEqual(q.volume_mm3, V, 'RelTol', 1e-9);
            F = q.surfaces(strcmp({q.surfaces.type}, 'flange_face'));
            tc.verifyEqual(F.z0, 0);
        end

        function testEveryPartGoesOnTheShaft(tc)
            % no collar lies between the end a gear or bearing comes from and its place
            gearBetween = shaftSpec(50, 30, {0, 22, 'journal', 100; 40, 90, 'seat', NaN; ...
                110, 132, 'journal', 100; 140, 180, 'spline', NaN});
            p = gbd.cad.part.shaft('mid_shaft', gearBetween);
            tc.verifyEqual([p.surfaces(strcmp({p.surfaces.type}, 'shoulder')).z0], 22);
            tc.verifyEqual({p.findings.code}, {'shaft_no_shoulder'});
            tc.verifySubstring(p.findings.msg_tr, '110–132');
            tc.verifySubstring(p.findings.msg_en, '110–132');
            tc.verifyEqual({p.surfaces.type}, {'bearing_seat_shaft', 'seat', 'bearing_seat_shaft', ...
                'spline_seat', 'shoulder'});

            % a flanged shaft takes everything from its other end: one shoulder before the flange,
            % shared by the bearings that touch, and none at the inner bearing
            flanged = shaftSpec(100, 60, {30, 100, 'seat', NaN; 140, 180, 'journal', 180; ...
                300, 340, 'journal', 180; 340, 388, 'journal', 180});
            flanged.flange = struct('d', 200, 't', 20, 'z', 418);
            p = gbd.cad.part.shaft('prop_shaft', flanged);
            tc.verifyEqual([p.surfaces(strcmp({p.surfaces.type}, 'shoulder')).z0], 388);
            tc.verifySubstring(p.findings.msg_tr, '): 140–180.');
            % no room before the flange: the flange itself holds the bearing
            flanged.flange.z = 388;
            p = gbd.cad.part.shaft('prop_shaft', flanged);
            tc.verifyFalse(any(strcmp({p.surfaces.type}, 'shoulder')));
            tc.verifySubstring(p.findings.msg_tr, '): 140–180.');
            % a shaft without a bearing has neither shoulders nor findings
            p = gbd.cad.part.shaft('quill', shaftSpec(30, 0, {0, 100, 'free', NaN; 100, 140, 'spline', NaN}));
            tc.verifyEmpty(p.findings);
            tc.verifyEqual(p.volume_mm3, pi * 15^2 * 140 - 2 * 2 * pi * (15 - 1 / 3) / 2, 'RelTol', 1e-9);
        end

        function testNothingPassesTheTeethOfAShaft(tc)
            % teeth between two bearings: a shoulder on each side, as wide as high
            two = shaftSpec(40, 24, {0, 20, 'journal', 84; 30, 82, 'teeth', NaN; 100, 120, 'journal', 84});
            p = gbd.cad.part.shaft('pinion', two);
            tc.verifyEqual([p.surfaces(strcmp({p.surfaces.type}, 'shoulder')).z0], [20 100]);
            tc.verifyEmpty(p.findings);
            tc.verifyEqual({p.surfaces.id}, {'journal_1', 'journal_2', 'shoulder_1', 'shoulder_2'});
            [r, z] = radii(p.profile);
            tc.verifyEqual(max(r(z < 28)), 25.5, 'AbsTol', 1e-12);
            tc.verifyEqual([max(z(r > 24 & z < 60)), min(z(r > 24 & z > 60))], [25.5 94.5], 'AbsTol', 1e-12);
            % less room than the height of the shoulder: it runs up to the teeth
            two.stations(1).z1 = 27;
            [r, z] = radii(gbd.cad.part.shaft('pinion', two).profile);
            tc.verifyEqual(max(z(r > 24 & z < 60)), 30, 'AbsTol', 1e-12);
            % a gear between a bearing and the teeth has to come from that end: no shoulder there
            idler = shaftSpec(55, 33, {0, 24, 'journal', 108; 30, 85, 'seat', NaN; 105, 183, 'teeth', NaN; ...
                196, 220, 'journal', 108});
            p = gbd.cad.part.shaft('idler_pinion', idler);
            tc.verifyEqual([p.surfaces(strcmp({p.surfaces.type}, 'shoulder')).z0], 196);
            tc.verifyEqual({p.findings.code}, {'shaft_no_shoulder'});
            tc.verifySubstring(p.findings.msg_tr, '): 0–24.');
            % teeth at the end of the shaft, all its parts on one side
            sun = shaftSpec(45, 27, {0, 20, 'journal', 92; 30, 82, 'seat', NaN; 100, 120, 'journal', 92; ...
                140, 196, 'teeth', NaN});
            p = gbd.cad.part.shaft('sun', sun);
            tc.verifyEqual([p.surfaces(strcmp({p.surfaces.type}, 'shoulder')).z0], 120);
            tc.verifySubstring(p.findings.msg_tr, '): 0–20.');
            two.stations(3).role = 'teeth';
            tc.verifyError(@() gbd.cad.part.shaft('pinion', two), 'gbd:cad:shaft');
        end

        % ---- the carrier
        function testCarrierPinsAtTheViewAngles(tc)
            [p, s, t] = carrierOf(tc.STUDY, 80);
            theta = pi / 2 + pi / 5 + 2 * pi * (0:4)' / 5;
            at = (s.ds + s.dp) / 2 * [cos(theta), sin(theta)];
            S = p.surfaces(strcmp({p.surfaces.type}, 'pin_bore'));
            tc.verifyEqual(vertcat(S.center), at, 'AbsTol', 1e-12 * s.dr);
            tc.verifyEqual([S.d], repmat(s.brg.d_pin, 1, 5));
            % the pattern puts the first hole and post on the others
            hole = featureOf(p, 'PinHole').args.circles;
            tc.verifyEqual(hole, [at(1, :), s.brg.d_pin], 'AbsTol', 1e-10);
            H = featureOf(p, 'PinHolePattern');
            tc.verifyEqual({H.type, H.count, H.args.of, H.args.step}, {'CircPattern', t.N, 'PinHole', 72});
            tc.verifyEqual({p.features.name}, ...
                {'PlateA', 'PlateB', 'Post', 'PostPattern', 'PostFillet', 'PostFilletPattern', 'PinHole', 'PinHolePattern'});
        end

        function testCarrierPostFilletsKeepClearOfThePlanets(tc)
            % no point of a fillet is nearer to a planet than the plate itself is; the plan names the
            % radius, and a post whose sides end in a point has none
            for stage = {tc.STUDY, tc.WIDE, {30, 24, 4, 3, 50, 25}, {60, 18, 3, 3, 50, 20}}
                [p, s, t] = carrierOf(stage{1}, 60);
                f = featureOf(p, 'PostFillet');
                P = @(name) p.params(strcmp({p.params.name}, name)).value;
                tc.verifyEqual(P('post_fillet'), gbd.cad.rule('running_clearance'));
                arcs = f.args.sketch(strcmp({f.args.sketch.type}, 'arc'));
                tc.verifyEqual(arrayfun(@(e) norm(e.p(1, :) - e.c), arcs), repmat(P('post_fillet'), 1, 4), 'AbsTol', 1e-12);
                tz = zeros(0, 2);
                for e = arcs
                    tz = [tz; pointsOn(e, 60); e.p(2, :)]; %#ok<AGROW>
                end
                tc.verifyEqual([min(tz); max(tz)], [-1 0; 1 0] * (P('post_w') / 2 + P('post_fillet')) ...
                    + [0 P('plate_t'); 0 P('plate_t') + P('plate_gap')], 'AbsTol', 1e-9);
                a = P('pin_circle_d') / 2;
                off = pi / t.N;                                 % from the post to the planets beside it
                near = inf;
                for r = linspace(f.args.r0, f.args.r1, 200)
                    out = hypot(r - a * cos(off), abs(tz(:, 1)) - a * sin(off)) - s.dp / 2 - s.m;
                    up = P('plate_t') + gbd.cad.rule('planet_side_clearance') + [0, s.b];
                    past = max([up(1) - tz(:, 2), tz(:, 2) - up(2)], [], 2);
                    near = min(near, min(hypot(max(out, 0), max(past, 0))));
                end
                tc.verifyGreaterThanOrEqual(near, gbd.cad.rule('planet_side_clearance') - 1e-9);
            end
            p = carrierOf({100, 17, 3, 3, 50, 20}, 60);
            tc.verifyFalse(any(startsWith({p.features.name}, 'PostFillet')) || any(strcmp({p.params.name}, 'post_fillet')));
            % less room: two fillets on one side meet, or the edge of the plate is near
            tc.verifyEqual(gbd.cad.plan.postFillet(20, [40 90], 3, 200), 1.5);
            tc.verifyEqual(gbd.cad.plan.postFillet(20, [40 90], 50, 2 * hypot(90, 11.27)), 1.2);
            tc.verifyEqual(gbd.cad.plan.postFillet(20, [40 40], 50, 200), 0);
        end

        function testCarrierPostsClearPlanetsSunAndRing(tc)
            % the distance of the outline of a post to the tip circles, for four stages and a
            % ring cut shorter; at the middle of its sides it is the clearance
            stages = {tc.STUDY; tc.WIDE; {30, 24, 4, 3, 50, 25}; {60, 18, 3, 3, 50, 20}; {100, 17, 3, 3, 50, 20}};
            c = gbd.cad.rule('running_clearance');
            for k = 1:numel(stages)
                for dar = {[], 1.004}
                    [p, s, t] = carrierOf(stages{k}, 60, dar{1});
                    post = featureOf(p, 'Post').args;
                    xy = pointsOn(post.outline, 400);
                    r = hypot(xy(:, 1), xy(:, 2));
                    S = p.surfaces(strcmp({p.surfaces.type}, 'pin_bore'));
                    gap = inf;
                    for q = 1:t.N
                        gap = min(gap, min(hypot(xy(:, 1) - S(q).center(1), xy(:, 2) - S(q).center(2))) ...
                            - s.dp / 2 - s.m);
                    end
                    ring = s.dr / 2 - s.m;
                    if ~isempty(dar{1})
                        ring = s.dar / 2;
                    end
                    left = [gap, min(r) - s.ds / 2 - s.m, ring - max(r)];
                    tc.verifyGreaterThanOrEqual(left, c - 1e-9);
                    tc.verifyEqual(left(2), c, 'AbsTol', 1e-9);
                    if k < 4                             % the others start beyond the narrowest place
                        tc.verifyEqual(left(1), c, 'AbsTol', 1e-2);
                    end
                    if k < 5                             % the fifth is as wide as its arc allows
                        P = p.params;
                        tc.verifyEqual(P(strcmp({P.name}, 'post_w')).value, ...
                            2 * (s.ds + s.dp) / 2 * sin(pi / t.N) - s.dp - 2 * s.m - 2 * c, 'RelTol', 1e-12);
                    end
                    tc.verifyEqual([post.z0, post.z1], s.b * [0.25 1.25] + [0 2], 'RelTol', 1e-12);
                end
            end
        end

        function testCarrierWithoutRoomForPosts(tc)
            % seven planets that leave 4 mm less clearance: no posts, and the finding says so
            [p, s] = carrierOf({39, 21, 7, 2, 30, 12}, 60);
            tc.verifyEqual({p.features.name}, {'PlateA', 'PlateB', 'PinHole', 'PinHolePattern'});
            tc.verifyEqual({p.findings.code}, {'carrier_post_narrow'});
            tc.verifyFalse(any(startsWith({p.params.name}, 'post_')));
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-5);
            tc.verifyLessThan(2 * (s.ds + s.dp) / 2 * sin(pi / 7) - s.dp - 2 * s.m - 4, 5);
        end

        function testCarrierVolume(tc)
            [p, s, t] = carrierOf(tc.STUDY, 80);
            % closed form: discs, bores, holes; a post as the integral of its width
            tcp = s.b / 4;
            between = s.b + 2;                               % 1 mm beside the planets on either side
            D = s.ds + 2 * s.dp;
            bore = s.ds + 2 * s.m + 4;
            P = @(name) p.params(strcmp({p.params.name}, name)).value;
            [w, h, a] = deal(P('post_w'), P('post_t'), (s.ds + s.dp) / 2);
            post = integral(@(v) sqrt((a + h / 2)^2 - v.^2) - (a - h / 2), -w / 2, w / 2, ...
                'RelTol', 1e-13, 'AbsTol', 1e-12);
            fillets = (4 - pi) * P('post_fillet')^2 * (sqrt((a + h / 2)^2 - w^2 / 4) - (a - h / 2));
            V = tcp * pi / 4 * (2 * D^2 - bore^2 - 80^2 - 2 * t.N * s.brg.d_pin^2) + t.N * (between * post + fillets);
            tc.verifyEqual(p.volume_mm3, V, 'RelTol', 1e-9);
            tc.verifyEqual(p.mass_kg, V * 7.85e-6, 'RelTol', 1e-9);
            tc.verifyEmpty(p.findings);
            tc.verifyEqual(builtVolume(p), V, 'RelTol', 1e-5);
            % a hub beyond plate B, 1.6 times its bore
            q = carrierOf(tc.STUDY, struct('d', 70, 'L', 12));
            V = V + tcp * pi / 4 * (80^2 - 70^2);
            tc.verifyEqual(q.volume_mm3 - V, pi / 4 * (112^2 - 70^2) * 12, 'RelTol', 1e-9);
            tc.verifyEqual(builtVolume(q), q.volume_mm3, 'RelTol', 1e-5);
        end

        function testCarrierHubLeavesThePinsFree(tc)
            % 1.6 times the bore of 85 mm would reach over the holes: the hub is the whole number
            % of mm that leaves the edge break of a hole and the fillet at the foot of the hub
            % beside each. For a bore of 95 mm that would be a hub thinner than 1.4 times the
            % bore, so it keeps 1.6 times and the finding says what fits. A plate without a hub
            % is near no hole
            outside = @(p) p.params(strcmp({p.params.name}, 'hub_d_out')).value;
            [p, s] = carrierOf(tc.STUDY, struct('d', 85, 'L', 12));
            free = s.ds + s.dp - s.brg.d_pin;
            beside = gbd.cad.rule('shaft_edge_chamfer') + gbd.cad.rule('shoulder_fillet');
            tc.assertGreaterThan(1.6 * 85, free - 2 * beside);
            tc.assertGreaterThan(floor(free - 2 * beside), 1.4 * 85);
            tc.verifyEqual(outside(p), floor(free - 2 * beside));
            tc.verifyEmpty(p.findings);
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-5);
            p = carrierOf(tc.STUDY, struct('d', 95, 'L', 12));
            tc.assertGreaterThan(1.4 * 95, free);
            tc.verifyEqual(outside(p), 152, 'AbsTol', 1e-9);
            tc.verifyEqual({p.findings.code}, {'carrier_hub_over_pins'});
            tc.verifySubstring(p.findings.msg_tr, [gbd.ui.fmt(floor(free - 2 * beside), 'tr') ' mm çapında']);
            tc.verifyEmpty(carrierOf(tc.STUDY, 95).findings);
            % the diameter of its strength is taken as it is; the finding names what the strength needs
            p = carrierOf(tc.STUDY, struct('d', 80, 'L', 12, 'D', 97, 'least', 92));
            tc.verifyEqual(outside(p), 97);
            tc.verifyEqual(p.params(strcmp({p.params.name}, 'hub_d_out')).source, 'calc:gbd.cad.plan.splineHub');
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-5);
            p = carrierOf(tc.STUDY, struct('d', 120, 'L', 12, 'D', 141, 'least', 141));
            tc.verifyEqual({p.findings.code}, {'carrier_hub_over_pins'});
            tc.verifySubstring(p.findings.msg_en, '141 mm');
        end

        function testCarrierHubThatMeetsThePins(tc)
            % the bore of plate B takes a part of each pin hole: the finding, and the volume
            % without counting that part twice
            [p, s] = carrierOf(tc.STUDY, 140);
            tc.verifyGreaterThan(140 + s.brg.d_pin, s.ds + s.dp);
            tc.verifyEqual({p.findings.code}, {'carrier_hub_wide'});
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-5);
            % a bore that takes the pin holes whole
            p = carrierOf(tc.STUDY, s.ds + s.dp + s.brg.d_pin + 4);
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-5);
        end

        % ---- the outline
        function testHullOfOneCircle(tc)
            [seg, A, P] = gbd.cad.hullOutline([12 -7 250]);
            tc.verifyEqual([A, P], [pi * 125^2, 250 * pi], 'RelTol', 1e-12);
            tc.verifySize(seg, [1 1]);
            tc.verifyEqual(gbd.cad.profileArea(seg), A, 'RelTol', 1e-12);
        end

        function testHullOfTwoCirclesIsTheBelt(tc)
            % equal circles: the stadium of the mass model's housing
            [a, D] = deal(148, 260);
            [seg, A, P] = gbd.cad.hullOutline([0 0 D; 0 a D]);
            tc.verifyEqual([A, P], [pi / 4 * D^2 + a * D, 2 * a + pi * D], 'RelTol', 1e-12);
            in = exampleInputs();
            tc.verifyEqual(in.rho_al * (P * 400 + 2 * A) * in.housing_wall * in.housing_factor, ...
                rgb_mass('housing', in, a, D, 400), 'RelTol', 1e-12);
            tc.verifyEqual({seg.type}, {'line', 'arc', 'line', 'arc'});
            % unequal: the belt over pulleys of the radii R and r
            for place = [148 0; 90 -110; -60 -5].'
                [R, r, d] = deal(130, 125, norm(place));
                L = sqrt(d^2 - (R - r)^2);
                beta = asin((R - r) / d);
                [seg, A, P] = gbd.cad.hullOutline([3 4 2 * R; place.' + [3 4], 2 * r]);
                tc.verifyEqual(A, L * (R + r) + R^2 * (pi / 2 + beta) + r^2 * (pi / 2 - beta), 'RelTol', 1e-12);
                tc.verifyEqual(P, 2 * L + R * (pi + 2 * beta) + r * (pi - 2 * beta), 'RelTol', 1e-12);
                tc.verifyEqual(gbd.cad.profileArea(seg), A, 'RelTol', 1e-12);
            end
        end

        function testHullOfFourCircles(tc)
            % the axes of M3: input, two idlers, output; against the convex hull of points on
            % the circles, and every circle inside
            C = [0 0 300; 0 210 90; 95 130 170; -95 130 170];
            [seg, A] = gbd.cad.hullOutline(C);
            th = (0:7199)' * pi / 3600;
            xy = zeros(0, 2);
            for q = C.'
                xy = [xy; q(1:2).' + q(3) / 2 * [cos(th), sin(th)]]; %#ok<AGROW>
            end
            [~, V] = convhull(xy);
            tc.verifyEqual(A, V, 'RelTol', 1e-6);
            tc.verifyGreaterThan(A, V);
            on = pointsOn(seg, 50);
            for q = C.'
                tc.verifyGreaterThan(min(hypot(on(:, 1) - q(1), on(:, 2) - q(2))), q(3) / 2 - 1e-9);
            end
            % the belt moves outwards evenly: Steiner's formula
            [~, A1, P1] = gbd.cad.hullOutline(C + [0 0 30]);
            [~, ~, P] = gbd.cad.hullOutline(C);
            tc.verifyEqual([A1, P1], [A + P * 15 + pi * 15^2, P + 2 * pi * 15], 'RelTol', 1e-12);
        end

        function testInnerCircleDropped(tc)
            [seg, A] = gbd.cad.hullOutline([0 0 200; 0 150 120]);
            for extra = {[10 20 90], [40 0 120], [0 0 200], [0 75 100]}  % inside, touching, twice, under the belt
                [s2, A2] = gbd.cad.hullOutline([extra{1}; 0 0 200; 0 150 120]);
                tc.verifyEqual(A2, A, 'RelTol', 1e-12);
                tc.verifySize(s2, size(seg));
            end
            % equal circles in a row: the middle one touches both lines and leaves no edge
            [s3, A3] = gbd.cad.hullOutline([0 0 80; 60 25 80; 120 50 80]);
            tc.verifyEqual(A3, pi * 40^2 + 80 * 130, 'RelTol', 1e-12);
            tc.verifySize(s3, [1 4]);
            for wrong = {zeros(0, 3), [0 0 0], [0 0 NaN], [0 0]}
                tc.verifyError(@() gbd.cad.hullOutline(wrong{1}), 'gbd:cad:hull');
            end
        end

        % ---- the housing
        function testHousingVolumeClosedForm(tc)
            % one circle of 280 mm, wall 5 mm, flange 316 x 10 mm: a rear half of 160 mm with a
            % seat of 100 x 22 mm in its end wall, one of 180 x 40 mm in the wall before the
            % joint, and a pass of 60 mm
            p = gbd.cad.part.housing('housing_rear', rearSpec());
            disc = @(d) pi / 4 * d^2;
            bolts = ceil(pi * 298 / 30);
            V = disc(280) * 160 - disc(270) * 155 ...                    % shell
                + (disc(316) - disc(280)) * 10 - bolts * disc(6.6) * 10 ...  % flange
                + disc(270) * 5 ...                                       % inner wall
                + disc(110) * 17 + disc(190) * 35 ...                     % bosses out of the walls
                - disc(100) * 22 - disc(180) * 40 - disc(60) * 5;         % seats and pass
            tc.verifyEqual(p.volume_mm3, V, 'RelTol', 1e-9);
            tc.verifyEqual(p.mass_kg, V * 2.68e-6, 'RelTol', 1e-9);
            tc.verifyEqual({p.features.name}, {'Shell', 'Flange', 'Cavity', 'Wall_1', 'Boss_1', ...
                'Boss_2', 'Bore_1', 'Bore_2', 'Bore_3', 'FlangeHoles'});
            tc.verifyEqual({p.features([1 3 10]).type}, {'Pad', 'Pocket', 'Pocket'});
            tc.verifyEmpty(p.findings);
            tc.verifyEqual(builtVolume(p), V, 'RelTol', 1e-4);
        end

        function testHousingVolumeWithOverlaps(tc)
            % two axes, a step to a smaller zone, seats beside each other, bosses that run into
            % each other and into the shell: the volume of the features carried out in turn
            [rear, front] = steppedSpec();
            for spec = {rear, front}
                p = gbd.cad.part.housing(['housing_' spec{1}.half], spec{1});
                tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-4);
                tc.verifyEmpty(p.findings);
            end
            tc.verifyTrue(all(ismember({'Shell_2', 'Cavity_2'}, {p.features.name})));
            % the step is closed by a plate of the wall in the larger zone
            F = featureOf(p, 'Cavity').args;
            G = featureOf(p, 'Cavity_2').args;
            tc.verifyEqual([F.z0, F.z1, G.z0, G.z1], [160 215 215 355], 'AbsTol', 1e-9);
        end

        function testHousingHalvesShareTheJointFlange(tc)
            [rear, front] = steppedSpec();
            a = gbd.cad.part.housing('housing_rear', rear);
            b = gbd.cad.part.housing('housing_front', front);
            A = featureOf(a, 'FlangeHoles').args;
            B = featureOf(b, 'FlangeHoles').args;
            tc.verifyEqual(A.circles, B.circles, 'AbsTol', 1e-12);
            tc.verifyEqual([A.z0 A.z1 B.z0 B.z1], [150 160 160 170], 'AbsTol', 1e-12);
            % on the middle line of the flange, evenly spaced, at most 30 mm apart
            [~, ~, P] = gbd.cad.hullOutline(front.zones(1).circles + [0 0 gbd.cad.rule('housing_flange_width')]);
            tc.verifySize(A.circles, [ceil(P / 30), 3]);
            step = vecnorm(diff(A.circles([1:end 1], 1:2)), 2, 2);
            tc.verifyLessThanOrEqual(step, P / size(A.circles, 1) + 1e-9);
            tc.verifyGreaterThan(step, P / size(A.circles, 1) * 0.99);
            tc.verifyEqual(unique(A.circles(:, 3)), 6.6);
        end

        function testHousingSeatsAtWallStations(tc)
            spec = rearSpec();
            p = gbd.cad.part.housing('housing_rear', spec);
            S = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_housing'));
            tc.verifyEqual([S.d], [100 180]);
            tc.verifyEqual([S.z0; S.z1], [0 137.5; 22 177.5]);
            for k = 1:2
                tc.verifyTrue(S(k).z0 <= spec.walls(k).z && S(k).z1 >= spec.walls(k).z);
            end
            % two bearings side by side: inwards from the end wall of a front half
            [~, front] = steppedSpec();
            p = gbd.cad.part.housing('housing_front', front);
            S = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_housing'));
            tc.verifyEqual([S.z0; S.z1], [320 272; 360 320], 'AbsTol', 1e-9);
            % an inner wall's seats led to one side, two of them one after the other
            spec.walls(2).seats = [0 0 180 40; 0 0 160 20];
            for side = {1, [155 195; 195 215]; -1, [120 160; 100 120]; 0, [127.5 167.5; 167.5 187.5]}.'
                [spec.walls.side] = deal([], side{1});
                p = gbd.cad.part.housing('housing_rear', spec);
                S = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_housing'));
                tc.verifyEqual([S(2:3).z0; S(2:3).z1].', side{2}, 'AbsTol', 1e-9);
                tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-4);
            end
            % seats at given places: one stands out of the rear face in a boss of its own
            given = rmfield(spec, 'walls');
            given.walls = rmfield(spec.walls, 'side');
            given.walls(1).seats = [0 0 100 22 0; 0 0 90 18 -18];
            given.walls(2).seats = [0 0 180 40 145];
            p = gbd.cad.part.housing('housing_rear', given);
            S = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_housing'));
            tc.verifyEqual([S.d; S.z0; S.z1], [100 90 180; 0 -18 145; 22 0 185], 'AbsTol', 1e-9);
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-4);
            % a given seat that ends inside the wall is made longer, the one beside it not
            given.walls(1).seats = [0 0 100 3 0; 0 0 90 18 -18];
            given.walls(2).seats = [0 0 180 2 157];
            p = gbd.cad.part.housing('housing_rear', given);
            S = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_housing'));
            tc.verifyEqual([S.z0; S.z1], [0 -18 155; 5 0 160], 'AbsTol', 1e-9);
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-4);
            % a seat narrower than the wall still goes through it
            spec.walls(1).seats(4) = 3;
            p = gbd.cad.part.housing('housing_rear', spec);
            tc.verifyEqual([p.surfaces(1).z0, p.surfaces(1).z1], [0 5]);
        end

        function testPlateBetweenTheHalves(tc)
            % a plate of 10 mm on the outline of two circles: bolts and dowels of the halves, a
            % seat made longer up to it, room for a gear cut out of the boss alone
            circles = [0 0 280; 0 150 280];
            seats = [0 0 90 20 95; 0 150 80 15 112.5];
            spec = struct('z0', 100, 'z1', 110, 'circles', circles, 'seats', seats, 'passes', [100 60 40], ...
                'relief', [0 0 212 113 127.5], 'wall', []);
            p = gbd.cad.part.plate('housing_mid', spec);
            S = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_housing'));
            tc.verifyEqual([S.d; S.z0; S.z1], [90 80; 95 100; 115 127.5], 'AbsTol', 1e-9);
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-4);
            spec.relief = zeros(0, 5);
            whole = gbd.cad.part.plate('housing_mid', spec);
            tc.verifyGreaterThan(whole.volume_mm3, p.volume_mm3 + 100);
            half = gbd.cad.part.housing('housing_rear', struct('half', 'rear', 'z0', 0, 'z1', 100, 'joint', 100, ...
                'wall', [], 'zones', struct('z0', 0, 'z1', 100, 'circles', circles), ...
                'walls', struct('z', 0, 'seats', zeros(0, 4), 'passes', zeros(0, 3)), 'dowels', true));
            tc.verifyEqual(half.volume_mm3, builtVolume(half), 'RelTol', 1e-4);
            for f = {'FlangeHoles', 'DowelHoles'}
                tc.verifyEqual(featureOf(p, f{1}).args.circles, featureOf(half, f{1}).args.circles, 'AbsTol', 1e-9);
            end
            % 1.5 diameters of the M6 bolt from the edge of the flange (NASA RP-1228)
            rim = featureOf(p, 'Flange').args.outline;
            rim = pointsOn(rim(strcmp({rim.type}, 'arc')), 400);
            c = featureOf(p, 'FlangeHoles').args.circles(:, 1:2);
            tc.verifyGreaterThanOrEqual(min(hypot(c(:, 1) - rim(:, 1).', c(:, 2) - rim(:, 2).'), [], 'all'), 9 - 1e-9);
            % the dowels stand clear of the bolts, and not opposite each other
            [b, d] = deal(featureOf(p, 'FlangeHoles').args.circles, featureOf(p, 'DowelHoles').args.circles);
            gap = hypot(b(:, 1) - d(:, 1).', b(:, 2) - d(:, 2).') - (b(1, 3) + d(1, 3)) / 2;
            tc.verifyGreaterThan(min(gap(:)), 5);
            tc.verifyGreaterThan(norm(mean(d(:, 1:2)) - [0 75]), 5);
            spec.relief = [0 0 212 105 127.5];
            tc.verifyError(@() gbd.cad.part.plate('housing_mid', spec), 'gbd:cad:housing');
        end

        function testHousingFindings(tc)
            % a bearing larger than the inside of the housing, and two that meet
            spec = rearSpec();
            spec.walls(2).seats(3) = 275;
            p = gbd.cad.part.housing('housing_rear', spec);
            tc.verifyEqual({p.findings.code}, {'housing_seat_outside'});
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-4);
            spec = rearSpec();
            spec.walls(1).seats = [0 -50 100 22; 0 45 100 22];
            spec.walls(1).passes = [];
            p = gbd.cad.part.housing('housing_rear', spec);
            tc.verifyEqual({p.findings.code}, {'housing_seats_meet'});
            tc.verifyEqual(p.volume_mm3, builtVolume(p), 'RelTol', 1e-4);
            tc.verifySubstring(p.findings.msg_tr, '95 mm');
        end

        % ---- all three
        function testBodiesHaveTheirNamedReferences(tc)
            shaft = gbd.cad.part.shaft('mid_shaft', shaftSpec(50, 30, ...
                {0, 22, 'journal', 100; 150, 176, 'journal', 100}));
            carrier = carrierOf(tc.STUDY, 80);
            rear = steppedSpec();
            housing = gbd.cad.part.housing('housing_rear', rear);
            coaxial = gbd.cad.part.housing('housing_rear', rearSpec());
            for part = {shaft, 22; carrier, 62; housing, 160; coaxial, 160}.'
                R = part{1}.refs;
                tc.verifyEqual(numel(unique({R.name})), numel(R));
                axis = R(strcmp({R.name}, 'AXIS_Z'));
                tc.verifyEqual({axis.type, axis.use, axis.center}, {'line', 'axis', [0 0]});
                face = R(strcmp({R.name}, 'REF_A'));
                tc.verifyEqual({face.type, face.use, face.z}, {'plane', 'axial', part{2}});
            end
            tc.verifyEqual({coaxial.refs.name}, {'AXIS_Z', 'REF_A'});
            for part = {housing, 'bearing_seat_housing', 'AXIS_%d'; carrier, 'pin_bore', 'AXIS_P%d'}.'
                S = part{1}.surfaces(strcmp({part{1}.surfaces.type}, part{2}));
                tc.verifyEqual(numel(part{1}.refs), 2 + numel(S));
                for k = 1:numel(S)
                    axis = part{1}.refs(strcmp({part{1}.refs.name}, sprintf(part{3}, k)));
                    tc.verifyEqual({axis.type, axis.center}, {'line', S(k).center});
                end
            end
        end

        function testPartsAreComplete(tc)
            % the fields every part fills; names, ids and kinds; a source for every parameter
            [~, front] = steppedSpec();
            parts = {gbd.cad.part.shaft('prop_shaft', shaftSpec(50, 30, {0, 22, 'journal', 100})), 'shaft', 3
                carrierOf(tc.STUDY, 80), 'carrier', 1
                carrierOf(tc.STUDY, 80, [], 'carrier2'), 'carrier', 2
                gbd.cad.part.housing('housing_front', front), 'housing', 4};
            shape = fieldnames(gbd.cad.newPart('sun', 'gear'));
            for part = parts.'
                p = part{1};
                tc.verifyEqual(fieldnames(p), shape);
                tc.verifyEqual({p.kind, p.group}, part(2:3).');
                tc.verifyEqual({p.make_buy, p.qty, p.fill, p.representative}, {'make', 1, 1, false});
                tc.verifyNotEmpty(p.name_tr);
                tc.verifyGreaterThan(p.volume_mm3, 0);
                tc.verifyEqual(isempty(p.profile), ~strcmp(p.kind, 'shaft'));
                for list = {{p.features.name}, {p.surfaces.id}, {p.params.name}, {p.refs.name}}
                    tc.verifyEqual(numel(unique(list{1})), numel(list{1}));
                    tc.verifyFalse(any(cellfun(@isempty, regexp(list{1}, '^[A-Za-z]\w*$', 'once'))));
                end
                tc.verifyTrue(all(ismember({p.features.type}, {'Shaft', 'Pad', 'Pocket', 'CircPattern', 'Fillet'})));
                tc.verifyTrue(all(isfinite([p.params.value])));
                for q = p.params
                    tc.verifyNotEmpty(regexp(q.source, '^(rule:\w+|(spec|s|t)\.\w.*|hub|calc:gbd\.cad\.plan\.\w+)$', 'once'), q.name);
                    if startsWith(q.source, 'rule:')
                        tc.verifyWarningFree(@() gbd.cad.rule(q.source(6:end)));
                    end
                end
            end
        end

        function testFindingsReadInBothLanguages(tc)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'strings');
            T = gbd.lib.readLibrary(fullfile(root, 'cadshaft.csv'), {});
            codes = {};
            spec = rearSpec();
            spec.walls(1).seats = [0 -50 100 22; 0 45 100 22];
            spec.walls(2).seats(3) = 275;
            shaft = gbd.cad.part.shaft('mid_shaft', shaftSpec(50, 30, ...
                {0, 22, 'journal', 100; 40, 90, 'seat', NaN; 110, 132, 'journal', 100}));
            parts = {shaft, carrierOf({39, 21, 7, 2, 30, 12}, 114), carrierOf(tc.STUDY, struct('d', 95, 'L', 12)), ...
                gbd.cad.part.housing('housing_rear', spec)};
            for p = parts
                for f = p{1}.findings
                    codes{end + 1} = ['cadshaft_' f.code]; %#ok<AGROW>
                    for msg = {f.msg_tr, f.msg_en}
                        tc.verifyEmpty(notationLeaks(msg{1}), msg{1});
                        tc.verifyFalse(contains(msg{1}, {'%', 'NaN', '-'}), msg{1});
                    end
                end
            end
            tc.verifyEqual(unique(codes), sort(cellstr(T.id)).');
        end

        function testBadInputRefused(tc)
            S = @(rows) shaftSpec(50, 30, rows);
            flanged = S({0, 22, 'journal', 100; 60, 90, 'seat', NaN});
            flanged.flange = struct('d', 100, 't', 20, 'z', 30);
            for spec = {shaftSpec(50, 50, {0, 22, 'free', NaN}), S({0, 22, 'journal', 40}), ...
                    S({0, 22, 'journal', NaN}), S({22, 22, 'seat', NaN}), S({0, 22, 'gear', NaN}), ...
                    S({0, 22, 'seat', NaN; 20, 40, 'seat', NaN}), flanged}
                tc.verifyError(@() gbd.cad.part.shaft('quill', spec{1}), 'gbd:cad:shaft');
            end
            for hub = {0, 400, struct('d', 200, 'L', 5)}
                tc.verifyError(@() carrierOf(tc.STUDY, hub{1}), 'gbd:cad:carrier');
            end
            H = rearSpec();
            wrong = {setfield(H, 'half', 'top'), setfield(H, 'joint', 150), setfield(H, 'z0', -20), ...
                setfield(H, 'z1', 12), H, H, H}; %#ok<SFLD>
            wrong{5}.walls(2).z = 200;
            wrong{6}.zones = struct('z0', {0, 90}, 'z1', {80, 160}, 'circles', {[0 0 280], [0 0 280]});
            wrong{7}.zones = struct('z0', {0, 80}, 'z1', {80, 160}, 'circles', {[0 0 280], [0 90 280]});
            for spec = wrong
                tc.verifyError(@() gbd.cad.part.housing('housing_rear', spec{1}), 'gbd:cad:housing');
            end
        end
    end
end

function spec = shaftSpec(d_o, d_i, rows)
% A shaft from rows z0, z1, role, D_brg.
spec = struct('d_o', d_o, 'd_i', d_i, 'stations', cell2struct(rows, {'z0', 'z1', 'role', 'D_brg'}, 2), ...
    'flange', []);
end

function V = fillet(r)
% The ring a fillet of 1 mm adds at the radius r: a square less a quarter disc about its far
% corner, by the radii of their centroids.
V = 2 * pi * (r + 0.5 - pi / 4 * (r + 1 - 4 / (3 * pi)));
end

function [p, s, t] = carrierOf(stage, hub, dar, id)
% The carrier of a stage {zs, zp, N, m, b, d_pin}; dar the ring's tip diameter over the full one.
[zs, zp, N, m, b, d_pin] = stage{:};
t = struct('zs', zs, 'zp', zp, 'zr', zs + 2 * zp, 'N', N);
s = struct('m', m, 'b', b, 'ds', zs * m, 'dp', zp * m, 'dr', t.zr * m, 'brg', struct('d_pin', d_pin));
if nargin > 2 && ~isempty(dar)
    s.dar = dar * (s.dr - 2 * m);
end
if nargin < 4
    id = 'carrier';
end
p = gbd.cad.part.carrier(id, t, s, hub);
end

function spec = rearSpec()
% A coaxial rear half: the inner wall ends at the joint at 160 mm.
walls = struct('z', {0, 157.5}, 'seats', {[0 0 100 22], [0 0 180 40]}, 'passes', {[0 -90 60], zeros(0, 3)});
spec = struct('half', 'rear', 'z0', 0, 'z1', 160, 'joint', 160, 'wall', [], ...
    'zones', struct('z0', 0, 'z1', 400, 'circles', [0 0 280]), 'walls', walls);
end

function [rear, front] = steppedSpec()
% Two axes 140 mm apart in a zone up to 220 mm, then the output axis alone.
zones = struct('z0', {0, 220}, 'z1', {220, 360}, 'circles', {[0 0 300; 0 140 240], [0 0 280]});
rear = struct('half', 'rear', 'z0', 0, 'z1', 160, 'joint', 160, 'zones', zones, 'walls', ...
    struct('z', {0, 157.5}, 'seats', {[0 0 150 30; 0 140 120 24; 0 140 110 28], [0 0 140 30; 0 140 130 26]}, ...
    'passes', {[], []}));
front = struct('half', 'front', 'z0', 160, 'z1', 360, 'joint', 160, 'zones', zones, 'walls', ...
    struct('z', 360, 'seats', [0 0 268 40; 0 0 200 48], 'passes', []));
end

function f = featureOf(p, name)
f = p.features(strcmp({p.features.name}, name));
end

function [r, z] = radii(seg)
% The corners of a profile.
P = cat(1, seg.p);
r = P(:, 1);
z = P(:, 2);
end

function xy = pointsOn(seg, n, nLine)
% Points on a path [x y], n steps per edge; with nLine, that many on a straight edge and n per
% full turn on an arc.
xy = zeros(0, 2);
for s = seg
    f = (0:n - 1).' / n;
    if strcmp(s.type, 'line')
        if nargin > 2
            f = (0:nLine - 1).' / nLine;
        end
        xy = [xy; s.p(1, :) + f .* diff(s.p)]; %#ok<AGROW>
    else
        v = s.p - s.c;
        a = atan2(v(:, 2), v(:, 1));
        turn = mod(diff(a), 2 * pi);
        turn = turn + 2 * pi * (turn < 1e-12);
        if ~s.ccw
            turn = turn - 2 * pi;
        end
        if nargin > 2
            k = ceil(n * abs(turn) / (2 * pi));
            f = (0:k - 1).' / k;
        end
        a = a(1) + f * turn;
        xy = [xy; s.c + hypot(v(1, 1), v(1, 2)) * [cos(a), sin(a)]]; %#ok<AGROW>
    end
end
end

function V = builtVolume(p)
% The volume of the planned features carried out one after the other on polygons, section by
% section along z. A pattern repeats the feature it names.
N = 1440;
F = p.features;
beside = 0;                                              % the fillets, beside the posts they belong to
plan = cell(0, 4);                                       % shape at z, z0, z1, adds material
for f = F
    a = f.args;
    switch f.type
        case 'Shaft'                                     % rings: the profile has straight steps
            [~, z] = radii(a.profile);
            z = unique(z);
            for k = 1:numel(z) - 1
                mid = (z(k) + z(k + 1)) / 2;
                on = arrayfun(@(s) min(s.p(:, 2)) < mid && max(s.p(:, 2)) > mid, a.profile);
                R = sort(arrayfun(@(s) s.p(1, 1), a.profile(on)));
                assert(numel(R) == 2);
                plan(end + 1, :) = {subtract(discOf([0 0 2 * R(2)], N), discOf([0 0 2 * R(1)], N)), ...
                    z(k), z(k + 1), true}; %#ok<AGROW>
            end
        case {'Pad', 'Pocket'}
            if isempty(getOr(a, 'outline'))
                shape = polyshape();
                for q = a.circles.'
                    shape = union(shape, discOf(q.', N));
                end
            else
                shape = polyshape(pointsOn(a.outline, N, 1));
            end
            plan(end + 1, :) = {shape, a.z0, a.z1, strcmp(f.type, 'Pad')}; %#ok<AGROW>
        case 'Fillet'
            xy = pointsOn(a.sketch, N, 1);
            beside = beside + (a.r1 - a.r0) * (area(polyshape(xy)) ...
                - 2 * min(abs(xy(:, 1))) * (max(xy(:, 2)) - min(xy(:, 2))));
        case 'CircPattern'                               % the last shape is the one repeated
            assert(strcmp(F(find(strcmp({F.name}, f.name)) - 1).name, a.of));
            if strcmp(featureOf(p, a.of).type, 'Fillet')
                beside = beside * f.count;
                continue
            end
            row = plan(end, :);
            for k = 1:f.count - 1
                plan(end + 1, :) = [{rotate(row{1}, k * a.step)}, row(2:4)]; %#ok<AGROW>
            end
    end
end
z = unique([plan{:, 2:3}]);
V = beside;
for k = 1:numel(z) - 1
    mid = (z(k) + z(k + 1)) / 2;
    S = polyshape();
    for j = find([plan{:, 2}] < mid & [plan{:, 3}] > mid)
        if plan{j, 4}
            S = union(S, plan{j, 1});
        else
            S = subtract(S, plan{j, 1});
        end
    end
    V = V + area(S) * (z(k + 1) - z(k));
end
end

function v = getOr(a, name)
v = [];
if isfield(a, name)
    v = a.(name);
end
end

function s = discOf(q, n)
% A disc [x y D] as a polygon of its area.
a = (0:n - 1).' * 2 * pi / n;
R = q(3) / 2 * sqrt(2 * pi / n / sin(2 * pi / n));
s = polyshape(q(1:2) + R * [cos(a), sin(a)]);
end
