classdef CadPartGearTest < matlab.unittest.TestCase
    %CADPARTGEARTEST The turning parts of the part plans: gears on a shaft and cut on it,
    %   ring gears, planet pins and the envelopes of the bearings (gbd.cad.part).
    %
    %   Independent checks: the volume of a gear against a numerical integral of its material
    %   over the radius, with the tooth thickness from the pitch circle; a gear shaft against
    %   the union of two polyshapes; pins and bearings against hand formulas and the mass
    %   model (legacy rgb_mass); planets and rollers against the masses of a design.

    methods (Test)

        % ---- gears
        function testSpurGearVolumeClosedForm(tc)
            % a solid disc: no room for a web between a bore of 50 mm and the rim
            G = spur(39, 2.25, 40);
            p = gbd.cad.part.gear('sun', G, struct('bore', 50));
            S = gbd.cad.toothSpace(gbd.cad.gearData(39, 2.25, 0, 20, 0, false), 39);
            tc.verifyEqual(p.volume_mm3, pi / 4 * (92.25^2 - 50^2) * 40 - 39 * S.area * 40, 'RelTol', 1e-9);
            tc.verifyEqual(p.volume_mm3, materialOf(p, @(r) 40 * (r >= 25)), 'RelTol', 1e-8);
            tc.verifyEqual(cat(3, p.profile.p), cat(3, ...
                [25 0; 46.125 0], [46.125 0; 46.125 40], [46.125 40; 25 40], [25 40; 25 0]), 'AbsTol', 1e-12);
            tc.verifyEqual({p.kind, p.material, p.make_buy, p.qty, p.fill}, {'gear', 'carb_steel', 'make', 1, 1});
            tc.verifyEqual(p.mass_kg, p.volume_mm3 * exampleInputs().rho_steel, 'RelTol', 1e-12);
            tc.verifyEqual([p.gear.d, p.gear.da, p.gear.df], [87.75, 92.25, 82.125], 'RelTol', 1e-12);
            tc.verifyFalse(p.gear.internal);
            tc.verifyEmpty(p.findings);
        end

        function testHelicalGearKeepsTransverseArea(tc)
            G = helical(31, 2, 15, 'right', 40);
            p = gbd.cad.part.gear('pinion', G, struct('bore', 30));
            g = gbd.cad.gearData(31, 2, 15, 20, 0, false);
            S = gbd.cad.toothSpace(g, 31);
            tc.verifyEqual(p.volume_mm3, pi * (g.ra^2 - 15^2) * 40 - 31 * S.area * 40, 'RelTol', 1e-9);
            tc.verifyEqual(p.volume_mm3, materialOf(p, @(r) 40 * (r >= 15)), 'RelTol', 1e-8);
            tc.verifyEqual({p.features.name}, {'Blank', 'SpaceSolid', 'SpacePattern', 'Teeth'});
            tc.verifyEqual({p.features.type}, {'Shaft', 'CloseSurface', 'CircPattern', 'Remove'});
            tc.verifyEqual({p.features.body}, {'PartBody', 'Tool', 'Tool', 'PartBody'});
            tc.verifyEqual([p.features.count], [1 1 31 1]);
            cut = p.features(2).args;
            % the lead is z normal pitches along the axis: z pi mn/sin(beta)
            tc.verifyEqual(cut.lead, 31 * pi * 2 / sind(15), 'RelTol', 1e-12);
            tc.verifyEqual({cut.hand, cut.radius}, {'right', g.r});
            tc.verifyEqual(cut.points, S.tool);
            tc.verifyEqual(cut.edges, S.toolEdges);
        end

        function testWebOnlyWhenRoomForIt(tc)
            % z 112, bore 50: hub to 40 mm, rim from 6 mm under the root, web 10 mm thick
            G = helical(112, 2, 15, 'left', 40);
            p = gbd.cad.part.gear('gear', G, struct('bore', 50));
            ri = p.gear.df / 2 - 6;
            corners = reshape([p.profile.p], 2, 2, []);
            tc.verifyEqual(squeeze(corners(1, :, :)).', [25 0; 40 0; 40 15; ri 15; ri 0; p.gear.da / 2, 0; ...
                p.gear.da / 2, 40; ri 40; ri 25; 40 25; 40 40; 25 40], 'AbsTol', 1e-10);
            h = @(r) 40 * (r >= 25 & r < 40) + 10 * (r >= 40 & r < ri) + 40 * (r >= ri);
            tc.verifyEqual(p.volume_mm3, materialOf(p, h, 40, ri), 'RelTol', 1e-8);
            at = @(name) p.params(strcmp({p.params.name}, name));
            tc.verifyEqual({at('hub_d').value, at('hub_d').source}, {80, 'rule:hub_ratio'});
            tc.verifyEqual({at('web').value, at('web').source}, {10, 'rule:web_ratio'});
            tc.verifyEqual({at('rim').value, at('rim').source}, {6, 'rule:rim_modules'});
            % the pinion: a solid disc of four edges, no web among its parameters
            q = gbd.cad.part.gear('pinion', helical(31, 2, 15, 'right', 40), struct('bore', 30));
            tc.verifyNumElements(q.profile, 4);
            tc.verifyFalse(any(ismember({'web', 'rim', 'hub_d'}, {q.params.name})));
        end

        function testHubLength(tc)
            % a hub longer or shorter than the teeth, about the mid-plane, on a disc with a web
            % and on a solid one
            for len = [56 30]
                p = gbd.cad.part.gear('gear', spur(112, 2, 40), struct('bore', 50, 'hub_len', len));
                ri = p.gear.df / 2 - 6;
                h = @(r) len * (r >= 25 & r < 40) + 10 * (r >= 40 & r < ri) + 40 * (r >= ri);
                tc.verifyEqual(p.volume_mm3, materialOf(p, h, 40, ri), 'RelTol', 1e-8);
                s = surfaceOf(p, 'bore');
                tc.verifyEqual([s.z0, s.z1], 20 + [-1 1] * len / 2);

                p = gbd.cad.part.gear('sun', spur(39, 2.25, 40), struct('bore', 36, 'hub_len', len));
                h = @(r) len * (r >= 18 & r < 28.8) + 40 * (r >= 28.8);
                tc.verifyEqual(p.volume_mm3, materialOf(p, h, 28.8), 'RelTol', 1e-8);
            end
            % the hub never reaches past the inside of the rim (here 34.3125 mm)
            p = gbd.cad.part.gear('sun', spur(39, 2.25, 40), struct('bore', 50, 'hub_len', 60));
            hub = p.params(strcmp({p.params.name}, 'hub_d'));
            tc.verifyEqual(hub.value, 68.625, 'RelTol', 1e-12);
            tc.verifyEqual(hub.source, 'rule:rim_modules');
        end

        function testBoreEdgesAreBroken(tc)
            % the collar of the shaft has a rounded corner: both edges of the bore make room for it.
            % A ring of the triangle 1 x 1 mm goes at either end, its centre of area at 25 + 1/3 mm
            for spec = {struct('bore', 50), struct('bore', 50, 'hub_len', 56)}
                p = gbd.cad.part.gear('gear', spur(112, 2, 40), spec{1});
                q = gbd.cad.part.gear('gear', spur(112, 2, 40), setfield(spec{1}, 'chamfer', 1)); %#ok<SFLD>
                tc.verifyEqual(p.volume_mm3 - q.volume_mm3, 2 * pi * (25 + 1 / 3), 'RelTol', 1e-6);
                tc.verifyEqual(q.params(strcmp({q.params.name}, 'chamfer')).value, 1);
                tc.verifyFalse(any(strcmp({p.params.name}, 'chamfer')));
            end
        end

        function testFeatureNamesFixedAndUnique(tc)
            p = gbd.cad.part.gear('sun', spur(39, 2.25, 40), struct('bore', 50));
            tc.verifyEqual({p.features.name}, {'Blank', 'Space', 'Teeth'});
            tc.verifyEqual({p.features.type}, {'Shaft', 'Pocket', 'CircPattern'});
            tc.verifyEqual([p.features.count], [1 1 39]);
            tc.verifyEqual(p.features(1).args.profile, p.profile);
            tc.verifyEqual(p.features(3).args, struct('of', 'Space', 'step_deg', 360 / 39));
            cut = p.features(2).args;
            tc.verifyEqual([cut.z0, cut.z1, cut.run], [0 40 Inf Inf]);
            for q = everyPart()
                names = {q.features.name};
                tc.verifyEqual(numel(unique(names)), numel(names), q.id);
                tc.verifyTrue(all(~cellfun(@isempty, regexp(names, '^[A-Za-z][A-Za-z0-9_]*$', 'once'))), q.id);
                tc.verifyTrue(all(ismember({q.features.type}, ...
                    {'Shaft', 'Pocket', 'CircPattern', 'CloseSurface', 'Remove'})), q.id);
            end
        end

        function testHandOfHelix(tc)
            left = gbd.cad.part.gear('gear', helical(40, 2, 15, 'left', 30), struct('bore', 30));
            tc.verifyEqual(left.gear.hand, 'left');
            G = spur(40, 2, 30);
            G.hand = 'right';
            straight = gbd.cad.part.gear('gear', G, struct('bore', 30));
            tc.verifyEqual(straight.gear.hand, 'none');
            G.beta = 15;
            G.hand = 'none';
            tc.verifyError(@() gbd.cad.part.gear('gear', G, struct('bore', 30)), 'gbd:cad:gear');
            G.hand = 'right';
            G.beta = -15;
            tc.verifyError(@() gbd.cad.part.gear('gear', G, struct('bore', 30)), 'gbd:cad:gear');
        end

        function testSurfacesTagged(tc)
            p = gbd.cad.part.gear('sun', spur(39, 2.25, 40), struct('bore', 50));
            tc.verifyEqual({p.surfaces.id}, {'bore', 'teeth', 'face_a', 'face_b'});
            tc.verifyEqual({p.surfaces.type}, {'gear_bore', 'gear_teeth', 'gear_face', 'gear_face'});
            tc.verifyEqual([p.surfaces.d], [50 92.25 NaN NaN]);
            tc.verifyEqual([p.surfaces.z0; p.surfaces.z1], [0 0 0 40; 40 40 0 40]);
            tc.verifyEqual(cat(1, p.surfaces.center), zeros(4, 2));
            q = gbd.cad.part.gear('planet', spur(31, 2.25, 40), struct('bore', 50, 'bore_type', 'raceway'));
            tc.verifyEqual(surfaceOf(q, 'bore').type, 'raceway');
        end

        function testSizesThatMakeNoGearRefused(tc)
            G = spur(39, 2.25, 40);
            bad = @(varargin) tc.verifyError(@() gbd.cad.part.gear('sun', varargin{:}), 'gbd:cad:gear');
            bad(G, struct('bore', 83));                                      % past the root circle
            bad(G, struct('bore', 70, 'hub_len', 60));                       % no room for a hub
            bad(G, struct('bore', 50, 'bore_type', 'hole'));
            bad(G, []);
            bad(rmfield(G, 'b'), struct('bore', 50));
            G.da = 80;                                                       % inside the root circle
            bad(G, struct('bore', 50));
        end

        % ---- gear shafts
        function testGearShaftCarriesItsJournals(tc)
            % a hollow shaft with two journals and shoulders of 55 mm; the seat under the
            % teeth is gone with the shaft's own surface there
            S = gearShaft();
            G = helical(31, 2, 15, 'right', 40);
            p = gbd.cad.part.gear('pinion', G, [], struct('shaft', S));
            tc.verifyEqual(sum(strcmp({p.surfaces.type}, 'bearing_seat_shaft')), 2);
            tc.verifyEqual({p.surfaces.id}, {'teeth', 'face_a', 'face_b', 'journal_1', 'shoulder_1', 'journal_2'});
            s = surfaceOf(p, 'teeth');
            tc.verifyEqual([s.z0, s.z1, s.d], [40, 80, p.gear.da]);
            tc.verifyEqual(p.refs(2).z, 40);
            tc.verifyEqual({p.features.name}, {'Blank', 'SpaceSolid', 'SpacePattern', 'Teeth'});
            tc.verifyEqual([p.features(2).args.z0, p.features(2).args.z1], [40 80]);
            tc.verifyEqual(p.features(2).args.run, [Inf Inf]);
            tc.verifyEmpty(p.findings);
            tc.verifyTrue(any(strcmp({p.params.source}, 'L.inp.sh.d_o')));
            tc.verifyEqual(p.volume_mm3, unionVolume(S.profile, 40, 80, p.gear) - 40 * spaces(p), 'RelTol', 1e-6);
        end

        function testGearShaftIsTheUnionWhereverTheTeethSit(tc)
            % the teeth on the plain part, over a fillet, over a chamfer, from a shoulder and
            % from an end of the shaft; the path of the shaft given either way round
            G = spur(31, 2.25, 20);                                          % rf 32.06, ra 37.125
            solid = pathOf([0 0; 24 0; 25 1; 25 60; 28 60; 28 90; 0 90]);
            for c = {{gearShaft().profile, 45}, {gearShaft().profile, 15.5}, {gearShaft().profile, 0}, ...
                    {gearShaft().profile, 100}, {gearShaft().profile, 99.4}, {gearShaft().profile, 20}, ...
                    {gearShaft().profile, 19.5}, {gearShaft().profile, 80.6}, ...
                    {solid, 0.5}, {solid, 40}, {solid, 60}, {solid, 45}, {solid, 70}}
                [shaft, z0] = c{1}{:};
                for back = [false true]
                    if back
                        shaft = reversed(shaft);
                    end
                    p = gbd.cad.part.gear('pinion', G, [], struct('shaft', struct('profile', shaft, 'z0', z0)));
                    tc.verifyEqual(p.volume_mm3 + 20 * spaces(p), unionVolume(shaft, z0, z0 + 20, p.gear), ...
                        'RelTol', 1e-6, sprintf('z0 = %g', z0));
                    tc.verifyTrue(all(arrayfun(@(e) norm(diff(e.p)) > 1e-9, p.profile)));
                end
            end
        end

        function testShoulderAsThickAsTheTipCircle(tc)
            % a shoulder with the radius of the tip circle below the teeth, above them and on both
            % sides, also with the round-off of a radius that was calculated another way
            G = spur(31, 2.25, 20);
            ra = gbd.cad.part.gear('pinion', G, [], struct('shaft', gearShaft())).gear.da / 2;
            for R = ra + [0, 1e-12, -1e-12]
                shaft = pathOf([10 0; 25 0; 25 30; R 30; R 40; 25 40; 25 60; R 60; R 70; 25 70; 25 100; 10 100]);
                for z0 = [70, 10, 40]
                    p = gbd.cad.part.gear('pinion', G, [], struct('shaft', struct('profile', shaft, 'z0', z0)));
                    note = sprintf('z0 = %g, shoulder %+g', z0, R - ra);
                    tc.verifyEqual(p.volume_mm3 + 20 * spaces(p), unionVolume(shaft, z0, z0 + 20, p.gear), ...
                        'RelTol', 1e-6, note);
                    tc.verifyTrue(all(arrayfun(@(e) norm(diff(e.p)) > 1e-9, p.profile)), note);
                    tc.verifyEqual(gbd.cad.partBox(p), [-ra, -ra, 0, ra, ra, 100], 'AbsTol', 1e-9, note);
                end
            end
        end

        function testRoomForTheCutterBesideTheTeeth(tc)
            % a collar of 66 mm (the root circle is 64.125 mm) 5 mm past the second face, then
            % right at it: the second is a finding that names both diameters
            G = spur(31, 2.25, 20);
            shaft = pathOf([10 0; 25 0; 25 55; 33 55; 33 60; 25 60; 25 90; 10 90]);
            run = @(p) p.features(2).args.run;
            p = gbd.cad.part.gear('pinion', G, [], struct('shaft', struct('profile', shaft, 'z0', 30)));
            tc.verifyEqual(run(p), [Inf 5], 'AbsTol', 1e-9);
            tc.verifyEmpty(p.findings);
            p = gbd.cad.part.gear('pinion', G, [], struct('shaft', struct('profile', shaft, 'z0', 60)));
            tc.verifyEqual(run(p), [0 Inf], 'AbsTol', 1e-9);
            tc.verifyEqual(p.findings.code, 'gear_runout');
            tc.verifySubstring(p.findings.msg_tr, 'Pinyon: mil dişlerin hemen yanında Ø66 mm');
            tc.verifySubstring(p.findings.msg_tr, 'Ø64,125 mm');
            tc.verifySubstring(p.findings.msg_en, 'Pinion: right beside the teeth the shaft is Ø66 mm');
            tc.verifySubstring(p.findings.msg_en, 'Ø64.125 mm');
            tc.verifyEmpty(notationLeaks([p.findings.msg_tr ' ' p.findings.msg_en]));
            % after the findings of the shaft itself
            own = struct('code', 'own', 'msg_tr', 'a', 'msg_en', 'b');
            p = gbd.cad.part.gear('pinion', G, [], struct('shaft', ...
                struct('profile', shaft, 'z0', 60, 'findings', own)));
            tc.verifyEqual({p.findings.code}, {'own', 'gear_runout'});
        end

        function testTeethThatDoNotFitTheShaftRefused(tc)
            G = spur(31, 2.25, 20);
            bad = @(rz, z0) tc.verifyError(@() gbd.cad.part.gear('pinion', G, [], ...
                struct('shaft', struct('profile', pathOf(rz), 'z0', z0))), 'gbd:cad:gearShaft');
            bad([10 0; 25 0; 25 90; 10 90], 75);                             % over the end
            bad([10 0; 38 0; 38 90; 10 90], 30);                             % thicker than the tips
            bad([33 0; 35 0; 35 90; 33 90], 30);                             % hollow to the roots
            bad([10 0; 25 0; 25 50; 30 40; 30 90; 10 90], 60);               % the outside turns back
        end

        % ---- rings
        function testRingInternalTeeth(tc)
            G = spur(101, 2.25, 40);
            D_out = 227.25 + gbd.cad.rule('ring_outer_modules') * 2.25;
            p = gbd.cad.part.ring('ring', G, D_out);
            g = gbd.cad.gearData(101, 2.25, 0, 20, 0, true);
            S = gbd.cad.toothSpace(g, 101);
            tc.verifyLessThan(p.gear.da, p.gear.df);
            tc.verifyTrue(p.gear.internal);
            V = pi / 4 * (D_out^2 - 222.75^2) * 40 - 101 * S.area * 40;
            tc.verifyEqual(p.volume_mm3, V, 'RelTol', 1e-9);
            tc.verifyEqual(p.volume_mm3, materialOf(p, @(r) 40 * (r <= D_out / 2)), 'RelTol', 1e-8);
            tc.verifyEqual({p.surfaces.type}, {'outer_seat', 'gear_teeth', 'gear_face', 'gear_face'});
            tc.verifyEqual([p.surfaces.d], [D_out, 222.75, NaN, NaN], 'RelTol', 1e-12);
            tc.verifyEqual({p.kind, p.material}, {'ring', 'nitr_steel'});
            tc.verifyEqual({p.features.name}, {'Blank', 'Space', 'Teeth'});
            tc.verifyEqual(p.features(3).count, 101);
            tc.verifyError(@() gbd.cad.part.ring('ring', G, 230), 'gbd:cad:gear');
        end

        function testRingCutShorter(tc)
            % the tip diameter of the design: the blank and the spaces begin there
            G = spur(101, 2.25, 40);
            full = gbd.cad.part.ring('ring', G, 250);
            G.da = 223.4;
            p = gbd.cad.part.ring('ring', G, 250, struct('src', struct('da', 'stage.dar')));
            tc.verifyEqual([p.gear.da, surfaceOf(p, 'teeth').d], [223.4 223.4]);
            tc.verifyEqual(p.gear.df, full.gear.df);
            tc.verifyLessThan(p.volume_mm3, full.volume_mm3);
            tc.verifyEqual(p.volume_mm3, materialOf(p, @(r) 40 * (r <= 125)), 'RelTol', 1e-8);
            row = p.params(strcmp({p.params.name}, 'da'));
            tc.verifyEqual({row.value, row.source}, {223.4, 'stage.dar'});
        end

        % ---- pins and bearings
        function testPinAndBearingRings(tc)
            % a chamfer of 1 mm cuts a triangle of 1/2 mm² whose centroid is 1/3 mm from the
            % cylinder
            p = gbd.cad.part.pin('planet_pin', 40, 60, 20);
            V = pi / 4 * (40^2 - 20^2) * 60 - 2 * pi * (20 - 1 / 3);
            tc.verifyEqual(p.volume_mm3, V, 'RelTol', 1e-9);
            tc.verifyEqual({p.surfaces.type}, {'pin_seat', 'raceway', 'pin_seat'});
            % through plates of a quarter of the planets' width, 1 mm off them on either side
            b = (60 - 2) / 1.5;
            tc.verifyEqual([p.surfaces.z0; p.surfaces.z1], [1, b / 4, 60 - b / 4; b / 4, 60 - b / 4, 59], ...
                'AbsTol', 1e-12);
            tc.verifyEqual([p.surfaces.d], [40 40 40]);
            wide = gbd.cad.part.pin('planet_pin', 40, 60, 0, struct('b', 44));
            tc.verifyEqual(wide.volume_mm3, pi / 4 * 40^2 * 60 - 2 * pi * (20 - 1 / 3), 'RelTol', 1e-9);
            tc.verifyEqual([wide.surfaces(2).z0, wide.surfaces(2).z1], [8 52]);
            tc.verifyError(@() gbd.cad.part.pin('planet_pin', 40, 60, 39), 'gbd:cad:pin');
            tc.verifyError(@() gbd.cad.part.pin('planet_pin', 40, 60, 20, struct('b', 60)), 'gbd:cad:pin');

            in = exampleInputs();
            for c = {{'brg_prop_roller', 'roller', 1}, {'brg_prop_qj', 'qj', 1.2}}
                [id, kind, kB] = c{1}{:};
                [mass, D] = rgb_mass('bearing', in, 80, kB);
                B = 0.22 * D * kB;
                q = gbd.cad.part.bearing(id, 80, D, B, kind);
                tc.verifyEqual(q.mass_kg, mass, 'RelTol', 1e-9);
                tc.verifyEqual(q.mass_kg, q.volume_mm3 * in.rho_steel * q.fill, 'RelTol', 1e-12);
                V = pi / 4 * (D^2 - 80^2) * B - 2 * pi * (D / 2 - 1 / 3 + 40 + 1 / 3);
                tc.verifyEqual(q.volume_mm3, V, 'RelTol', 1e-9);
                % the mass model's 0.55 of the ring without chamfers
                tc.verifyEqual(q.fill, 0.55 * pi / 4 * (D^2 - 80^2) * B / V, 'RelTol', 1e-9);
                tc.verifyEqual(q.fill, 0.55, 'RelTol', 5e-3);
                tc.verifyEqual({q.kind, q.make_buy, q.material, q.group}, {'bearing', 'buy', 'bearing_steel', 9});
                tc.verifyEqual({q.features.name, q.features.type}, {'Ring', 'Shaft'});
                sources = {q.params.source};
                tc.verifyEqual(sources(1:3), {'input:d', 'rule:bearing_D_slope', 'rule:bearing_B_ratio'});
            end
        end

        function testBearingWithoutSelectionIsRepresentative(tc)
            q = gbd.cad.part.bearing('brg_mid_roller', 50, 100, 22, 'roller');
            tc.verifyTrue(q.representative);
            tc.verifyEqual(q.bearing, struct('position', 'mid_roller', 'd', 50, 'D', 100, 'B', 22, ...
                'source', 'representative', 'designation', '', 'catalog_ref', '', 'order', ''));
            tc.verifyEqual(q.name_tr, 'Ara mil makaralı rulmanı (temsili)');
            tc.verifyEqual(q.name_en, 'Intermediate shaft roller bearing (representative)');
            stage = gbd.cad.part.bearing('planet_rollers2', 40, 60, 30, 'planet_rollers', []);
            tc.verifyEqual(stage.bearing.position, 'planet2');
            tc.verifyTrue(endsWith(stage.name_tr, '(2. kademe) (temsili)'));
            tc.verifyError(@() gbd.cad.part.bearing('brg_mid_roller', 50, 100, 22, 'ball'), 'gbd:cad:bearing');
            tc.verifyError(@() gbd.cad.part.bearing('brg_mid_roller', 50, 50, 22, 'roller'), 'gbd:cad:bearing');
            tc.verifyError(@() gbd.cad.part.bearing('brg_mid_roller', [], [], [], 'roller'), 'gbd:cad:bearing');
        end

        function testBearingFromASelection(tc)
            % the sizes come from the selection, not from the arguments
            sel = struct('designation', 'NU 1010', 'd', 50, 'D', 80, 'B', 16, 'catalog_ref', 'row 12, maker');
            q = gbd.cad.part.bearing('brg_mid_roller', 45, 92, 20.24, 'roller', sel, ...
                struct('qty', 2, 'src', struct('d', 'L.mid.sh.d_o')));
            tc.verifyEqual(q.bearing, struct('position', 'mid_roller', 'd', 50, 'D', 80, 'B', 16, ...
                'source', 'catalog', 'designation', 'NU 1010', 'catalog_ref', 'row 12, maker', 'order', ''));
            tc.verifyFalse(q.representative);
            tc.verifyEqual(q.qty, 2);
            tc.verifyEqual(q.name_tr, 'Ara mil makaralı rulmanı NU 1010');
            tc.verifyEqual(q.name_en, 'Intermediate shaft roller bearing NU 1010');
            r = cat(1, q.profile.p);
            tc.verifyEqual([min(r); max(r)], [25 0; 40 16]);
            sources = {q.params.source};
            tc.verifyEqual(sources(1:3), repmat({'catalog:NU 1010'}, 1, 3));
            tc.verifyEqual(q.mass_kg, 0.55 * exampleInputs().rho_steel * pi / 4 * (80^2 - 50^2) * 16, 'RelTol', 1e-9);
        end

        % ---- planets of a design, on rollers and on plain bearings
        function testPlanetOnRollers(tc)
            % the planet and its rollers against the mass the design was sized with, which
            % takes the planet as a cylinder of its pitch circle
            s = designCase('M4').R.best.s;
            t = designCase('M4').R.best.t;
            tc.assertFalse(gbd.arch.stage.isPlain(s.brg));
            [p, q] = planetOf(s, t);
            r = gbd.cad.part.bearing('planet_rollers', s.brg.d_pin, s.brg.D_or, s.brg.L_w, ...
                'planet_rollers', [], struct('qty', t.N, 'rollers', struct('Z', s.brg.Z, 'D_w', s.brg.D_w)));
            rho = exampleInputs().rho_steel;
            tc.verifyEqual(r.mass_kg, s.brg.Z * rho * pi / 4 * s.brg.D_w^2 * s.brg.L_w, 'RelTol', 1e-9);
            tc.verifyEqual(p.mass_kg + r.mass_kg, s.m_planet, 'RelTol', 0.05);
            tc.verifyNumElements(p.profile, 4);
            tc.verifyEqual(r.bearing.position, 'planet');
            tc.verifyTrue(r.representative);
            tc.verifyEqual([surfaceOf(p, 'bore').d, surfaceOf(q, 'race').d], [s.brg.D_or, s.brg.d_pin]);
        end

        function testPlanetOnAPlainBearing(tc)
            % the bore is that of the bearing, the pin has its diameter, no rollers
            s = plainCase('M4').R.best.s;
            t = plainCase('M4').R.best.t;
            tc.assertTrue(gbd.arch.stage.isPlain(s.brg));
            [p, q] = planetOf(s, t);
            tc.verifyEqual(p.mass_kg, s.m_planet, 'RelTol', 0.05);
            bore = surfaceOf(p, 'bore');
            race = surfaceOf(q, 'race');
            tc.verifyEqual({bore.type, race.type}, {'raceway', 'raceway'});
            tc.verifyEqual([bore.d, race.d], [s.brg.D_or, s.brg.D_or]);
            tc.verifyEqual([race.z0, race.z1], [0.25 1.25] * s.b, 'AbsTol', 1e-9);
        end

        % ---- what every part has
        function testEveryPartHasItsNamedReferences(tc)
            for p = everyPart()
                names = {p.refs.name};
                tc.verifyEqual(names, {'AXIS_Z', 'REF_A'}, p.id);
                tc.verifyEqual({p.refs.type}, {'line', 'plane'}, p.id);
                tc.verifyEqual({p.refs.use}, {'axis', 'axial'}, p.id);
                tc.verifyTrue(isnan(p.refs(1).z) && isfinite(p.refs(2).z), p.id);
            end
        end

        function testEveryPartIsFilled(tc)
            % one shape, sizes above zero, a source for each parameter, a closed profile that
            % turns anticlockwise in the plane (r, z), outside the axis
            P = everyPart();
            tc.verifySize(P, [1 7]);
            for p = P
                tc.verifyGreaterThan([p.volume_mm3, p.mass_kg, p.qty], [0 0 0], p.id);
                tc.verifyTrue(isnan(p.mass_model_kg), p.id);
                tc.verifyFalse(any(cellfun(@isempty, {p.params.source})), p.id);
                tc.verifyTrue(all(isfinite([p.params.value])), p.id);
                names = {p.params.name};
                tc.verifyEqual(numel(unique(names)), numel(names), p.id);
                ids = {p.surfaces.id};
                tc.verifyEqual(numel(unique(ids)), numel(ids), p.id);
                r = cat(3, p.profile.p);
                tc.verifyGreaterThanOrEqual(min(r(:, 1, :), [], 'all'), 0, p.id);
                x = squeeze(r(1, 1, :));
                y = squeeze(r(1, 2, :));
                tc.verifyGreaterThan(sum(x .* circshift(y, -1) - circshift(x, -1) .* y), 0, p.id);
            end
        end

        function testGroupQuantityAndSources(tc)
            G = spur(39, 2.25, 40);
            p = gbd.cad.part.gear('sun', G, struct('bore', 50));
            tc.verifyEqual([p.group, p.qty], [1 1]);
            tc.verifyEqual(p.params(1), struct('name', 'z', 'value', 39, 'unit', '–', 'source', 'input:z'));
            p = gbd.cad.part.gear('sun2', G, struct('bore', 50));
            tc.verifyEqual(p.group, 2);
            o = struct('group', 2, 'qty', 3, 'src', struct('z', 'L.t.zp', 'bore', 'L.s.brg.D_or'));
            p = gbd.cad.part.gear('planet', G, struct('bore', 50), o);
            tc.verifyEqual([p.group, p.qty], [2 3]);
            tc.verifyEqual(p.params(1).source, 'L.t.zp');
            tc.verifyEqual(p.params(strcmp({p.params.name}, 'bore')).source, 'L.s.brg.D_or');
            tc.verifyEqual(p.params(strcmp({p.params.name}, 'mn')).source, 'input:mn');
            q = gbd.cad.part.pin('planet_pin', 40, 60, 20);
            tc.verifyEqual({q.params.source}, {'input:d', 'input:L', 'rule:pin_bore_ratio', ...
                'rule:carrier_plate_ratio', 'rule:shaft_edge_chamfer'});
            q = gbd.cad.part.pin('planet_pin', 40, 60, 18, struct('b', 40));
            tc.verifyEqual({q.params(3:4).source}, {'input:bore', 'input:b'});
        end
    end
