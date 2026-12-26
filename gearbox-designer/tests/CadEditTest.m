classdef CadEditTest < matlab.unittest.TestCase
    %CADEDITTEST The part editor without its page (gbd.cad.edit): a design's part as a list of
    %   items and back, the volumes, the rules, undo and what the project file keeps.
    %
    %   Volumes are checked against integrals over other coordinates than the code uses and
    %   against the turned profile; the rules one by one, each on its item, in both languages.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)

        % ---- the list
        function testPartsOfRealDesigns(tc, arch)
            % the shafts, pins and gears of a design become lists that break no rule, and the
            % lists give back the same bodies
            P = gbd.cad.partPlan(designCase(arch));
            parts = P.parts(ismember({P.parts.kind}, {'shaft', 'pin', 'gear'}));
            tc.assertNotEmpty(parts);
            mouth = strcmp({parts.id}, 'coupling');               % its mouth is no step of the editor
            tc.verifyEqual(arrayfun(@gbd.cad.edit.takes, parts), ~mouth);
            parts = parts(~mouth);
            for p = parts
                E = gbd.cad.edit.fromPart(p);
                B = gbd.cad.edit.build(E, p);
                tc.verifyEqual(B.volume_mm3, p.volume_mm3, 'RelTol', 1e-9, p.id);
                tc.verifyEqual(pathOf(B.profile), pathOf(p.profile), 'AbsTol', 1e-6, p.id);
                tc.verifyEqual({B.features.name}, {p.features.name}, p.id);
                W = gbd.cad.edit.check(E, p);
                tc.verifyEmpty(W, sprintf('%s: %s', p.id, strjoin({W.code}, ', ')));
                tc.verifyEqual(gbd.cad.edit.toPart(E, p), p, p.id);
            end
            tc.verifyEqual(gbd.cad.edit.apply(P, []), P);
        end

        function testDesignPartBecomesAListAndBack(tc)
            % every kind of part: the list built again has the profile, features and volume of
            % the part
            for p = editParts()
                E = gbd.cad.edit.fromPart(p);
                B = gbd.cad.edit.build(E, p);
                tc.verifyEqual(B.volume_mm3, p.volume_mm3, 'RelTol', 1e-9, p.id);
                tc.verifyEqual(pathOf(B.profile), pathOf(p.profile), 'AbsTol', 1e-9, p.id);
                tc.verifyEqual(pathOf(B.features(1).args.profile), pathOf(p.profile), 'AbsTol', 1e-9, p.id);
                tc.verifyEqual({B.features.name}, {p.features.name}, p.id);
                tc.verifyEqual({B.features.type}, {p.features.type}, p.id);
                for k = 2:numel(p.features)
                    if isfield(p.features(k).args, 'run')
                        tc.verifyEqual(B.features(k).args.run, p.features(k).args.run, 'AbsTol', 1e-9, p.id);
                    end
                end
                tc.verifyEqual([B.surfaces.z0], [p.surfaces.z0], 'AbsTol', 1e-9, p.id);
                tc.verifyEqual([B.surfaces.d], [p.surfaces.d], 'AbsTol', 1e-9, p.id);
                W = gbd.cad.edit.check(E, p);
                tc.verifyEmpty(W, sprintf('%s: %s', p.id, strjoin({W.code}, ', ')));
            end
        end

        function testListOfAShaft(tc)
            % 50 x 30 mm, bearings of 100 and 120 mm: five steps, collars of 62.5 and 67.5 mm
            p = partOf('mid_shaft');
            E = gbd.cad.edit.fromPart(p);
            I = E.items;
            tc.verifyEqual({I.id}, {'step1', 'step2', 'step3', 'step4', 'step5', 'bore6', 'chamfer7', ...
                'fillet8', 'fillet9', 'fillet10', 'fillet11', 'chamfer12'});
            tc.verifyEqual([I(1:5).d], [50 62.5 50 67.5 50], 'AbsTol', 1e-9);
            tc.verifyEqual([I(1:5).L], [22 6.25 113 8.75 26], 'AbsTol', 1e-9);
            tc.verifyEqual(I(6).d, 30, 'AbsTol', 1e-9);
            tc.verifyEqual({I(8:11).on}, {'step1', 'step3', 'step3', 'step5'});
            tc.verifyEqual({I(8:11).side}, {'end', 'start', 'end', 'start'});
            tc.verifyEqual([I(8:11).r], [1 1 1 1], 'AbsTol', 1e-9);
            tc.verifyEqual([I([7 12]).c], [1 1], 'AbsTol', 1e-9);
            % other kinds of part, and a profile with a stepped bore
            tc.verifyError(@() gbd.cad.edit.fromPart(gbd.cad.newPart('ring', 'ring')), 'gbd:cad:editKind');
            p.profile = polygon([15 0; 25 0; 25 40; 18 40; 18 20; 15 20]);
            tc.verifyError(@() gbd.cad.edit.fromPart(p), 'gbd:cad:editProfile');
        end

        function testItemsKeepTheirIdentity(tc)
            p = partOf('mid_shaft');
            E = gbd.cad.edit.fromPart(p);
            [E, key] = gbd.cad.edit.add(E, 'keyway', 'step3');
            [E, ring] = gbd.cad.edit.add(E, 'groove', 'step5');
            tc.verifyEqual({key, ring}, {'keyway13', 'groove14'});
            E = gbd.cad.edit.remove(E, ring);
            [E, hole] = gbd.cad.edit.add(E, 'cross_hole', 'step3');
            tc.verifyEqual(hole, 'cross_hole15');                    % 14 is not given again
            E = gbd.cad.edit.move(E, 'step1', 1);
            tc.verifyEqual({E.items(1:2).id}, {'step2', 'step1'});
            tc.verifyEqual(E.items(strcmp({E.items.id}, 'fillet8')).on, 'step1');
            % a step taken out takes what sits on it with it
            [E, gone] = gbd.cad.edit.remove(E, 'step3');
            tc.verifyEqual(sort(gone), sort({'step3', 'fillet9', 'fillet10', key, hole}));
            tc.verifyFalse(any(ismember(gone, {E.items.id})));
            % the name and the feature carry the number
            t = gbd.cad.edit.itemName(struct('type', 'groove', 'id', 'groove12'));
            tc.verifyEqual(t, {'Segman kanalı 12', 'Ring groove 12'});
        end

        function testNewStepKeepsTheLengthAndThePlaces(tc)
            p = partOf('mid_shaft');
            E = gbd.cad.edit.fromPart(p);
            [E, hole] = gbd.cad.edit.add(E, 'cross_hole', 'step3');
            E = gbd.cad.edit.change(E, hole, 'z', 90);
            [E, id] = gbd.cad.edit.add(E, 'step', 'step3');
            tc.verifyEqual({E.items(3:4).id}, {'step3', id});
            tc.verifyEqual([E.items(3:4).L], [56.5 56.5], 'AbsTol', 1e-9);
            I = E.items(strcmp({E.items.id}, hole));
            tc.verifyEqual({I.on, I.z}, {id, 33.5});
            tc.verifyEqual(E.items(strcmp({E.items.id}, 'fillet10')).on, id);
            tc.verifyFalse(any(ismember({'error'}, {gbd.cad.edit.check(E, p).severity})));
            % a length that changes comes from the step beside it, for the last the one before
            E = gbd.cad.edit.change(E, 'step1', 'L', 23, true);
            tc.verifyEqual(E.items(2).L, 5.25, 'AbsTol', 1e-9);
            E = gbd.cad.edit.change(E, 'step5', 'L', 25, true);
            tc.verifyEqual(E.items(5).L, 9.75, 'AbsTol', 1e-9);
            tc.verifyEqual(sum([E.items(1:6).L]), 176, 'AbsTol', 1e-9);
            E = gbd.cad.edit.change(E, 'step1', 'L', 30);
            tc.verifyEqual(sum([E.items(1:6).L]), 183, 'AbsTol', 1e-9);
            tc.verifyError(@() gbd.cad.edit.change(E, 'step1', 'p', 1), 'gbd:cad:editItem');
            tc.verifyError(@() gbd.cad.edit.change(E, 'step99', 'L', 1), 'gbd:cad:editItem');
        end

        % ---- the volumes
        function testVolumeIsTheSumOfItsItems(tc)
            % the turned profile weighs what its items do, with every turned operation; each
            % feature says what it changes, and the features add up to the part
            [E, p] = fullShaft();
            B = gbd.cad.edit.build(E, p);
            pockets = ismember({E.items.type}, {'keyway', 'cross_hole'});
            [A, rc] = gbd.cad.profileArea(B.profile);
            tc.verifyEqual(2 * pi * rc * A, sum(B.dV(~pockets)), 'RelTol', 1e-9);
            [A, rc] = gbd.cad.profileArea(B.features(1).args.profile);
            tc.verifyEqual(2 * pi * rc * A, B.features(1).args.dV_mm3, 'RelTol', 1e-9);
            for q = {partOf('pinion'), partOf('gear')}
                [E, p] = deal(gbd.cad.edit.fromPart(q{1}), q{1});
                for type = {'keyway', 'holes', 'cross_hole', 'chamfer'}
                    if any(strcmp({gbd.cad.edit.types(E.body).type}, type{1}))
                        E = gbd.cad.edit.add(E, type{1});
                    end
                end
                B = gbd.cad.edit.build(E, p);
                tc.verifyLessThan(B.volume_mm3, p.volume_mm3);
                args = {B.features.args};
                tc.verifyEqual(sum(cellfun(@(a) a.dV_mm3, args)), B.volume_mm3, 'RelTol', 1e-9);
                tc.verifyEqual(sum(B.dV), B.volume_mm3, 'RelTol', 1e-12);
            end
        end

        function testVolumesAgainstIndependentIntegrals(tc)
            p = partOf('mid_shaft');                                 % step3: Ø50, bore 30
            % a keyway of 14 x 5.5 x 60 mm, across its depth instead of its width
            E = gbd.cad.edit.add(gbd.cad.edit.fromPart(p), 'keyway', 'step3');
            E = gbd.cad.edit.change(E, 'keyway13', 'L', 60);
            wide = @(x) min(14, 2 * sqrt(max(625 - x.^2, 0)));
            V = integral2(@(t, x) 46 + 2 * sqrt(49 - t.^2) + 0 * x, -7, 7, 19.5, @(t) sqrt(625 - t.^2), 'RelTol', 1e-9);
            tc.verifyEqual(volumeOf(E, p, 'keyway13'), -V, 'RelTol', 1e-7);
            E = gbd.cad.edit.change(E, 'keyway13', 'form', 'B');
            tc.verifyEqual(volumeOf(E, p, 'keyway13'), -60 * integral(wide, 19.5, 25, 'Waypoints', 24, 'RelTol', 1e-10), ...
                'RelTol', 1e-8);
            % a cross hole of 6 mm in polar coordinates, one wall and both
            E = gbd.cad.edit.add(gbd.cad.edit.fromPart(p), 'cross_hole', 'step3');
            E = gbd.cad.edit.change(E, 'cross_hole13', 'd', 6);
            wall = @(r, a) r .* (sqrt(625 - (r .* cos(a)).^2) - sqrt(225 - (r .* cos(a)).^2));
            V = integral2(wall, 0, 3, 0, 2 * pi, 'RelTol', 1e-10);
            tc.verifyEqual(volumeOf(E, p, 'cross_hole13'), -V, 'RelTol', 1e-8);
            tc.verifyEqual(volumeOf(gbd.cad.edit.change(E, 'cross_hole13', 'n', 2), p, 'cross_hole13'), -2 * V, 'RelTol', 1e-8);
            % a ring groove: a ring; a relief along z: the flank of 30°, the bottom, the radius
            E = gbd.cad.edit.add(gbd.cad.edit.fromPart(p), 'groove', 'step5');
            tc.verifyEqual(volumeOf(E, p, 'groove13'), -pi / 4 * (50^2 - 47^2) * 2.15, 'RelTol', 1e-9);
            E = gbd.cad.edit.add(gbd.cad.edit.fromPart(p), 'relief', 'step1');
            h = 1.15;
            f = h * sqrt(3);
            r = @(z) (z < f) .* (25 - z / sqrt(3)) + (z >= f & z < 3.7) * 23.85 ...
                + (z >= 3.7) .* (24.65 - sqrt(max(0.64 - (z - 3.7).^2, 0)));
            V = integral(@(z) pi * (625 - r(z).^2), 0, 4.5, 'Waypoints', [f 3.7], 'RelTol', 1e-10);
            tc.verifyEqual(volumeOf(E, p, 'relief13'), -V, 'RelTol', 1e-7);
            tc.verifyEqual(volumeOf(E, p, 'fillet8'), 0);            % its corner is the relief now
            % the keyway of a hub, its chamfers taken off first: slices along the bore
            p = partOf('gear');
            E = gbd.cad.edit.add(gbd.cad.edit.fromPart(p), 'keyway');
            E = gbd.cad.edit.add(E, 'chamfer', '', 'start');
            id = E.items(strcmp({E.items.type}, 'keyway')).id;
            slot = @(rho) integral(@(y) 28.8 - sqrt(rho^2 - y.^2), -7, 7, 'RelTol', 1e-10);
            V = 39 * slot(25) + integral(@(s) arrayfun(@(q) slot(25 + q), s), 0, 1, 'RelTol', 1e-9);
            tc.verifyEqual(volumeOf(E, p, id), -V, 'RelTol', 1e-8);
        end

        function testSolidShaftWithACentreHole(tc)
            % A 2.5 on a solid pin of 28 mm: cone, pilot and nothing else
            p = gbd.cad.part.pin('planet_pin', 28, 60, 0, struct('b', 40));
            E = gbd.cad.edit.add(gbd.cad.edit.fromPart(p), 'centre_hole');
            [E, id] = gbd.cad.edit.add(E, 'centre_hole');
            tc.verifyEqual({E.items(end - 1:end).side}, {'start', 'end'});
            tc.verifyEqual([E.items(end).d, E.items(end).d2, E.items(end).t], [2.5 5.3 4.6]);
            cone = 1.4 * sqrt(3);
            V = pi * cone / 3 * (2.65^2 + 2.65 * 1.25 + 1.25^2) + pi * 1.25^2 * (4.6 - cone);
            tc.verifyEqual(volumeOf(E, p, id), -V, 'RelTol', 1e-9);
            B = gbd.cad.edit.build(E, p);
            [A, rc] = gbd.cad.profileArea(B.profile);
            tc.verifyEqual(2 * pi * rc * A, B.volume_mm3, 'RelTol', 1e-9);
            tc.verifyFalse(any(strcmp({gbd.cad.edit.check(E, p).severity}, 'error')));
        end

        % ---- the part
        function testUnchangedListGivesTheDesignsPart(tc)
            for p = editParts()
                q = gbd.cad.edit.toPart(gbd.cad.edit.fromPart(p), p);
                tc.verifyEqual(q, p, p.id);
            end
        end

        function testEditedPartFitsThePlan(tc)
            % the fields of the plan, the names and places of the design, and the finding that
            % says how far it departs
            [E, p] = fullShaft();
            [q, W] = gbd.cad.edit.toPart(E, p);
            tc.verifyEqual(fieldnames(q), fieldnames(p));
            for f = {'id', 'kind', 'name_tr', 'group', 'qty', 'material', 'instances', 'partNo'}
                tc.verifyEqual(q.(f{1}), p.(f{1}));
            end
            tc.verifyEqual(q.mass_kg, q.volume_mm3 * 7.85e-6, 'RelTol', 1e-9);
            tc.verifyLessThan(q.volume_mm3, p.volume_mm3);
            names = {q.features.name};
            tc.verifyEqual(names, {'Body', 'Keyway_13', 'Groove_14', 'Relief_15', 'CrossHole_16'});
            tc.verifyEqual({q.features.type}, {'Shaft', 'Pocket', 'Groove', 'Groove', 'Pocket'});
            tc.verifyEqual(sum(cellfun(@(a) a.dV_mm3, {q.features.args})), q.volume_mm3, 'RelTol', 1e-9);
            tc.verifyTrue(all(cellfun(@(a) a.dV_mm3 < 0, {q.features(2:end).args})));
            tc.verifyEqual(q.findings(1).code, 'edited_part');
            tc.verifySubstring(q.findings(1).msg_tr, gbd.ui.fmt(q.mass_kg, 'tr'));
            tc.verifyTrue(all(ismember({W.code}, {q.findings.code})));
            both = [q, p];                                           % they fit in one array
            tc.verifyEqual({both.id}, {p.id, p.id});
            % sources: the sizes of the design and the edited ones
            at = @(name) q.params(strcmp({q.params.name}, name)).source;
            tc.verifyEqual({at('step_1_d'), at('keyway_13_b')}, {'design', 'edit'});
            tc.verifyFalse(any(isnan([q.params.value])));
            tc.verifyEqual(gbd.cad.manufacturingType(q).type, gbd.cad.manufacturingType(p).type);
            tc.verifyEqual(gbd.cad.partBox(q), gbd.cad.partBox(p), 'AbsTol', 1e-9);
        end

        function testCuttersReachBeyondThePart(tc)
            % the profiles that cut are closed, start outside the surface and take away no
            % more than their item says
            [E, p] = fullShaft();
            q = gbd.cad.edit.toPart(E, p);
            for f = q.features(strcmp({q.features.type}, 'Groove'))
                xy = pathOf(f.args.profile);
                [A, rc] = gbd.cad.profileArea(f.args.profile);
                tc.verifyEqual(max(xy(:, 1)), 26, 'AbsTol', 1e-9);
                z = [min(xy(:, 2)), max(xy(:, 2))];
                over = pi * (26^2 - 25^2) * diff(z);
                tc.verifyEqual(2 * pi * rc * A - over, -f.args.dV_mm3, 'RelTol', 1e-6, f.name);
            end
            f = q.features(2).args;                                  % the keyway
            tc.verifyEqual([f.angle_deg, f.r0, f.r1], [90 19.5 26]);
            tc.verifyEqual(gbd.cad.profileArea(f.sketch), 14 * (90 - 14) + pi * 49, 'RelTol', 1e-9);
        end

        function testGearShaftKeepsItsTeeth(tc)
            p = partOf('pinion');
            E = gbd.cad.edit.fromPart(p);
            tc.verifyEqual(nnz(strcmp({E.items.type}, 'teeth')), 1);
            id = E.items(strcmp({E.items.type}, 'teeth')).id;
            tc.verifyError(@() gbd.cad.edit.change(E, id, 'd', 70), 'gbd:cad:editLocked');
            tc.verifyError(@() gbd.cad.edit.remove(E, id), 'gbd:cad:editLocked');
            tc.verifyError(@() gbd.cad.edit.add(E, 'teeth'), 'gbd:cad:editType');
            [~, moved] = gbd.cad.edit.move(E, id, 1);
            tc.verifyFalse(moved);
            % the first step 5 mm longer: the teeth and their cutter move, and the check says so
            F = gbd.cad.edit.change(E, 'step1', 'L', 23);
            [q, W] = gbd.cad.edit.toPart(F, p);
            tc.verifyTrue(ismember('teeth_moved', {W.code}));
            w = W(strcmp({W.code}, 'teeth_moved'));
            tc.verifySubstring(w.action_en, '−5 mm');
            cut = q.features(2).args;
            tc.verifyEqual([cut.z0, cut.z1], [50 102], 'AbsTol', 1e-9);
            tc.verifyEqual({q.features(1:4).name}, {p.features.name});
            tc.verifyEqual(q.refs(strcmp({q.refs.name}, 'REF_A')).z, 50, 'AbsTol', 1e-9);
            tc.verifyEqual(q.gear, p.gear);
        end

        function testGearBlank(tc)
            p = partOf('gear');                                      % bore 50, hub 80, web 10, rim 6
            E = gbd.cad.edit.fromPart(p);
            tc.verifyEqual({E.items.type}, {'gear', 'bore', 'hub', 'rim', 'web'});
            [E, id] = gbd.cad.edit.add(E, 'holes');
            I = E.items(end);
            tc.verifyEqual(I.n, 6);
            tc.verifyFalse(any(strcmp({gbd.cad.edit.check(E, p).severity}, 'error')));
            tc.verifyEqual(volumeOf(E, p, id), -6 * pi / 4 * I.d^2 * 10, 'RelTol', 1e-12);
            q = gbd.cad.edit.toPart(E, p);
            tc.verifyEqual({q.features(end - 1:end).type}, {'Pocket', 'CircPattern'});
            tc.verifyEqual(q.features(end).count, 6);
            tc.verifyEqual(q.features(end).args.of, q.features(end - 1).name);
            % a web in a solid gear brings its hub and rim
            p = gbd.cad.part.gear('gear', struct('z', 60, 'mn', 2, 'alpha_n', 20, 'b', 40), struct('bore', 50));
            E = gbd.cad.edit.fromPart(p);
            tc.verifyEqual({E.items.type}, {'gear', 'bore'});
            E = gbd.cad.edit.add(E, 'web');
            tc.verifyEqual(sort({E.items.type}), sort({'gear', 'bore', 'hub', 'rim', 'web'}));
            tc.verifyEqual(numel(unique({E.items.id})), 5);
            B = gbd.cad.edit.build(E, p);
            ri = p.gear.df / 2 - 6;
            tc.verifyEqual(B.volume_mm3 - p.volume_mm3, -pi * (ri^2 - 40^2) * 30, 'RelTol', 1e-9);
        end

        % ---- the rules
        function testEveryRuleMarksItsItem(tc)
            % what is done to a part, the code and the severity it must raise; the warning
            % stands on the item and says what to do in both languages
            seen = {};
            for c = ruleCases()
                [E, p] = c.make();
                W = gbd.cad.edit.check(E, p);
                k = find(strcmp({W.code}, c.code), 1);
                tc.verifyNotEmpty(k, sprintf('%s: %s', c.code, strjoin({W.code}, ', ')));
                if isempty(k)
                    continue
                end
                tc.verifyEqual(W(k).severity, c.severity, c.code);
                if ~isempty(W(k).field)
                    tc.verifyTrue(any(strcmp({E.items.id}, W(k).field)), c.code);
                    tc.verifyTrue(startsWith(W(k).field, c.item), [c.code ' ' W(k).field]);
                end
                for f = {'msg_tr', 'msg_en', 'action_tr', 'action_en'}
                    s = W(k).(f{1});
                    tc.verifyNotEmpty(s);
                    tc.verifyEmpty([notationLeaks(s), regexp(s, 'NaN|%s', 'match')], [c.code ': ' s]);
                end
                q = gbd.cad.edit.toPart(E, p);
                tc.verifyEqual(isempty(q), any(strcmp({W.severity}, 'error')), c.code);
                seen{end + 1} = c.code; %#ok<AGROW>
            end
            % every warning of the dictionary has its case
            keys = fieldnames(gbd.ui.str('tr'));
            codes = regexp(keys, '^cadedit_w_(\w+)_msg$', 'tokens', 'once');
            codes = cellfun(@(t) t{1}, codes(~cellfun(@isempty, codes)), 'UniformOutput', false);
            tc.verifyEmpty(setdiff(codes, seen), strjoin(setdiff(codes, seen), ', '));
        end

        function testThinnerStepAsksForAStrengthCheck(tc)
            % the design checked 50 x 30 mm: a step of 45 mm is weaker, one of 55 mm is not,
            % and a smaller bore makes up for some of it
            p = partOf('mid_shaft');
            E0 = gbd.cad.edit.fromPart(p);
            codes = @(E) {gbd.cad.edit.check(E, p).code};
            E = gbd.cad.edit.change(E0, 'step3', 'd', 45);
            W = gbd.cad.edit.check(E, p);
            w = W(strcmp({W.code}, 'strength'));
            tc.verifyEqual(w.field, 'step3');
            tc.verifySubstring(w.action_en, 'outer diameter 45 mm and the inner 30 mm');
            tc.verifyFalse(ismember('strength', codes(gbd.cad.edit.change(E0, 'step3', 'd', 55))));
            tc.verifyTrue(ismember('strength_bore', codes(gbd.cad.edit.change(E0, 'bore6', 'd', 35))));
            % 49 x 20 mm has the larger section modulus: (d^4 - d_i^4)/d
            E = gbd.cad.edit.change(gbd.cad.edit.change(E0, 'step3', 'd', 49), 'bore6', 'd', 20);
            tc.verifyGreaterThan((49^4 - 20^4) / 49, (50^4 - 30^4) / 50);
            tc.verifyFalse(any(startsWith(codes(E), 'strength')));
            % a keyway is in the notch factors of the design, a cross hole is not
            tc.verifyFalse(any(startsWith(codes(gbd.cad.edit.add(E0, 'keyway', 'step3')), 'strength')));
            tc.verifyTrue(ismember('strength_hole', codes(gbd.cad.edit.add(E0, 'cross_hole', 'step3'))));
        end

        function testStandardTablesHaveSources(tc)
            for name = {'ring_grooves', 'thread_reliefs', 'centre_holes', 'keys'}
                T = gbd.cad.edit.standard(name{1});
                tc.verifyTrue(all(startsWith(T.source_url, 'https://')), name{1});
                tc.verifyTrue(all(~cellfun(@isempty, regexp(cellstr(T.read_date), '^\d{4}-\d\d-\d\d$', 'once'))), name{1});
            end
            G = gbd.cad.edit.standard('ring_grooves');
            tc.verifyEqual(G.d1([1 end]).', [10 230]);          % no shaft of the app is thinner or thicker
            tc.verifyGreaterThan(diff(G.d1), 0);
            tc.verifyEqual(G.n, 1.5 * (G.d1 - G.d2), 'AbsTol', 0.16);  % the relation of the table
            tc.verifyGreaterThan(G.m, G.s);
            r = G(G.d1 == 50, :);
            tc.verifyEqual([r.s, r.d2, r.m, r.n], [2 47 2.15 4.5]);
            U = gbd.cad.edit.standard('thread_reliefs');
            r = U(U.p == 1.5, :);
            tc.verifyEqual([r.d_minus_dg, r.g1_min, r.g2_max, r.r], [2.3 2.5 4.5 0.8]);
            tc.verifyEqual(U.p([1 end]).', [0.75 3]);
            C = gbd.cad.edit.standard('centre_holes');
            tc.verifyEqual(C.d.', [1 1.6 2 2.5 3.15 4 6.3 10]);  % the preferred sizes
            r = C(C.d == 4, :);
            tc.verifyEqual([r.d_cone, r.t, r.shaft_over, r.shaft_upto], [8.5 7.4 40 80]);
            R = gbd.cad.edit.rule();
            assumed = startsWith(R.source_tr, 'uygulamanın varsayımı: ') & startsWith(R.source_en, 'app assumption: ');
            tc.verifyTrue(all(assumed | startsWith(R.source_url, 'https://')));
            K = gbd.cad.edit.standard('keys');
            tc.verifyEqual([K.d_lo(1), K.d_hi(end)], [8 230]);
            tc.verifyError(@() gbd.cad.edit.rule('nothing'), 'gbd:cad:rule');
        end

        function testDefaultsFollowTheTables(tc)
            % what is added on a listed diameter raises no table warning
            p = partOf('mid_shaft');
            E0 = gbd.cad.edit.fromPart(p);
            for c = {'groove', 'step3'; 'keyway', 'step3'; 'relief', 'step1'}.'
                W = gbd.cad.edit.check(gbd.cad.edit.add(E0, c{:}), p);
                tc.verifyFalse(any(ismember({W.severity}, 'error')), c{1});
                tc.verifyFalse(any(contains({W.code}, {'table', 'ring', 'pitch', 'range'})), c{1});
            end
            W = gbd.cad.edit.check(gbd.cad.edit.add(gbd.cad.edit.fromPart(partOf('gear')), 'keyway'), partOf('gear'));
            tc.verifyEmpty(W, strjoin({W.code}, ', '));
        end

        % ---- undo, project, plan
        function testUndoAndRedo(tc)
            E = gbd.cad.edit.fromPart(partOf('mid_shaft'));
            H = gbd.cad.edit.History(E);
            tc.verifyFalse(H.canUndo || H.canRedo);
            states = {E};
            for k = 1:3
                states{end + 1} = gbd.cad.edit.change(E, 'step3', 'd', 50 + k); %#ok<AGROW>
                push(H, states{end});
                push(H, states{end});                                % the same state once
            end
            tc.verifyEqual(undo(H), states{3});
            tc.verifyEqual(undo(H), states{2});
            tc.verifyEqual(redo(H), states{3});
            push(H, states{4});
            tc.verifyFalse(H.canRedo);
            for k = 1:3
                undo(H);
            end
            tc.verifyEqual(current(H), E);
            tc.verifyEqual(undo(H), E);
            % a hundred steps back, no more
            for k = 1:150
                push(H, gbd.cad.edit.change(E, 'step3', 'd', 60 + k));
            end
            n = 0;
            while H.canUndo
                undo(H);
                n = n + 1;
            end
            tc.verifyEqual(n, 100);
        end

        function testProjectFileRoundTrip(tc)
            % every size and place of an edited list comes back from the text of a project
            for full = {@fullShaft, @fullGear}
                [E, p] = full{1}();
                S = gbd.cad.edit.store([], E, p);
                tools = containers.Map({'cad.partedit'}, {struct('inputs', S)});
                text = gbd.project.encode(struct('language', 'tr', 'design', struct('inputs', struct()), ...
                    'tools', tools, 'ui', struct('lastTool', '')));
                Q = gbd.project.decode(text);
                [F, state] = gbd.cad.edit.load(Q.tools('cad.partedit').inputs, p);
                tc.verifyEqual(state, 'edited');
                tc.verifyEqual(F, E);
            end
            % a list as designed is not kept, one that is no list gives the design's
            tc.verifyEmpty(fieldnames(gbd.cad.edit.store(S, gbd.cad.edit.fromPart(p), p)));
            [F, state] = gbd.cad.edit.load([], p);
            tc.verifyEqual({F, state}, {gbd.cad.edit.fromPart(p), 'none'});
            T = S.(['items_' p.id]);
            T.type{2} = 'wing';
            for bad = {'text', table(1), T}
                [F, state] = gbd.cad.edit.load(struct(['items_' p.id], {bad{1}}), p);
                tc.verifyEqual({F, state}, {gbd.cad.edit.fromPart(p), 'unread'});
            end
        end

        function testChangedDesignIsNoticed(tc)
            [E, p] = fullShaft();
            S = gbd.cad.edit.store([], E, p);
            q = gbd.cad.part.shaft('mid_shaft', struct('d_o', 52, 'd_i', 30, 'stations', struct( ...
                'z0', {0, 150}, 'z1', {22, 176}, 'role', 'journal', 'D_brg', {100, 120}))); 
            [F, state] = gbd.cad.edit.load(S, q);
            tc.verifyEqual(state, 'outdated');
            tc.verifyEqual(F.items, E.items);
            % the teeth are those of the new design
            p = partOf('pinion');
            E = gbd.cad.edit.add(gbd.cad.edit.fromPart(p), 'groove');
            S = gbd.cad.edit.store([], E, p);
            shaft = struct('profile', polygon([10 0; 20 0; 20 142; 10 142]), 'z0', 45);
            q = gbd.cad.part.gear('pinion', struct('z', 33, 'mn', 2, 'alpha_n', 20, 'b', 50), [], struct('shaft', shaft));
            [F, state] = gbd.cad.edit.load(S, q);
            tc.verifyEqual(state, 'outdated');
            I = F.items(strcmp({F.items.type}, 'teeth'));
            tc.verifyEqual([I.d, I.L], [q.gear.da, 50], 'AbsTol', 1e-9);
        end

        function testApplyPutsTheEditedPartInThePlan(tc)
            parts = editParts();
            P = struct('parts', parts, 'findings', struct('code', {}, 'msg_tr', {}, 'msg_en', {}), ...
                'mass', struct());
            P = gbd.cad.partsMass(P);
            tc.verifyEqual(gbd.cad.edit.apply(P, []), P);
            [E, p] = fullShaft();
            S = gbd.cad.edit.store([], E, p);
            broken = gbd.cad.edit.change(gbd.cad.edit.fromPart(parts(2)), 'step1', 'd', 10);
            S = gbd.cad.edit.store(S, broken, parts(2));
            Q = gbd.cad.edit.apply(P, S);
            q = gbd.cad.edit.toPart(E, p);
            tc.verifyEqual(Q.parts(1), q);
            tc.verifyEqual(Q.parts(2:end), parts(2:end));
            tc.verifyEqual({Q.findings.code}, {'edit_left_out'});
            tc.verifyEqual(Q.mass.cad_kg - P.mass.cad_kg, q.mass_kg - p.mass_kg, 'AbsTol', 1e-9);
        end

        function testTextsOfBothLanguages(tc)
            % names, places and sizes of every kind; no id and no raw symbol
            for full = {@fullShaft, @fullGear}
                [E, p] = full{1}();
                for I = E.items
                    d = gbd.cad.edit.describe(E, I);
                    for t = [d.name, d.place, d.size]
                        tc.verifyEmpty([notationLeaks(t{1}), regexp(t{1}, 'NaN|\?|%s', 'match')], t{1});
                    end
                    tc.verifyFalse(isempty(d.name{1}) || isempty(d.size{2}));
                end
                D = gbd.cad.edit.departure(E, p);
                tc.verifyTrue(D.changed);
                tc.verifyEmpty(notationLeaks([D.text_tr ' ' D.text_en]));
            end
            p = partOf('mid_shaft');
            E = gbd.cad.edit.change(gbd.cad.edit.fromPart(p), 'step3', 'd', 45);
            D = gbd.cad.edit.departure(E, p);
            tc.verifySubstring(D.text_tr, 'Kademe 3 Ø50 → Ø45');
            tc.verifySubstring(D.text_en, 'Step 3 Ø50 → Ø45');
            tc.verifyEqual({D.rows.item, D.rows.field}, {'step3', 'd'});
            tc.verifyEqual(D.dmass_kg, -pi / 4 * (50^2 - 45^2) * 113 * 7.85e-6, 'RelTol', 0.01);
        end

        function testDrawing(tc)
            % the section, its sizes and the marks, for a good list and a broken one
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            ax = axes(f);
            for full = {@fullShaft, @fullGear}
                [E, p] = full{1}();
                id = E.items(end).id;
                W = gbd.cad.edit.check(E, p);
                gbd.cad.edit.draw(ax, E, p, W, id, 'tr');
                tc.verifyNotEmpty(findobj(ax, 'Tag', 'section'));
                tc.verifyNotEmpty(findobj(ax, 'Tag', ['mark.' id]));
                n = nnz(ismember({E.items.type}, {'keyway', 'cross_hole'})) + 2 * nnz(strcmp({E.items.type}, 'holes'));
                tc.verifyNumElements(findobj(ax, 'Tag', 'cut'), n);
                h = findobj(ax, 'Tag', ['selected.' id]);
                d = gbd.cad.edit.describe(E, E.items(end));
                tc.verifySubstring(h.String, d.size{1});
                E.items(2).d = NaN;
                gbd.cad.edit.draw(ax, E, p, gbd.cad.edit.check(E, p), id, 'en');
                tc.verifyNotEmpty(findobj(ax, 'Tag', 'section'));
            end
            p = partOf('mid_shaft');
            E = gbd.cad.edit.change(gbd.cad.edit.fromPart(p), 'step3', 'd', 45.5);
            gbd.cad.edit.draw(ax, E, p, gbd.cad.edit.check(E, p), '', 'tr');
            tc.verifyEqual(findobj(ax, 'Tag', 'size.step3').String, 'Ø45,5');
            tc.verifyEqual(findobj(ax, 'Tag', 'length.whole').String, '176');
            % a list with two bores, as a project file may hold it, draws too
            for p = [partOf('gear'), p]
                E = gbd.cad.edit.add(gbd.cad.edit.fromPart(p), 'bore');
                W = gbd.cad.edit.check(E, p);
                tc.verifyTrue(any(strcmp({W.code}, 'twice')));
                gbd.cad.edit.draw(ax, E, p, W, E.items(end).id, 'tr');
            end
        end
    end
end

% ---------------------------------------------------------------- the parts

function p = partOf(id)
P = editParts();
p = P(strcmp({P.id}, id));
end

function [E, p] = fullShaft()
% A keyway, a ring groove, a thread relief and a cross hole on the shaft of 50 mm.
p = partOf('mid_shaft');
E = gbd.cad.edit.fromPart(p);
E = gbd.cad.edit.add(E, 'keyway', 'step3');
E = gbd.cad.edit.add(E, 'groove', 'step5');
E = gbd.cad.edit.add(E, 'relief', 'step1');
E = gbd.cad.edit.add(E, 'cross_hole', 'step3');
E = gbd.cad.edit.change(E, 'cross_hole16', 'z', 107);
end

function [E, p] = fullGear()
% Holes, a keyway and two chamfers in the disc gear.
p = partOf('gear');
E = gbd.cad.edit.fromPart(p);
for type = {'keyway', 'chamfer', 'chamfer', 'holes'}
    E = gbd.cad.edit.add(E, type{1});
end
end

function V = volumeOf(E, p, id)
B = gbd.cad.edit.build(E, p);
V = B.dV(strcmp({E.items.id}, id));
end

function rz = pathOf(seg)
p = cat(3, seg.p);
rz = reshape(p(1, :, :), 2, []).';
end

function seg = polygon(rz)
next = circshift(rz, -1);
for k = size(rz, 1):-1:1
    seg(k) = struct('type', 'line', 'p', [rz(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end

% ---------------------------------------------------------------- the cases of the rules

function C = ruleCases()
% One case per warning: what is done to which part, its severity and the kind of its item.
C = struct('code', {}, 'severity', {}, 'item', {}, 'make', {});
[add, set] = deal(@gbd.cad.edit.add, @gbd.cad.edit.change);
rows = {
    'mid_shaft', 'value',             'error',   'step',     @(E) set(E, 'step3', 'd', NaN)
    'mid_shaft', 'value_zero',        'error',   'keyway',   @(E) set(add(E, 'keyway', 'step3'), 'keyway13', 'z', -1)
    'mid_shaft', 'value_any',         'error',   'keyway',   @(E) set(add(E, 'keyway', 'step3'), 'keyway13', 'a', NaN)
    'mid_shaft', 'number_cross_hole', 'error',   'cross',    @(E) set(add(E, 'cross_hole', 'step3'), 'cross_hole13', 'n', 3)
    'gear',      'number_holes',      'error',   'holes',    @(E) set(add(E, 'holes'), 'holes6', 'n', 1)
    'mid_shaft', 'number_spline',     'error',   'spline',   @(E) set(add(E, 'spline', 'step3'), 'spline13', 'n', 24.5)
    'planet_pin', 'no_step',          'error',   '',         @(E) gbd.cad.edit.remove(E, 'step1')
    'gear',      'no_bore',           'error',   '',         @(E) gbd.cad.edit.remove(E, 'bore2')
    'mid_shaft', 'no_host',           'error',   'fillet',   @(E) set(E, 'fillet8', 'on', 'bore6')
    'mid_shaft', 'no_side',           'error',   'fillet',   @(E) set(E, 'fillet8', 'side', '')
    'mid_shaft', 'twice',             'error',   'chamfer',  @(E) set(add(E, 'chamfer', 'step2', 'start'), 'chamfer13', 'on', 'step1')
    'mid_shaft', 'no_edge',           'error',   'chamfer',  @(E) set(E, 'chamfer7', 'side', 'end')
    'mid_shaft', 'no_root',           'error',   'fillet',   @(E) set(E, 'fillet8', 'side', 'start')
    'mid_shaft', 'chamfer_high',      'error',   'chamfer',  @(E) set(E, 'chamfer7', 'c', 11)
    'mid_shaft', 'fillet_high',       'error',   'fillet',   @(E) set(E, 'fillet8', 'r', 7)
    'pinion',    'fillet_at_teeth',   'error',   'fillet',   @(E) filletAtTeeth(E)
    'mid_shaft', 'fillet_in_relief',  'info',    'fillet',   @(E) add(E, 'relief', 'step1')
    'mid_shaft', 'step_short',        'error',   'step',     @(E) set(E, 'step1', 'L', 1.5)
    'mid_shaft', 'outside',           'error',   'keyway',   @(E) set(add(E, 'keyway', 'step3'), 'keyway13', 'L', 120)
    'mid_shaft', 'overlap',           'error',   'groove',   @(E) set(add(add(E, 'keyway', 'step3'), 'groove', 'step3'), 'groove14', 'z', 60)
    'mid_shaft', 'close',             'warning', 'groove',   @(E) set(add(set(add(E, 'keyway', 'step3'), 'keyway13', 'z', 10), 'groove', 'step3'), 'groove14', 'z', 101)
    'mid_shaft', 'cut_shallow',       'error',   'groove',   @(E) set(add(E, 'groove', 'step3'), 'groove13', 'd', 50)
    'mid_shaft', 'keyway_short',      'error',   'keyway',   @(E) set(add(E, 'keyway', 'step3'), 'keyway13', 'L', 13)
    'mid_shaft', 'keyway_large',      'error',   'keyway',   @(E) set(add(E, 'keyway', 'step3'), 'keyway13', 't', 25)
    'mid_shaft', 'bore_through',      'error',   'step',     @(E) set(E, 'bore6', 'd', 52)
    'mid_shaft', 'wall_step',         'warning', 'step',     @(E) set(E, 'bore6', 'd', 44)
    'pinion',    'wall_teeth',        'warning', 'teeth',    @(E) set(wide(E), boreOf(E), 'd', 50)
    'mid_shaft', 'wall_cut',          'warning', 'groove',   @(E) set(add(E, 'groove', 'step3'), 'bore6', 'd', 39)
    'mid_shaft', 'wall_keyway',       'warning', 'keyway',   @(E) add(E, 'keyway', 'step3')
    'mid_shaft', 'wall_spline',       'warning', 'spline',   @(E) set(add(E, 'spline', 'step3'), 'bore6', 'd', 38)
    'mid_shaft', 'hole_wide',         'error',   'cross',    @(E) set(add(E, 'cross_hole', 'step3'), 'cross_hole13', 'd', 50)
    'mid_shaft', 'hole_large',        'warning', 'cross',    @(E) set(add(E, 'cross_hole', 'step3'), 'cross_hole13', 'd', 13)
    'mid_shaft', 'key_range',         'warning', 'keyway',   @(E) set(add(noFillets(E), 'keyway', 'step3'), 'step3', 'd', 510)
    'mid_shaft', 'key_table',         'warning', 'keyway',   @(E) set(add(E, 'keyway', 'step3'), 'keyway13', 'b', 12)
    'gear',      'key_table_hub',     'warning', 'keyway',   @(E) set(add(E, 'keyway'), 'keyway6', 't', 3)
    'mid_shaft', 'spline_size',       'warning', 'spline',   @(E) set(add(E, 'spline', 'step3'), 'spline13', 'n', 38)
    'mid_shaft', 'length',            'info',    'step',     @(E) set(E, 'step3', 'L', 110)
    'mid_shaft', 'no_shoulder',       'error',   'relief',   @(E) set(add(E, 'relief', 'step1'), 'relief13', 'side', 'start')
    'mid_shaft', 'relief_shape',      'error',   'relief',   @(E) set(add(E, 'relief', 'step1'), 'relief13', 'L', 2)
    'mid_shaft', 'pitch_unknown',     'warning', 'relief',   @(E) set(add(E, 'relief', 'step1'), 'relief13', 'p', 1.4)
    'mid_shaft', 'relief_table',      'warning', 'relief',   @(E) set(add(E, 'relief', 'step1'), 'relief13', 'p', 2)
    'mid_shaft', 'centre_in_bore',    'error',   'centre',   @(E) add(E, 'centre_hole')
    'solid',     'centre_shape',      'error',   'centre',   @(E) set(add(E, 'centre_hole'), 'centre_hole4', 'd2', 27)
    'solid',     'centre_unknown',    'warning', 'centre',   @(E) set(add(E, 'centre_hole'), 'centre_hole4', 'd', 2.2)
    'solid',     'centre_table',      'warning', 'centre',   @(E) set(add(E, 'centre_hole'), 'centre_hole4', 'd2', 5)
    'solid',     'centre_size',       'info',    'centre',   @(E) set(set(set(add(E, 'centre_hole'), 'centre_hole4', 'd', 4), 'centre_hole4', 'd2', 8.5), 'centre_hole4', 't', 7.4)
    'mid_shaft', 'ring_none',         'warning', 'groove',   @(E) set(add(E, 'groove', 'step3'), 'step3', 'd', 51)
    'mid_shaft', 'ring_table',        'warning', 'groove',   @(E) set(add(E, 'groove', 'step3'), 'groove13', 'd', 48)
    'mid_shaft', 'ring_edge',         'warning', 'groove',   @(E) set(add(E, 'groove', 'step5'), 'groove13', 'z', 21)
    'pinion',    'teeth_moved',       'warning', 'teeth',    @(E) set(E, 'step1', 'L', 20)
    'mid_shaft', 'seat_off',          'warning', 'step',     @(E) set(E, 'step1', 'L', 20)
    'mid_shaft', 'seat_size',         'warning', 'step',     @(E) set(E, 'step1', 'd', 52)
    'mid_shaft', 'cut_in_seat',       'warning', 'groove',   @(E) add(E, 'groove', 'step5')
    'planet_pin', 'hole_in_race',     'info',    'cross',    @(E) add(E, 'cross_hole')
    'mid_shaft', 'fillet_at_bearing', 'warning', 'fillet',   @(E) set(E, 'fillet8', 'r', 2)
    'mid_shaft', 'strength',          'warning', 'step',     @(E) set(E, 'step3', 'd', 45)
    'mid_shaft', 'strength_bore',     'warning', 'bore',     @(E) set(E, 'bore6', 'd', 35)
    'mid_shaft', 'strength_hole',     'warning', 'cross',    @(E) add(E, 'cross_hole', 'step3')
    'gear',      'bore_in_teeth',     'error',   'bore',     @(E) set(E, 'bore2', 'd', 230)
    'gear',      'web_alone',         'error',   'web',      @(E) gbd.cad.edit.remove(E, 'rim4')
    'gear',      'web_wide',          'error',   'web',      @(E) set(E, 'web5', 't', 41)
    'gear',      'web_thin',          'warning', 'web',      @(E) set(E, 'web5', 't', 5)
    'gear',      'rim_thin',          'warning', 'rim',      @(E) set(E, 'rim4', 't', 5)
    'sun',       'rim_unused',        'info',    'rim',      @(E) add(E, 'rim')
    'gear',      'hub_in_bore',       'error',   'hub',      @(E) set(E, 'hub3', 'd', 50)
    'gear',      'hub_in_rim',        'error',   'hub',      @(E) set(E, 'hub3', 'd', 225)
    'gear',      'hub_thin',          'warning', 'hub',      @(E) set(E, 'hub3', 'd', 65)
    'sun',       'holes_need_web',    'error',   'holes',    @(E) add(E, 'holes')
    'gear',      'holes_break',       'error',   'holes',    @(E) set(add(E, 'holes'), 'holes6', 'd', 80)
    'gear',      'holes_close',       'warning', 'holes',    @(E) set(add(E, 'holes'), 'holes6', 'd', 46)
    'gear',      'keyway_in_hub',     'error',   'keyway',   @(E) set(add(E, 'keyway'), 'keyway6', 't', 15)
    'gear',      'wall_hub_key',      'warning', 'keyway',   @(E) set(add(E, 'keyway'), 'hub3', 'd', 62)
    'planet',    'keyway_in_race',    'warning', 'keyway',   @(E) add(E, 'keyway')
    'gear',      'bore_size_gear_bore', 'warning', 'bore',   @(E) set(E, 'bore2', 'd', 48)
    'planet',    'bore_size_raceway', 'warning', 'bore',     @(E) set(E, 'bore2', 'd', 42)
    'gear',      'strength_rim',      'warning', 'rim',      @(E) set(E, 'rim4', 't', 5)};
for k = 1:size(rows, 1)
    [id, code, severity, item, edit] = rows{k, :};
    C(k) = struct('code', code, 'severity', severity, 'item', item, 'make', @() made(id, edit));
end
end

function [E, p] = made(id, edit)
if strcmp(id, 'solid')
    p = gbd.cad.part.pin('planet_pin', 28, 60, 0, struct('b', 40));
else
    p = partOf(id);
end
E = edit(gbd.cad.edit.fromPart(p));
end

function E = filletAtTeeth(E)
% A fillet in the corner between the teeth and the step before them.
[E, id] = gbd.cad.edit.add(E, 'fillet');
before = E.items(find(strcmp({E.items.type}, 'teeth')) - 1).id;
E = gbd.cad.edit.change(gbd.cad.edit.change(E, id, 'on', before), id, 'side', 'end');
end

function E = noFillets(E)
E.items = E.items(~strcmp({E.items.type}, 'fillet'));
end

function id = boreOf(E)
id = E.items(strcmp({E.items.type}, 'bore')).id;
end

function E = wide(E)
% Every step thick enough for a large bore, so that the teeth are the thin place.
for k = find(strcmp({E.items.type}, 'step'))
    E.items(k).d = 58.5 + 0.25 * mod(k, 2);
end
E.items = E.items(~ismember({E.items.type}, {'fillet', 'chamfer'}));
end
