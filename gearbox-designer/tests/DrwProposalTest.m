classdef DrwProposalTest < matlab.unittest.TestCase
    %DRWPROPOSALTEST The tolerances, datums and finishes proposed for the parts of a drawing
    %   (gbd.cad.drw.proposals), their check (validateFrame), the bearings of the seats
    %   (seatBearings), the datum letters and the names of the surfaces.
    %
    %   Most tests use small rule files with known numbers (tests/fixtures/drawing/drwtol_*),
    %   the last ones the rule files of the app. The parts come from their builders. The
    %   expected widths are those of ISO 286 at the sizes of the parts: IT5 is 11 µm up to
    %   50 mm, 13 up to 80, 18 up to 180 and 20 up to 250.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M4'}
    end

    methods (Test)

        % ---- rules and their sources
        function testEveryProposalCarriesItsRuleAndSource(tc)
            R = fixtureRules();
            files = struct('fits', R.fits, 'frames', R.gdt, 'classes', R.gdt, 'datums', R.gdt, 'surfaces', R.surface);
            n = 0;
            for p = everyPart()
                T = gbd.cad.drw.proposals(p{1}, R);
                for f = fieldnames(files).'
                    for x = T.(f{1})
                        row = files.(f{1})(files.(f{1}).id == x.ruleId, :);
                        tc.verifyEqual(height(row), 1, x.ruleId);
                        tc.verifyEqual({x.source_tr, x.source_en, x.origin}, ...
                            {char(row.source_tr), char(row.source_en), 'kural'}, x.ruleId);
                        n = n + 1;
                    end
                end
            end
            tc.verifyGreaterThan(n, 50);
        end

        function testNumbersFollowTheSizeOfThePart(tc)
            % carrier: pins 78.75 mm off its axis, bores 61.5 mm long, plates of 227.25 mm;
            % housing: seat 140 mm off, joint face 440 mm across (140 + 165 + 135)
            R = fixtureRules();
            value = @(T, key) itemOf(T.frames, key).value_mm;
            T = gbd.cad.drw.proposals(carrier(), R);
            tc.verifyEqual([value(T, 'carrier/pin_bore_2/position'), value(T, 'carrier/pin_bore_2/parallelism'), ...
                value(T, 'carrier/plate_b/perpendicularity')], [0.013, 0.004, 0.02], 'AbsTol', 1e-15);
            T = gbd.cad.drw.proposals(housing(), R, struct('key', 'housing_front/seat_1/position', 'datums', 'A'));
            tc.verifyEqual([value(T, 'housing_front/seat_1/position'), value(T, 'housing_front/joint/flatness')], ...
                [0.018, 0.04], 'AbsTol', 1e-15);
            T = gbd.cad.drw.proposals(propShaft(), R);               % flange of 220 mm
            tc.verifyEqual(value(T, 'prop_shaft/flange/total_runout'), 0.02, 'AbsTol', 1e-15);
        end

        function testNumbersOfAGearShaft(tc)
            % Ø50: IT5 is 11 µm; the teeth, d = 62/cos 15° = 64.19 mm, class 5: 16 µm; IT6 19 µm
            T = gbd.cad.drw.proposals(pinion(), fixtureRules());
            tc.verifyEqual(columns(T.fits, 'surfaceId', 'class', 'ruleId'), ...
                {'journal_1', 'm5', 'fx_shaft_roller'; 'journal_2', 'k5', 'fx_shaft_ball'});
            tc.verifyEqual(columns(T.frames, 'key', 'value_mm'), {
                'pinion/teeth/circular_runout', 0.016
                'pinion/face_a/circular_runout', 0.019
                'pinion/journal_1/cylindricity', 0.0055
                'pinion/shoulder_1/total_runout', 0.011
                'pinion/journal_2/cylindricity', 0.0055});
            tc.verifyEqual({T.frames.datumRefs}, {{'A-B'}, {'A-B'}, cell(1, 0), {'A-B'}, cell(1, 0)});
            tc.verifyEqual(columns(T.classes, 'key', 'kind', 'class'), {'pinion/teeth/gear_class', 'gear_class', '5'});
            tc.verifyEqual(columns(T.surfaces, 'key', 'Ra'), ...
                {'pinion/teeth/Ra', 0.4; 'pinion/journal_1/Ra', 0.4; 'pinion/journal_2/Ra', 0.4});
            tc.verifyEqual({T.noRule.surfaceId}, {'face_b'});
        end

        function testSurfaceWithoutRuleGetsNoTolerance(tc)
            % the face of the gear is its datum B and has no other rule
            T = gbd.cad.drw.proposals(gear(), fixtureRules());
            tc.verifyFalse(any(startsWith({T.fits.key, T.frames.key, T.surfaces.key}, 'gear/face')));
            tc.verifyEqual(columns(T.noRule, 'surfaceId', 'type'), {'face_a', 'gear_face'; 'face_b', 'gear_face'});
        end

        function testRemovingARuleRemovesTheItem(tc)
            R = fixtureRules();
            before = gbd.cad.drw.proposals(pinion(), R);
            R.gdt(R.gdt.id == "fx_shoulder", :) = [];
            [T, W] = propose(pinion(), R);
            tc.verifyEqual({T.frames.key}, setdiff({before.frames.key}, {'pinion/shoulder_1/total_runout'}, 'stable'));
            tc.verifyEqual({T.noRule.surfaceId}, {'face_b', 'shoulder_1'});
            tc.verifyEqual(T.fits, before.fits);
            tc.verifyEmpty(W);
        end

        function testValueFromItFraction(tc)
            T = gbd.cad.drw.proposals(pinion(), fixtureRules());
            tc.verifyEqual(itemOf(T.frames, 'pinion/journal_1/cylindricity').value_mm, 0.0055, 'AbsTol', 1e-15);
            T = gbd.cad.drw.proposals(ring(), fixtureRules());       % Ø250: IT5 is 20 µm
            tc.verifyEqual(itemOf(T.frames, 'ring/outer/cylindricity').value_mm, 0.01, 'AbsTol', 1e-15);
        end

        % ---- fits
        function testFitByBearingLoadAndDiameter(tc)
            fit = @(d, varargin) gbd.cad.drw.proposals(oneSeat(d, varargin{:}), fixtureRules()).fits;
            tc.verifyEqual(fit(50, 'roller').class, 'm5');
            tc.verifyEqual(fit(50.001, 'roller').class, 'm6');       % a range holds its upper end only
            tc.verifyEqual(fit(120, 'ball').class, 'k5');
            tc.verifyEqual(fit(120, 'roller', 'heavy').class, 'n6');
            tc.verifyEqual(fit(80, 'roller', 'heavy').class, 'm6');  % no heavy row there: the normal one
            % a four-point bearing sits as a ball bearing on its shaft, loose in its housing
            tc.verifyEqual(fit(80, 'qj').class, 'k5');
            T = gbd.cad.drw.proposals(housing(), fixtureRules());
            tc.verifyEqual({T.fits.class}, {'J6', 'K6', 'G6'});
        end

        function testFitThatDependsOnAnUnknownBearing(tc)
            [T, W] = propose(oneSeat(50, ''), fixtureRules());
            tc.verifyEmpty(T.fits);
            tc.verifyEqual({W.code; W.field}, {'bearing_unknown', 'Ra_value'; 'quill/journal_1/fit', 'quill/journal_1/Ra'});
            % the same without the field; a class of the user settles the fit and the finish
            p = oneSeat(50, '');
            p.surfaces = rmfield(p.surfaces, 'bearing');
            [T, W] = propose(p, fixtureRules(), struct('key', 'quill/journal_1/fit', 'class', 'k6'));
            tc.verifyEmpty(W);
            tc.verifyEqual({T.fits.class, T.fits.origin}, {'k6', 'kullanıcı'});
            tc.verifyEqual(T.surfaces.Ra, 0.8);                      % IT6 up to 80 mm
        end

        function testFitOutsideTheDiameters(tc)
            [T, W] = propose(oneSeat(8, 'ball'), fixtureRules());
            tc.verifyEmpty(T.fits);
            w = W(strcmp({W.code}, 'fit_range'));
            tc.verifyEqual(w.field, 'quill/journal_1/fit');
            tc.verifySubstring(w.msg_tr, 'Ø8 mm');
            tc.verifySubstring(w.action_tr, 'Ø10 mm’nin üstüne artırın');
            tc.verifySubstring(w.action_en, 'Increase the diameter above Ø10 mm');
            [T, W] = propose(oneSeat(200.5, 'ball'), fixtureRules());
            tc.verifyEmpty(T.fits);
            tc.verifySubstring(W(1).action_tr, 'en çok Ø200 mm’ye azaltın');
        end

        function testClassForAHoleOrAShaft(tc)
            % the bore of the carrier's hub and the outside of a shaft are both a seat
            R = fixtureRules();
            tc.verifyEqual(itemOf(gbd.cad.drw.proposals(carrier(), R).fits, 'carrier/hub/fit').class, 'H7');
            tc.verifyEqual(itemOf(gbd.cad.drw.proposals(propShaft(), R).fits, 'prop_shaft/seat_1/fit').class, 'k6');
            R.fits.class(R.fits.id == "fx_hub") = "k6";              % a rule for the wrong side
            [T, W] = propose(carrier(), R);
            tc.verifyFalse(any(strcmp({T.fits.key}, 'carrier/hub/fit')));
            tc.verifyEqual({W.code, W.field}, {'fit_class', 'carrier/hub/fit'});
            tc.verifySubstring(W.action_tr, 'büyük harfli');
        end

        % ---- datums
        function testDatumLettersSkipIOQ(tc)
            tc.verifyEqual(strjoin(gbd.cad.drw.datumLetters(17), ''), 'ABCDEFGHJKLMNPRST');
            tc.verifyEqual(numel(gbd.cad.drw.datumLetters(23)), 23);
            tc.verifyError(@() gbd.cad.drw.datumLetters(24), 'gbd:drw:datums');
        end

        function testDatumsOfEachKind(tc)
            R = fixtureRules();
            of = @(p) columns(gbd.cad.drw.proposals(p, R).datums, 'letter', 'surfaceIds', 'kind');
            tc.verifyEqual(of(pinion()), {'A', {'journal_1'}, 'axis'; 'B', {'journal_2'}, 'axis'});
            tc.verifyEqual(of(gear()), {'A', {'bore'}, 'axis'; 'B', {'face_a'}, 'plane'});
            tc.verifyEqual(of(planet()), {'A', {'bore'}, 'axis'; 'B', {'face_a'}, 'plane'});
            tc.verifyEqual(of(ring()), {'A', {'outer'}, 'axis'});
            tc.verifyEqual(of(pin()), {'A', {'seat_a', 'seat_b'}, 'axis'});
            % the ends of three journals, by their place along the axis
            p = propShaft();
            tc.verifyEqual(of(p), {'A', {'journal_1'}, 'axis'; 'B', {'journal_3'}, 'axis'});
            p.surfaces = flip(p.surfaces);
            tc.verifyEqual(of(p), {'A', {'journal_1'}, 'axis'; 'B', {'journal_3'}, 'axis'});
            % the seat on the output axis, not the first of the list
            tc.verifyEqual(of(housing()), {'A', {'seat_2'}, 'axis'; 'B', {'joint'}, 'plane'});
            tc.verifyEqual(of(carrier()), {'A', {'hub'}, 'axis'; 'B', {'plate_b'}, 'plane'});
            T = gbd.cad.drw.proposals(gbd.cad.part.bearing('brg_prop_qj', 80, 120, 24, 'qj'), R);
            for f = fieldnames(T).'
                tc.verifyEmpty(T.(f{1}), f{1});
            end
        end

        function testRelativeNamesGetTheLettersInOrder(tc)
            % a rule file that calls its datums Q and X
            R = fixtureRules();
            mine = R.gdt.part_kind == "carrier";
            for c = {'datums', 'value_arg'}
                rows = mine & (R.gdt.value_rule == "datum" | string(c{1}) == "datums");
                R.gdt.(c{1})(rows) = replace(replace(R.gdt.(c{1})(rows), "A", "Q"), "B", "X");
            end
            T = gbd.cad.drw.proposals(carrier(), R);
            tc.verifyEqual({T.datums.letter}, {'A', 'B'});
            tc.verifyEqual(itemOf(T.frames, 'carrier/pin_bore_2/position').datumRefs, {'A', 'B'});
        end

        function testDatumIsNotTolerancedToItself(tc)
            [T, W] = propose(housing(), fixtureRules());
            tc.verifyEqual({T.frames(strcmp({T.frames.characteristic}, 'coaxiality')).key}, ...
                {'housing_front/seat_3/coaxiality'});
            tc.verifyFalse(any(contains({W.field}, 'seat_2')));
        end

        function testOwnKindBeforeTheRuleForEveryPart(tc)
            T = gbd.cad.drw.proposals(housing(), fixtureRules());
            f = itemOf(T.frames, 'housing_front/joint/flatness');
            tc.verifyEqual({f.ruleId, f.value_mm}, {'fx_joint', 0.04});
            tc.verifyEqual({T.noRule.surfaceId}, {'flange'});
        end

        % ---- frames
        function testFrameWithUndefinedDatumIsNotCreated(tc)
            [T, W] = propose(housing(), fixtureRules());
            tc.verifyFalse(any(strcmp({T.frames.characteristic}, 'position')));
            tc.verifyEqual({W.code, W.field, W.severity}, ...
                {'frame_missing_datum', 'housing_front/seat_1/position', 'warning'});
            tc.verifySubstring(W.msg_tr, 'C datumunu ister');
            tc.verifySubstring(W.action_tr, 'A, B');
            % one journal gives no axis A-B
            p = gbd.cad.part.shaft('quill', shaftSpec(50, {0, 20, 'journal', 100}, 120));
            [T, W] = propose(running(p, {'journal_1', 'ball'}), fixtureRules());
            tc.verifyEqual({T.datums.letter}, {'A'});
            tc.verifyEqual({W.code; W.field}, [repmat({'frame_missing_datum'}, 1, 2); ...
                {'quill/shoulder_1/total_runout', 'quill/flange/total_runout'}]);
            % the user names one that is there
            o = struct('key', 'housing_front/seat_1/position', 'datums', 'A|B');
            [T, W] = propose(housing(), fixtureRules(), o);
            tc.verifyEmpty(W);
            tc.verifyEqual(itemOf(T.frames, o.key).datumRefs, {'A', 'B'});
        end

        function testFormToleranceTakesNoDatum(tc)
            o = struct('key', 'pinion/journal_1/cylindricity', 'datums', 'A');
            [T, W] = propose(pinion(), fixtureRules(), o);
            tc.verifyEqual({W.code, W.field, W.severity}, {'frame_datum_forbidden', o.key, 'error'});
            f = itemOf(T.frames, o.key);
            tc.verifyEqual({f.origin, f.datumRefs}, {'kural', cell(1, 0)});
        end

        function testModifierOnlyOnFeatureOfSize(tc)
            R = fixtureRules();
            o = struct('key', 'housing_front/joint/flatness', 'modifier', 'mmc');
            [T, W] = propose(housing(), R, o);
            w = W(strcmp({W.field}, o.key));
            tc.verifyEqual(w.code, 'frame_modifier');
            tc.verifySubstring(w.action_en, 'position');
            tc.verifyEqual(itemOf(T.frames, o.key).modifier, 'none');
            o.key = 'carrier/pin_bore_1/position';
            [T, W] = propose(carrier(), R, o);
            tc.verifyEmpty(W);
            f = itemOf(T.frames, o.key);
            tc.verifyEqual({f.modifier, f.origin}, {'mmc', 'kullanıcı'});
            o.modifier = 'x';
            [~, W] = propose(carrier(), R, o);
            tc.verifyEqual(W.code, 'frame_modifier');
            % the table of the rules decides
            o.modifier = 'mmc';
            R.frame.size_modifier(R.frame.characteristic == "position") = "forbidden";
            [~, W] = propose(carrier(), R, o);
            tc.verifyEqual(W.code, 'frame_modifier');
        end

        function testFrameCheckOnItsOwn(tc)
            R = fixtureRules();
            T = gbd.cad.drw.proposals(carrier(), R);
            surfaces = carrier().surfaces;
            bore = surfaces(1);
            f = itemOf(T.frames, 'carrier/pin_bore_1/position');
            [ok, W] = gbd.cad.drw.validateFrame(f, T.datums, R.frame, bore);
            tc.verifyTrue(ok);
            tc.verifyEmpty(W);
            cases = {
                'datumRefs', {},         'frame_missing_datum'
                'datumRefs', {'A', 'D'}, 'frame_missing_datum'
                'datumRefs', {'A', 'A'}, 'frame_rule'
                'datumRefs', {'I'},      'frame_rule'
                'value_mm',  0,          'frame_value'
                'modifier',  'M',        'frame_modifier'};
            for k = 1:size(cases, 1)
                g = f;
                g.(cases{k, 1}) = cases{k, 2};
                [ok, W] = gbd.cad.drw.validateFrame(g, T.datums, R.frame, bore);
                tc.verifyFalse(ok, sprintf('case %d', k));
                tc.verifyEqual({W.code, W.field}, {cases{k, 3}, f.key}, sprintf('case %d', k));
            end
            [~, W] = gbd.cad.drw.validateFrame(f, T.datums([]), R.frame, bore);
            tc.verifySubstring(W.action_en, 'no datum');
            % the hub, datum A, to itself
            [~, W] = gbd.cad.drw.validateFrame(f, T.datums, R.frame, surfaces(4));
            tc.verifyEqual({W.code}, {'frame_own_datum'});
        end

        function testValueThatCannotBeEvaluated(tc)
            % a shoulder without a seat beside it, and a ring no IT width is defined for
            p = pinion();
            at = strcmp({p.surfaces.id}, 'shoulder_1');
            [p.surfaces(at).z0, p.surfaces(at).z1] = deal(24);
            [T, W] = propose(p, fixtureRules());
            key = 'pinion/shoulder_1/total_runout';
            tc.verifyFalse(any(strcmp({T.frames.key}, key)));
            tc.verifyEqual({W.code, W.field}, {'frame_value', key});
            [T, W] = propose(p, fixtureRules(), struct('key', key, 'value_mm', 0.02));
            tc.verifyEmpty(W);
            tc.verifyEqual(itemOf(T.frames, key).value_mm, 0.02);
            p = ring();
            p.surfaces(1).d = 3200;
            [T, W] = propose(p, fixtureRules());
            tc.verifyFalse(any(strcmp({T.frames.key}, 'ring/outer/cylindricity')));
            tc.verifyEqual({W.code}, {'frame_value'});
            tc.verifySubstring(W.action_tr, 'azaltın');
        end

        function testRulesOfARollingBearing(tc)
            % the race of a planet on rollers has them, on a plain bearing it has not; unknown
            % gives warnings
            R = fixtureRules();
            keys = {'planet/bore/cylindricity', 'planet/bore/Ra'};
            T = gbd.cad.drw.proposals(planet('roller'), R);
            tc.verifyTrue(all(ismember(keys, {T.frames.key, T.surfaces.key})));
            [T, W] = propose(planet('plain'), R);
            tc.verifyFalse(any(ismember(keys, {T.frames.key, T.surfaces.key})));
            tc.verifyEmpty(W);
            tc.verifyTrue(ismember('bore', {T.noRule.surfaceId}));
            [T, W] = propose(planet(''), R);
            tc.verifyFalse(any(ismember(keys, {T.frames.key, T.surfaces.key})));
            tc.verifyEqual({W.code; W.field}, [{'bearing_unknown', 'bearing_unknown'}; keys]);
        end

        function testBearingsFromThePartPlan(tc)
            % the shaft moved by 40 mm, the housing in the frame of the assembly; the ball
            % bearing of the input shaft stands on its own axis
            [P, shaft] = plan();
            q = gbd.cad.drw.seatBearings(shaft, P);
            seats = startsWith({q.surfaces.type}, 'bearing_seat');
            tc.verifyEqual({q.surfaces(seats).id}, {'journal_1', 'journal_2', 'journal_3'});
            tc.verifyEqual({q.surfaces(seats).bearing}, {'roller', 'roller', 'qj'});
            tc.verifyTrue(all(cellfun(@isempty, [{q.surfaces(~seats).bearing}, {q.surfaces.load}])));
            q = gbd.cad.drw.seatBearings(placed(housing(), [0 0 0]), P);
            tc.verifyEqual({q.surfaces.bearing}, {'qj', 'roller', 'qj', '', ''});
            [~, W] = propose(q, gbd.cad.drw.rules());
            tc.verifyEmpty(W);
            % a bearing with less than half of its width in the seat is none of it
            P.parts(strcmp({P.parts.id}, 'brg_prop_qj')).instances(1).t(3) = 300;
            q = gbd.cad.drw.seatBearings(shaft, P);
            tc.verifyEqual({q.surfaces(seats).bearing}, {'roller', 'roller', ''});
        end

        function testPlanetOnRollersOrPlainBearings(tc)
            P = plan();
            bore = @(p) gbd.cad.drw.seatBearings(p, P).surfaces(1).bearing;
            tc.verifyEqual(bore(planet()), 'roller');
            second = planet();
            second.id = 'planet2';                                   % its stage has no rollers
            tc.verifyEqual(bore(second), 'plain');
        end

        function testLoadClassFromTheDesign(tc)
            % the ratio P/C of the ISO fits page for the same bearings
            res = designCase('M1');
            sets = gbd.calc.fits.designSets(res);
            B = gbd.arch.parts(res).bearings;
            level = @(PC) gbd.calc.fits.seat('bore', 60, 'rotating', 'roller', PC).level;
            PC = arrayfun(@(k) sets(k).values.PC, 1:numel(B));
            rollers = startsWith({B.key}, 'prop_roller');
            tc.assertEqual(nnz(rollers), 2);
            [P, shaft] = plan();
            q = gbd.cad.drw.seatBearings(shaft, P, res);
            seats = find(startsWith({q.surfaces.type}, 'bearing_seat'));
            tc.verifyEqual({q.surfaces(seats).load}, [repmat({level(max(PC(rollers)))}, 1, 2), ...
                {level(PC(strcmp({B.key}, 'prop_QJ')))}]);
            % a selected bearing counts with its own rating
            T = gbd.calc.bearing.catalog();
            T = T(T.type == "cyl_roller", :);
            [C, k] = max(T.C);
            r = strcmp({P.parts.id}, 'brg_prop_roller');
            P.parts(r).bearing.source = 'catalog';
            P.parts(r).bearing.designation = char(T.designation(k));
            q = gbd.cad.drw.seatBearings(shaft, P, res);
            tc.verifyEqual(q.surfaces(seats(1)).load, level(max(arrayfun(@(b) max(b.ref.P), B(rollers))) / C));
        end

        function testBoreOnASplinedShaft(tc)
            % the class of the spline in place of a fit; the bore stays the datum
            R = gbd.cad.drw.rules();
            for c = {gear(), 'gear/bore', 'spline_class_bore'; carrier(), 'carrier/hub', 'spline_class_hub'}.'
                p = c{1};
                [p.surfaces.on] = deal('');
                p.surfaces(strcmp(strcat([p.id '/'], {p.surfaces.id}), c{2})).on = 'spline';
                T = gbd.cad.drw.proposals(p, R);
                tc.verifyFalse(any(strcmp({T.fits.key}, [c{2} '/fit'])), c{2});
                x = itemOf(T.classes, [c{2} '/spline_class']);
                tc.verifyEqual({x.class, x.ruleId}, {'5H', c{3}});
                tc.verifyEqual(T.datums(1).surfaceIds, {extractAfter(c{2}, '/')});
            end
            T = gbd.cad.drw.proposals(propShaft(), R);
            tc.verifyEqual(itemOf(T.classes, 'prop_shaft/spline_1/spline_class').class, '5h');
        end

        function testEveryPartOfADesign(tc, arch)
            % the parts of a real plan: every bearing seat has its bearing, on a shaft one that
            % the plan puts on this shaft; both sides of a spline are a spline; nothing is left
            % out but the place of the input seats in the rear half of M0, which has no seat on
            % the output axis
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            R = gbd.cad.drw.rules();
            left = {};
            on = containers.Map({P.layout.seats.part}, {P.layout.seats.on});
            for p = P.parts
                q = gbd.cad.drw.seatBearings(p, P, res);
                [T, W] = propose(q, R);
                left = [left, strcat({W.code}, {' '}, {W.field})]; %#ok<AGROW>
                if isempty(q.surfaces)
                    continue
                end
                seats = q.surfaces(startsWith({q.surfaces.type}, 'bearing_seat'));
                tc.verifyFalse(any(cellfun(@isempty, [{seats.bearing}, {seats.load}])), p.id);
                tc.verifyEqual(numel(unique({T.fits.key})), numel(T.fits), p.id);
                if any(strcmp(p.kind, {'shaft', 'gear'}))
                    mine = values(on, {P.parts(startsWith({P.parts.id}, 'brg_')).id});
                    tc.verifyEqual(~isempty(seats), ismember(p.id, mine), p.id);
                end
                if any(strcmp({q.surfaces.on}, 'spline'))
                    shaft = P.parts(strcmp({P.parts.id}, on(p.id)));
                    tc.verifyTrue(any(strcmp({shaft.surfaces.type}, 'spline_seat')), p.id);
                    tc.verifyEqual({T.classes(strcmp({T.classes.kind}, 'spline_class')).class}, {'5H'}, p.id);
                end
            end
            want = cell(1, 0);
            if strcmp(arch, 'M0')
                want = strcat('frame_missing_datum housing_rear/seat_', {'1', '2'}, '/position');
            end
            tc.verifyEqual(reshape(left, 1, []), want);
            % the sun and the hub of the carrier sit on splines in M1, the gear on a plain seat
            if strcmp(arch, 'M1')
                carried = {};
                for p = P.parts
                    s = gbd.cad.drw.seatBearings(p, P).surfaces;
                    if ~isempty(s) && any(strcmp({s.on}, 'spline'))
                        carried{end + 1} = p.id; %#ok<AGROW>
                    end
                end
                tc.verifyEqual(sort(carried), {'carrier', 'sun'});
            end
        end

        function testHousingHalfWithoutABearingOnTheOutputAxis(tc)
            % the seat of the ring gear is its datum; beside a bearing seat it is measured from it
            p = housing();
            p.surfaces(3).type = 'ring_seat';
            p.surfaces(3).id = 'ring_seat_1';
            T = gbd.cad.drw.proposals(p);
            tc.verifyEqual(T.datums(1).surfaceIds, {'seat_2'});
            f = itemOf(T.frames, 'housing_front/ring_seat_1/coaxiality');
            tc.verifyEqual({f.value_mm, f.datumRefs}, {0.018, {'A'}});
            p.surfaces([1 2]) = [];
            [T, W] = propose(p);
            tc.verifyEmpty(W);
            tc.verifyEqual({T.datums.letter; T.datums.ruleId}, {'A', 'B'; 'datum_housing_ring', 'datum_housing_joint'});
            tc.verifyEqual({T.frames.key}, {'housing_front/ring_seat_1/cylindricity', 'housing_front/joint/flatness'});
        end

        function testNoteOnTheMakersTables(tc)
            % once per part, on its first bearing fit: a hollow shaft, an aluminium housing; not
            % for a solid shaft, nor for a part without a bearing seat
            R = gbd.cad.drw.rules();
            cases = {pinion(), 'pinion/journal_1/fit', 'içi boş', 'hollow'
                propShaft(), 'prop_shaft/journal_1/fit', 'içi boş', 'hollow'
                housing(), 'housing_front/seat_1/fit', 'alüminyum', 'aluminium'};
            for c = cases.'
                w = notesOf(c{1}, R);
                tc.verifyEqual({w.code, w.field, w.severity}, {'fit_basis', c{2}, 'info'});
                tc.verifySubstring(w.msg_tr, c{3});
                tc.verifySubstring(w.msg_en, c{4});
            end
            spec = shaftSpec(50, {0, 20, 'journal', 100; 60, 80, 'journal', 100}, []);
            spec.d_i = 0;
            solid = running(gbd.cad.part.shaft('quill', spec), {'journal_1', 'ball'; 'journal_2', 'ball'});
            for p = {solid, gear(), carrier()}
                tc.verifyEmpty(notesOf(p{1}, R), p{1}.id);
            end
        end

        % ---- the changes of the user
        function testUserOverrideMarkedAndValidated(tc)
            R = fixtureRules();
            o = struct('key', {'carrier/pin_bore_1/fit', 'carrier/pin_bore_1/position', 'housing_front/joint/Ra'}, ...
                'class', {'N6', '', ''}, 'value_mm', {NaN, 0.02, NaN}, 'Ra', {[], [], 0.8});
            [T, W] = propose(carrier(), R, o);
            tc.verifyEmpty(W);                                       % the third belongs to another part
            f = itemOf(T.fits, o(1).key);
            tc.verifyEqual({f.class, f.origin, f.ruleId}, {'N6', 'kullanıcı', 'fx_pin_bore'});
            tc.verifySubstring(f.source_tr, 'kullanıcı (kural fx_pin_bore yerine)');
            tc.verifySubstring(f.source_en, 'user (in place of rule fx_pin_bore)');
            tc.verifyEqual(itemOf(T.fits, 'carrier/pin_bore_2/fit').class, 'H6');
            tc.verifyEqual(itemOf(T.frames, o(2).key).value_mm, 0.02);
            T = gbd.cad.drw.proposals(housing(), R, o);
            tc.verifyEqual(itemOf(T.surfaces, o(3).key).Ra, 0.8);
            % the value of the rule is no change
            T = gbd.cad.drw.proposals(carrier(), R, struct('key', o(1).key, 'class', 'H6'));
            tc.verifyEqual(itemOf(T.fits, o(1).key).origin, 'kural');
        end

        function testChangeThatIsNotAllowed(tc)
            % the warning on its key, and the rule's value stays
            cases = {
                carrier(), 'carrier/pin_bore_1/fit', 'class', 'k6', 'fit_class', 'H6'            % for a shaft
                carrier(), 'carrier/pin_bore_1/fit', 'class', 'H99', 'fit_class', 'H6'
                pinion(), 'pinion/journal_1/fit', 'class', 'j8', 'fit_class', 'm5'               % not at Ø50
                pinion(), 'pinion/teeth/gear_class', 'class', '12', 'class_value', '5'
                pinion(), 'pinion/teeth/circular_runout', 'value_mm', -1, 'frame_value', 0.016
                pinion(), 'pinion/teeth/circular_runout', 'value_mm', '0.01', 'frame_value', 0.016
                pinion(), 'pinion/teeth/circular_runout', 'value_mm', 0, 'frame_value', 0.016
                pinion(), 'pinion/teeth/circular_runout', 'value_mm', 11, 'frame_value', 0.016
                pinion(), 'pinion/teeth/circular_runout', 'datums', 'none', 'frame_missing_datum', {'A-B'}
                pinion(), 'pinion/teeth/Ra', 'Ra', 51, 'Ra_value', 0.4};
            fields = struct('class', 'class', 'value_mm', 'value_mm', 'datums', 'datumRefs', 'Ra', 'Ra');
            for c = cases.'
                [p, key, what, value, code, stays] = c{:};
                [T, W] = propose(p, fixtureRules(), struct('key', key, what, {value}));
                tc.verifyEqual({W.code, W.field, W.severity}, {code, key, 'error'}, [key ' ' code]);
                item = everyItem(T, key);
                tc.verifyEqual(item.(fields.(what)), stays, key);
                tc.verifyEqual(item.origin, 'kural', key);
            end
        end

        function testOverrideWithMissingDatumRefusedOnItsField(tc)
            o = struct('key', 'carrier/pin_bore_1/position', 'datums', {{'A', 'D'}});
            [T, W] = propose(carrier(), fixtureRules(), o);
            tc.verifyEqual({W.code, W.field, W.severity}, {'frame_missing_datum', o.key, 'error'});
            tc.verifySubstring(W.msg_en, 'the datum D');
            f = itemOf(T.frames, o.key);
            tc.verifyEqual({f.datumRefs, f.origin}, {{'A', 'B'}, 'kural'});
            % the hub is datum A and cannot be measured from it
            o = struct('key', 'carrier/plate_b/perpendicularity', 'datums', 'B');
            [~, W] = propose(carrier(), fixtureRules(), o);
            tc.verifyEqual({W.code}, {'frame_own_datum'});
        end

        function testClassOfTheGearSetsItsRunout(tc)
            % one class lower is a factor of sqrt(2): 11 µm
            o = struct('key', 'pinion/teeth/gear_class', 'class', 4);
            T = gbd.cad.drw.proposals(pinion(), fixtureRules(), o);
            tc.verifyEqual({T.classes.class, T.classes.origin}, {'4', 'kullanıcı'});
            f = itemOf(T.frames, 'pinion/teeth/circular_runout');
            tc.verifyEqual({f.value_mm, f.origin}, {0.011, 'kural'});
        end

        function testRemovedProposalIsListed(tc)
            o = struct('key', 'pinion/journal_1/cylindricity', 'remove', true);
            [T, W] = propose(pinion(), fixtureRules(), o);
            tc.verifyEmpty(W);
            tc.verifyFalse(any(strcmp({T.frames.key}, o.key)));
            tc.verifyEqual({T.removed.key, T.removed.list, T.removed.item.value_mm}, {o.key, 'frames', 0.0055});
            % nothing to warn about either when the rule itself did not hold
            o.key = 'housing_front/seat_1/position';
            [~, W] = propose(housing(), fixtureRules(), o);
            tc.verifyEmpty(W);
        end

        function testChangeOfAProposalThatIsGone(tc)
            o = struct('key', {'pinion/journal_7/fit', 'pinion/teeth/position', 'gear/bore/fit'}, 'remove', true);
            [T, W] = propose(pinion(), fixtureRules(), o);
            tc.verifyEqual({W.code; W.field}, [repmat({'override_unknown'}, 1, 2); {o(1:2).key}]);
            tc.verifyEmpty(T.removed);
        end

        function testChangesSurviveTheProjectFile(tc)
            o = struct('key', {'carrier/pin_bore_1/position', 'carrier/pin_bore_1/fit', 'carrier/hub/fit'}, ...
                'class', {'', 'N6', ''}, 'value_mm', {0.02, NaN, NaN}, 'datums', {{'A', 'B'}, {}, {}}, ...
                'modifier', {'mmc', '', ''}, 'remove', {false, false, true});
            [T, W] = propose(carrier(), fixtureRules(), o);
            [T2, W2] = gbd.cad.drw.proposals(carrier(), fixtureRules(), jsondecode(jsonencode(o)));
            tc.verifyEmpty(W);
            tc.verifyEqual({T.removed.key}, {'carrier/hub/fit'});
            tc.verifyEqual(T2, T);
            tc.verifyEqual(W2, W);
        end

        % ---- texts
        function testSurfacesInWords(tc)
            p = carrier();
            tc.verifyEqual(gbd.cad.drw.surfaceName(p, p.surfaces(3)), {'pim deliği 3', 'pin bore 3'});
            tc.verifyEqual(gbd.cad.drw.surfaceName(p, p.surfaces(4)), {'göbek oturağı', 'hub seat'});
            tc.verifyEqual(gbd.cad.drw.surfaceName(p, p.surfaces(6)), {'omuz, z = 51,25 mm', 'shoulder, z = 51.25 mm'});
            p = pin();
            tc.verifyEqual(gbd.cad.drw.surfaceName(p, p.surfaces(1)), {'pim oturağı, z = 1–10 mm', 'pin seat, z = 1–10 mm'});
        end

        function testBothLanguages(tc)
            % every warning in both languages, without raw names, and an action that says what
            % to write
            R = fixtureRules();
            bad = R;
            bad.gdt = R.gdt(R.gdt.value_rule ~= "datum", :);
            shoulder = pinion();
            shoulder.surfaces(strcmp({shoulder.surfaces.id}, 'shoulder_1')).z0 = 24;
            big = ring();
            big.surfaces(1).d = 3200;
            change = @(key, what, value) struct('key', key, what, {value});
            runs = {
                housing(), R, []
                pinion(), bad, []
                shoulder, R, []
                big, R, []
                planet(''), R, []
                oneSeat(50, ''), R, []
                oneSeat(8, 'ball'), R, []
                oneSeat(201, 'roller'), R, []
                pinion(), R, change('pinion/journal_1/cylindricity', 'datums', 'A')
                pinion(), R, change('pinion/journal_1/cylindricity', 'modifier', 'mmc')
                pinion(), R, change('pinion/journal_1/cylindricity', 'modifier', 'x')
                pinion(), R, change('pinion/journal_1/cylindricity', 'value_mm', 0)
                pinion(), R, change('pinion/journal_1/cylindricity', 'value_mm', 20)
                pinion(), R, change('pinion/journal_1/fit', 'class', 'H7')
                pinion(), R, change('pinion/journal_1/fit', 'class', 'j8')
                carrier(), R, change('carrier/hub/fit', 'class', '7')
                carrier(), R, change('carrier/plate_b/perpendicularity', 'datums', 'B')
                carrier(), R, change('carrier/plate_b/perpendicularity', 'datums', 'A|A')
                pinion(), R, change('pinion/teeth/gear_class', 'class', '0')
                propShaft(), R, change('prop_shaft/spline_1/spline_class', 'class', 'h')
                pinion(), R, change('pinion/teeth/Ra', 'Ra', -1)
                pinion(), R, change('pinion/teeth/nothing', 'Ra', 1)};
            codes = {};
            for r = runs.'
                [~, W] = gbd.cad.drw.proposals(r{:});
                tc.verifyNotEmpty(W, r{1}.id);
                codes = [codes, {W.code}]; %#ok<AGROW>
                for w = W
                    texts = {w.msg_tr, w.msg_en, w.action_tr, w.action_en};
                    tc.verifyFalse(any(cellfun(@isempty, texts)), w.code);
                    tc.verifyNotEqual(w.msg_tr, w.msg_en, w.code);
                    tc.verifyNotEqual(w.action_tr, w.action_en, w.code);
                    tc.verifyEmpty(notationLeaks(strjoin(texts, ' ')), w.code);
                    tc.verifyFalse(contains(strjoin(texts, ' '), '%'), w.code);
                    tc.verifyTrue(any(strcmp(w.severity, {'info', 'warning', 'error'})), w.code);
                end
            end
            tc.verifyEqual(unique(codes), sort({'Ra_value', 'bearing_unknown', 'class_value', 'fit_basis', 'fit_class', 'fit_range', ...
                'frame_datum_forbidden', 'frame_missing_datum', 'frame_modifier', 'frame_own_datum', 'frame_rule', ...
                'frame_value', 'override_unknown'}));
            T = gbd.cad.drw.proposals(pinion(), R);
            tc.verifyEqual({T.frames(1).explain_tr, T.frames(1).explain_en}, {'Deneme gerekçesi', 'Reason of the test'});
        end

        % ---- the rule files of the app
        function testRealRulesOnEveryPart(tc)
            % every kind of part goes through; a warning only names a datum the part has not
            for p = everyPart()
                [T, W] = propose(p{1}, gbd.cad.drw.rules());
                tc.verifyEmpty(W, strjoin(['warnings of' p{1}.id {W.msg_en}], ' | '));
                for f = T.fits
                    tc.verifyNotEmpty(gbd.std.iso286.parseClass(f.class).letter, f.key);
                end
                for f = T.frames
                    tc.verifyTrue(f.value_mm > 0 && f.value_mm < 0.1, f.key);
                    tc.verifyFalse(isempty(f.explain_tr) || isempty(f.explain_en), f.key);
                end
                keys = [{T.fits.key}, {T.frames.key}, {T.classes.key}, {T.surfaces.key}];
                tc.verifyEqual(numel(unique(keys)), numel(keys), p{1}.id);
            end
        end

        function testEveryRealRuleIsUsed(tc)
            % no datum, frame or class row that matches none of the parts
            R = gbd.cad.drw.rules();
            used = {};
            for p = [everyPart(), rarer()]
                T = gbd.cad.drw.proposals(p{1}, R);
                used = [used, {T.datums.ruleId}, {T.frames.ruleId}, {T.classes.ruleId}]; %#ok<AGROW>
            end
            tc.verifyEmpty(setdiff(cellstr(R.gdt.id).', used));
            tc.verifyFalse(any(R.gdt.value_rule == "fixed"), 'a tolerance follows the size of the part');
            tc.verifyEmpty(setdiff(cellstr(R.fits.surface_type(R.fits.role == "proposal")).', surfaceTypes()));
            tc.verifyEmpty(setdiff(cellstr(R.surface.surface_type).', surfaceTypes()));
        end

        function testRealRulesOfABearingSeat(tc)
            % Ø50 k5 for the ball and m5 for the roller bearing (JTEKT, Table 9-4), form IT5/2,
            % shoulder IT5
            T = gbd.cad.drw.proposals(pinion());
            tc.verifyEqual({T.fits.class}, {'m5', 'k5'});
            tc.verifyEqual(itemOf(T.frames, 'pinion/journal_2/cylindricity').value_mm, 0.0055, 'AbsTol', 1e-15);
            f = itemOf(T.frames, 'pinion/shoulder_1/total_runout');
            tc.verifyEqual({f.value_mm, f.datumRefs}, {0.011, {'A-B'}});
            % the housing: loose for the four-point bearing
            T = gbd.cad.drw.proposals(housing());
            tc.verifyEqual({T.fits.class}, {'JS6', 'K6', 'G6'});
        end

        function testGradesAtTheSizesOfTheEarlierStudy(tc)
            % the earlier T700 study had 10, 5, 10, 15, 20 and 20 µm: pins 82 mm off the axis
            % in bores 82 mm long, a plate of 238 mm, seats of 180 mm, a gear seat 146 mm off
            % the output axis and a flange between 180 and 250 mm
            G = gbd.cad.drw.rules().gdt;
            cases = {'pos_pin_bore', 82, 10; 'par_pin_bore', 82, 5; 'perp_carrier_plate', 238, 14
                'coax_housing_seat', 180, 18; 'pos_housing_seat', 146, 18; 'runout_prop_flange', 200, 20};
            for c = cases.'
                q = split(G.value_arg(G.id == c{1}), '/');
                share = max([1, str2double(q(2:end)).']);
                tc.verifyEqual(gbd.std.iso286.it(c{2}, char(q(1))) / share, c{3}, 'AbsTol', 1e-12, c{1});
            end
        end
    end
end

% ---------------------------------------------------------------- rules and results

function R = fixtureRules()
% The rules of the fixtures, read by the app's reader beside its frame rules and sheet.
persistent kept
if isempty(kept)
    here = fileparts(mfilename('fullpath'));
    folder = tempname;
    mkdir(folder);
    clean = onCleanup(@() rmdir(folder, 's'));
    copyfile(fullfile(fileparts(here), 'data', 'drawing', '*.csv'), folder);
    for f = {'fits', 'gdt', 'surface'}
        copyfile(fullfile(here, 'fixtures', 'drawing', ['drwtol_' f{1} '.csv']), fullfile(folder, [f{1} '.csv']));
    end
    kept = gbd.cad.drw.rules(folder);
end
R = kept;
end

function [T, W] = propose(varargin)
% The proposals with their warnings, without the note on the makers' tables.
[T, W] = gbd.cad.drw.proposals(varargin{:});
W = W(~strcmp({W.code}, 'fit_basis'));
end

function w = notesOf(p, R)
[~, w] = gbd.cad.drw.proposals(p, R);
w = w(strcmp({w.code}, 'fit_basis'));
end

function x = itemOf(list, key)
x = list(strcmp({list.key}, key));
assert(isscalar(x), 'No proposal %s.', key);
end

function x = everyItem(T, key)
for f = {'fits', 'frames', 'classes', 'surfaces'}
    at = strcmp({T.(f{1}).key}, key);
    if any(at)
        x = T.(f{1})(at);
    end
end
end

function c = columns(list, varargin)
% The named fields of a struct array as the columns of a cell.
c = cell(numel(list), numel(varargin));
for j = 1:numel(varargin)
    c(:, j) = {list.(varargin{j})};
end
end

function t = surfaceTypes()
t = {};
for p = everyPart()
    if ~isempty(p{1}.surfaces)
        t = [t, {p{1}.surfaces.type}]; %#ok<AGROW>
    end
end
end

% ---------------------------------------------------------------- parts

function P = everyPart()
P = {pinion(), gear(), planet('roller'), ring(), pin(), propShaft(), carrier(), housing(), ...
    gbd.cad.part.bearing('brg_prop_qj', 80, 120, 24, 'qj')};
end

function P = rarer()
% Parts with what the others do not have: bores on a spline, and the housing half that holds
% the ring gear, with and without a bearing seat on the output axis.
P = {gear(), carrier(), housing()};
[P{1}.surfaces.on] = deal('spline');
[P{2}.surfaces.on] = deal('spline');
P{3}.surfaces(3).type = 'ring_seat';
P{4} = P{3};
P{4}.surfaces([1 2]) = [];
end

function p = pinion()
% A gear cut on its shaft of Ø50 between a roller and a ball bearing.
G = struct('z', 31, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'hand', 'right', 'x', 0, 'b', 40, 'mate', '');
rz = [10 0; 25 0; 25 100; 10 100];
next = circshift(rz, -1);
seg = arrayfun(@(k) struct('type', 'line', 'p', [rz(k, :); next(k, :)], 'c', [], 'ccw', false), 1:4);
s = surfacesOf({'journal_1', 'bearing_seat_shaft', 50, 0, 20, [0 0]
    'shoulder_1', 'shoulder', NaN, 20, 20, [0 0]
    'journal_2', 'bearing_seat_shaft', 50, 80, 100, [0 0]});
p = gbd.cad.part.gear('pinion', G, [], struct('shaft', struct('profile', seg, 'z0', 30, 'surfaces', s)));
p = running(p, {'journal_1', 'roller'; 'journal_2', 'ball'});
end

function p = gear()
G = struct('z', 112, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'hand', 'left', 'x', 0, 'b', 40, 'mate', '');
p = gbd.cad.part.gear('gear', G, struct('bore', 50));
end

function p = planet(bearing)
if nargin == 0
    bearing = 'roller';
end
G = struct('z', 31, 'mn', 2.25, 'alpha_n', 20, 'beta', 0, 'hand', 'none', 'x', 0, 'b', 40, 'mate', '');
p = running(gbd.cad.part.gear('planet', G, struct('bore', 50, 'bore_type', 'raceway')), {'bore', bearing});
end

function p = ring()
G = struct('z', 101, 'mn', 2.25, 'alpha_n', 20, 'beta', 0, 'hand', 'none', 'x', 0, 'b', 40, 'mate', '');
p = gbd.cad.part.ring('ring', G, 250);
end

function p = pin()
p = running(gbd.cad.part.pin('planet_pin', 40, 60, 20), {'race', 'roller'});
end

function p = propShaft()
% A spline, a hub, two rollers and a four-point bearing before a flange of 220 mm.
p = gbd.cad.part.shaft('prop_shaft', shaftSpec(80, {0, 20, 'spline', NaN; 30, 70, 'seat', NaN
    80, 100, 'journal', 140; 220, 240, 'journal', 140; 240, 264, 'journal', 140}, 220));
p = running(p, {'journal_1', 'roller'; 'journal_2', 'roller'; 'journal_3', 'qj'});
end

function spec = shaftSpec(d, rows, flange)
% A shaft of the diameter d with a bore of 0.6 d and the stations z0, z1, role, D_brg; flange
% is the diameter of a flange 40 mm past them, [] for none.
spec = struct('d_o', d, 'd_i', 0.6 * d, 'stations', cell2struct(rows, {'z0', 'z1', 'role', 'D_brg'}, 2), ...
    'flange', []);
if ~isempty(flange)
    spec.flange = struct('d', flange, 't', 20, 'z', max([rows{:, 2}]) + 40);
end
end

function p = oneSeat(d, bearing, load)
% A shaft with one journal and nothing else.
p = gbd.cad.newPart('quill', 'shaft');
p.surfaces = surfacesOf({'journal_1', 'bearing_seat_shaft', d, 0, 20, [0 0]});
p = running(p, {'journal_1', bearing});
if nargin > 2
    p.surfaces.load = load;
end
end

function p = carrier()
% Three planets 78.75 mm off the axis between plates 41 mm apart, a hub bore of 80 mm.
s = struct('m', 2.25, 'b', 41, 'ds', 87.75, 'dp', 69.75, 'dr', 227.25, 'brg', struct('d_pin', 40));
p = gbd.cad.part.carrier('carrier', struct('zs', 39, 'zp', 31, 'zr', 101, 'N', 3), s, 80);
end

function p = housing()
% The front half: a seat on the input axis, 140 mm off, then two on the output axis.
zones = struct('z0', 0, 'z1', 400, 'circles', [0 0 300; 0 140 240]);
walls = struct('z', 360, 'seats', [0 140 100 24; 0 0 140 30; 0 0 140 26], 'passes', []);
p = gbd.cad.part.housing('housing_front', struct('half', 'front', 'z0', 160, 'z1', 360, ...
    'joint', 160, 'zones', zones, 'walls', walls));
p = running(p, {'seat_1', 'ball'; 'seat_2', 'roller'; 'seat_3', 'qj'});
end

function [P, shaft] = plan()
% A part plan with the bearings of the propeller shaft, which stands at z = 40 mm, of the
% front housing and of the first stage of planets.
shaft = placed(propShaft(), [0 0 40]);
shaft.surfaces = rmfield(shaft.surfaces, 'bearing');
roller = placed(gbd.cad.part.bearing('brg_prop_roller', 80, 140, 20, 'roller'), [0 0 120; 0 0 260; 0 0 335]);
ball = placed(gbd.cad.part.bearing('brg_prop_qj', 80, 140, 24, 'qj'), [0 0 280; 0 0 305]);
input = placed(gbd.cad.part.bearing('brg_pinion_qj', 50, 100, 24, 'qj'), [0 140 336]);
rollers = placed(gbd.cad.part.bearing('planet_rollers', 40, 50, 30, 'planet_rollers'), [0 0 0]);
P = struct('parts', [shaft, roller, ball, input, rollers]);
end

function p = placed(p, t)
% The part with an instance at each row of t.
for k = size(t, 1):-1:1
    list(k) = struct('name', sprintf('%s.%d', p.id, k), 'R', eye(3), 't', t(k, :), ...
        'explode', [0 0 0], 'phase', 0);
end
p.instances = list;
end

function s = surfacesOf(rows)
s = cell2struct(rows, {'id', 'type', 'd', 'z0', 'z1', 'center'}, 2).';
end

function p = running(p, rows)
% What runs on the surfaces of a part: rows of the id and the kind of the bearing.
[p.surfaces.bearing] = deal('');
for k = 1:size(rows, 1)
    p.surfaces(strcmp({p.surfaces.id}, rows{k, 1})).bearing = rows{k, 2};
end
end