end

% ---------------------------------------------------------------- parts

function G = spur(z, m, b)
G = struct('z', z, 'mn', m, 'alpha_n', 20, 'beta', 0, 'hand', 'none', 'x', 0, 'b', b, 'mate', '');
end

function G = helical(z, m, beta, hand, b)
G = spur(z, m, b);
G.beta = beta;
G.hand = hand;
end

function P = everyPart()
% One part of each kind: a sun, a webbed helical gear, a gear shaft, a ring, a pin, a
% representative and a selected bearing.
sel = struct('designation', 'NU 1010', 'd', 50, 'D', 80, 'B', 16, 'catalog_ref', 'row 12, maker');
P = [gbd.cad.part.gear('sun', spur(39, 2.25, 40), struct('bore', 50)), ...
    gbd.cad.part.gear('gear', helical(112, 2, 15, 'left', 40), struct('bore', 50)), ...
    gbd.cad.part.gear('pinion', helical(31, 2, 15, 'right', 40), [], struct('shaft', gearShaft())), ...
    gbd.cad.part.ring('ring', spur(101, 2.25, 40), 250), ...
    gbd.cad.part.pin('planet_pin', 40, 60, 20), ...
    gbd.cad.part.bearing('planet_rollers', 40, 60, 32, 'planet_rollers'), ...
    gbd.cad.part.bearing('brg_mid_roller', [], [], [], 'roller', sel)];
end

function [p, q] = planetOf(s, t)
% The planet and the pin of a planetary stage s (planet_stage output) of the tooth set t.
G = spur(t.zp, s.m, s.b);
p = gbd.cad.part.gear('planet', G, struct('bore', s.brg.D_or, 'bore_type', 'raceway'), struct('qty', t.N));
L = s.b * (1 + 2 * gbd.cad.rule('carrier_plate_ratio'));
q = gbd.cad.part.pin('planet_pin', s.brg.d_pin, L, gbd.cad.rule('pin_bore_ratio') * s.brg.d_pin, ...
    struct('qty', t.N, 'b', s.b));
end

function s = surfaceOf(p, id)
s = p.surfaces(strcmp({p.surfaces.id}, id));
end

function S = gearShaft()
% A hollow shaft of 120 mm with journals of 45 mm at both ends, chamfered at the ends, and
% a middle part of 55 mm between shoulders with fillets of 1 mm.
seg = pathOf([10 0; 21.5 0; 22.5 1; 22.5 19; 23.5 20; 27.5 20; 27.5 100; 23.5 100; 22.5 101; ...
    22.5 119; 21.5 120; 10 120]);
seg(4) = struct('type', 'arc', 'p', [22.5 19; 23.5 20], 'c', [23.5 19], 'ccw', false);
seg(8) = struct('type', 'arc', 'p', [23.5 100; 22.5 101], 'c', [23.5 101], 'ccw', false);
row = @(id, type, d, z0, z1) struct('id', id, 'type', type, 'd', d, 'z0', z0, 'z1', z1, 'center', [0 0]);
S = struct('profile', seg, 'z0', 40, ...
    'surfaces', [row('journal_1', 'bearing_seat_shaft', 45, 1, 19), row('shoulder_1', 'shoulder', NaN, 20, 20), ...
        row('seat_1', 'gear_bore', 55, 40, 80), row('journal_2', 'bearing_seat_shaft', 45, 101, 119)], ...
    'params', struct('name', 'd_o', 'value', 45, 'unit', 'mm', 'source', 'L.inp.sh.d_o'));
end

% ---------------------------------------------------------------- independent volumes

function V = materialOf(p, h, varargin)
% The volume of a gear or ring from its material over the radius: h(r) the axial length of
% the blank at r, times the share of the circle the teeth take between the root and the tip
% circle; varargin the radii where h jumps.
g = p.gear;
if g.internal
    lim = [g.da / 2, p.surfaces(1).d / 2];
else
    lim = [0, g.da / 2];
end
jumps = [cell2mat(varargin), g.db / 2, g.df / 2, p.surfaces(1).d / 2];
at = unique([lim, jumps(jumps > lim(1) & jumps < lim(2))]);
V = 0;
for k = 2:numel(at)
    % inside the steps of h, so that each piece is smooth
    mid = mean(at(k - 1:k));
    V = V + h(mid) * integral(@(r) 2 * pi * r .* share(r, g), at(k - 1), at(k), 'RelTol', 1e-12, 'AbsTol', 1e-10);
end
end

function f = share(r, g)
% The share of the circle of radius r inside the material, from the transverse tooth
% thickness on the pitch circle, pi mt/2 without profile shift. In a ring the space has the
% shape of that tooth.
alpha_t = atan(tand(g.alpha_n) / cosd(g.beta));
psi = pi / 2 / g.z + involute(alpha_t) - involute(acos(min(g.db / 2 ./ r, 1)));
f = g.z * psi / pi;
if g.internal
    f = 1 - f;
    f(r >= g.df / 2) = 1;
else
    f(r <= g.df / 2) = 1;
end
end

function v = involute(a)
v = tan(a) - a;
end

function A = spaces(p)
% The area of the z tooth spaces of a gear without shift.
g = gbd.cad.gearData(p.gear.z, p.gear.mn, p.gear.beta, 20, 0, false);
A = p.gear.z * gbd.cad.toothSpace(g, p.gear.z).area;
end

function V = unionVolume(shaft, z0, z1, g)
% The volume of a shaft joined with the tip cylinder from z0 to z1, from the area and the
% centroid of the union of two polygons, arcs in 500 steps.
rz = zeros(0, 2);
for e = shaft(:).'
    if strcmp(e.type, 'line')
        rz(end + 1, :) = e.p(1, :); %#ok<AGROW>
        continue
    end
    v = e.p - e.c;
    a = unwrap(atan2(v(:, 2), v(:, 1)));                                 % a quarter circle at most
    a = linspace(a(1), a(2), 501).';
    rz = [rz; e.c + norm(v(1, :)) * [cos(a(1:end - 1)), sin(a(1:end - 1))]]; %#ok<AGROW>
end
in = min(rz(:, 1));
if in > 0
    in = in + 5;                           % the block starts inside the wall of a hollow shaft
end
ra = g.da / 2;
P = union(polyshape(rz), polyshape([in z0; ra z0; ra z1; in z1]));
[r, ~] = centroid(P);
V = 2 * pi * r * area(P);
end

function seg = pathOf(rz)
% The closed path of straight edges through the rows of rz.
next = circshift(rz, -1);
for k = size(rz, 1):-1:1
    seg(k) = struct('type', 'line', 'p', [rz(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end

function seg = reversed(seg)
% The same path the other way round.
seg = flip(seg);
for k = 1:numel(seg)
    seg(k).p = flipud(seg(k).p);
    seg(k).ccw = ~seg(k).ccw;
end
end
