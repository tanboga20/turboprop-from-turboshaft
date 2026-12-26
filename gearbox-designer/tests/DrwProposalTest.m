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
        % the design cases of the five architectures, and those with plain planet bearings
        design = {'M0', 'M1', 'M2', 'M3', 'M4', 'plain M1', 'plain M2', 'plain M4'}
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
            % carrier: pins 78.75 mm off its axis, bores 63.5 mm long, plates of 227.25 mm;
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
            tc.verifySubstring(w.action_tr, 'Ø10 mm değerinin üstüne çıkar');
            tc.verifySubstring(w.action_en, 'Increase the diameter above Ø10 mm');
            [T, W] = propose(oneSeat(200.5, 'ball'), fixtureRules());
            tc.verifyEmpty(T.fits);
            tc.verifySubstring(W(1).action_tr, 'en çok Ø200 mm olabilir');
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
            tc.verifySubstring(W.action_tr, 'Büyük harfli');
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
            % its face is datum B too, but no frame refers to it
            tc.verifyEqual(of(gear()), {'A', {'bore'}, 'axis'});
            tc.verifyEqual(of(planet()), {'A', {'bore'}, 'axis'});
            tc.verifyEqual(of(ring()), {'A', {'outer'}, 'axis'});
            tc.verifyEqual(of(pin()), {'A', {'seat_a', 'seat_b'}, 'axis'});
            % the ends of three journals, by their place along the axis; the four-point bearing
            % on the last one has radial clearance and does not set the axis
            p = running(propShaft(), {'journal_3', 'roller'});
            tc.verifyEqual(of(p), {'A', {'journal_1'}, 'axis'; 'B', {'journal_3'}, 'axis'});
            p.surfaces = flip(p.surfaces);
            tc.verifyEqual(of(p), {'A', {'journal_1'}, 'axis'; 'B', {'journal_3'}, 'axis'});
            tc.verifyEqual(of(propShaft()), {'A', {'journal_1'}, 'axis'; 'B', {'journal_2'}, 'axis'});
            % the seat on the output axis, not the first of the list
            tc.verifyEqual(of(housing()), {'A', {'seat_2'}, 'axis'});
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
            tc.verifyEqual({T.noRule.surfaceId}, {'flange', 'bolt_holes', 'dowel_holes'});
        end

        % ---- frames
        function testFrameWithUndefinedDatumIsNotCreated(tc)
            [T, W] = propose(housing(), fixtureRules());
            tc.verifyFalse(any(strcmp({T.frames.characteristic}, 'position')));
            tc.verifyEqual({W.code, W.field, W.severity}, ...
                {'frame_missing_datum', 'housing_front/seat_1/position', 'warning'});
            tc.verifySubstring(W.msg_tr, 'C datumuna göre');
            tc.verifySubstring(W.action_tr, 'A, B');
            % one journal gives no axis A-B
            p = gbd.cad.part.shaft('quill', shaftSpec(50, {0, 20, 'journal', 100}, 120));
            [T, W] = propose(running(p, {'journal_1', 'ball'}), fixtureRules());
            tc.verifyEmpty(T.datums);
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
            tc.verifySubstring(W.action_tr, 'küçült');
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
            tc.verifyEqual({q.surfaces.bearing}, {'qj', 'roller', 'qj', '', '', '', ''});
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
                % the axis of the pitch circle, as the teeth have no other cylinder that centres
                d = T.datums(strcmp({T.datums.letter}, 'A'));
                tc.verifyEqual({d.surfaceIds, d.of}, {{extractAfter(c{2}, '/')}, 'PD'});
                tc.verifySubstring(d.explain_en, 'pitch diameter');
                tc.verifyFalse(any(strcmp({T.frames.key}, [c{2} '/cylindricity'])));
            end
            T = gbd.cad.drw.proposals(gear(), R);
            tc.verifyEqual({T.datums.of}, {''});
            T = gbd.cad.drw.proposals(propShaft(), R);
            tc.verifyEqual(itemOf(T.classes, 'prop_shaft/spline_1/spline_class').class, '5h');
        end

        function testEveryPartOfADesign(tc, design)
            % the parts of a real plan: every bearing seat has its bearing, on a shaft one that
            % the plan puts on this shaft; both sides of a spline are a spline. No proposal is
            % left out. Every surface has a tolerance of its form or place, or the rules say why
            % not. Every cylinder in a fit has a class and a roughness
            code = extractAfter(design, strlength(design) - 2);
            if startsWith(design, 'plain')
                res = plainCase(code);
            else
                res = designCase(code);
            end
            P = gbd.cad.partPlan(res);
            R = gbd.cad.drw.rules();
            reasons = R.gdt.explain_en(R.gdt.value_rule == "none");
            on = containers.Map({P.layout.seats.part}, {P.layout.seats.on});
            for p = P.parts
                q = gbd.cad.drw.seatBearings(p, P, res);
                [T, W] = propose(q, R);
                tc.verifyEmpty(W, strjoin([{p.id}, strcat({W.code}, {' '}, {W.field})], ' | '));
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
                tc.verifyTrue(all(ismember({T.noRule.reason_en}, cellstr(reasons))), ...
                    strjoin([{p.id}, {T.noRule.surfaceId}], ' '));
                for s = q.surfaces(~ismember({q.surfaces.id}, {T.noRule.surfaceId}))
                    what = [p.id '/' s.id];
                    frames = T.frames(strcmp({T.frames.surfaceId}, s.id));
                    bolted = strcmp(s.type, 'flange_face') && strcmp(p.kind, 'housing');
                    floating = strcmp(s.type, 'spline_seat') || strcmp(s.on, 'spline');
                    tc.verifyTrue(~isempty(frames) || bolted || floating, [what ': no geometric tolerance']);
                    drilled = ismember(s.type, {'bolt_hole', 'dowel_hole'});      % no rule for their finish
                    tc.verifyEqual(nnz(strcmp({T.surfaces.surfaceId}, s.id)), ~drilled + 0, [what ': roughness']);
                    if drilled
                        class = {T.fits(strcmp({T.fits.surfaceId}, s.id)).class};
                        toBolt = strcmp(s.type, 'bolt_hole') && strcmp(p.kind, 'housing');
                        tc.verifyEqual(unique(class), unique(repmat({'H13'}, toBolt + 0, toBolt + 0)), what);
                    elseif isfinite(s.d) && ~strcmp(s.type, 'gear_teeth') && ~floating
                        tc.verifyEqual(nnz(strcmp({T.fits.surfaceId}, s.id)), 1, [what ': class']);
                    end
                end
                % each datum is drawn because a frame refers to it
                refs = strjoin([{''}, T.frames.datumRefs], '|');
                for d = T.datums
                    tc.verifySubstring(refs, d.letter, p.id);
                end
            end
            % the sun and the hub of the carrier sit on splines in M1, the gear on a plain seat
            if strcmp(design, 'M1')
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

        function testDatumsOfTheHousing(tc)
            % the joint face gives the direction, the seat on the output axis the place, the
            % first seat beside it the turn; a seat takes no frame that refers to itself
            p = twoInputs();
            [T, W] = propose(p);
            tc.verifyEmpty(W);
            tc.verifyEqual(columns(T.datums, 'letter', 'surfaceIds', 'kind'), ...
                {'A', {'joint'}, 'plane'; 'B', {'seat_3'}, 'axis'; 'C', {'seat_1'}, 'axis'});
            refs = @(id, name) itemOf(T.frames, [p.id '/' id '/' name]).datumRefs;
            tc.verifyEqual(refs('seat_1', 'position'), {'A', 'B'});
            tc.verifyEqual(refs('seat_2', 'position'), {'A', 'B', 'C'});
            tc.verifyEqual(refs('seat_3', 'perpendicularity'), {'A'});
            tc.verifyEqual(refs('seat_4', 'coaxiality'), {'A', 'B'});
            f = T.frames(strcmp({T.frames.characteristic}, 'perpendicularity'));
            tc.verifyEqual({f.key, f.value_mm, f.zone}, {[p.id '/seat_3/perpendicularity'], 0.009, 'dia'});
            % with one seat beside the output axis only the holes of the flange refer to C
            T = gbd.cad.drw.proposals(housing());
            tc.verifyEqual({T.datums.letter}, {'A', 'B', 'C'});
            tc.verifyEqual({T.frames(cellfun(@(d) any(strcmp(d, 'C')), {T.frames.datumRefs})).surfaceId}, {'bolt_holes', 'dowel_holes'});
            % the seat of the four-point bearing is a datum only where there is no other
            p = running(housing(), {'seat_2', 'qj'; 'seat_3', 'roller'});
            tc.verifyEqual(gbd.cad.drw.proposals(p).datums(2).surfaceIds, {'seat_3'});
        end

        function testHousingHalfWithoutASeatOnTheOutputAxis(tc)
            % the axis of its first seat is the main one; the note says what the sheet leaves open
            p = housing();
            p.surfaces([2 3]) = [];
            p.surfaces(end + 1) = p.surfaces(1);
            p.surfaces(end).id = 'seat_9';
            [T, W] = propose(p);
            tc.verifyEmpty(W);
            tc.verifyEqual(columns(T.datums, 'letter', 'surfaceIds'), {'A', {'joint'}; 'B', {'seat_1'}});
            tc.verifyEqual({T.frames(strcmp({T.frames.surfaceId}, 'seat_9')).characteristic}, {'cylindricity', 'coaxiality'});
            [~, W] = gbd.cad.drw.proposals(p);
            w = W(strcmp({W.code}, 'housing_halves'));
            tc.verifyEqual({w.field, w.severity}, {'housing_front/seat_1/perpendicularity', 'info'});
            tc.verifySubstring(w.action_en, 'dowel');
            [~, W] = gbd.cad.drw.proposals(carrier());
            tc.verifyFalse(any(strcmp({W.code}, 'housing_halves')));
        end

        function testHousingHalfWithoutABearingOnTheOutputAxis(tc)
            % the seat of the ring gear is its datum; beside a bearing seat it is measured from it
            p = housing();
            p.surfaces(3).type = 'ring_seat';
            p.surfaces(3).id = 'ring_seat_1';
            T = gbd.cad.drw.proposals(p);
            tc.verifyEqual(T.datums(2).surfaceIds, {'seat_2'});
            f = itemOf(T.frames, 'housing_front/ring_seat_1/coaxiality');
            tc.verifyEqual({f.value_mm, f.datumRefs}, {0.018, {'A', 'B'}});
            tc.verifyEqual(itemOf(T.fits, 'housing_front/ring_seat_1/fit').class, 'U6');
            p.surfaces([1 2]) = [];
            [T, W] = propose(p);
            tc.verifyEmpty(W);
            tc.verifyEqual({T.frames.key}, strcat('housing_front/', {'ring_seat_1/cylindricity', ...
                'ring_seat_1/perpendicularity', 'joint/flatness', 'bolt_holes/position', 'dowel_holes/position'}));
            tc.verifyEqual({T.datums.ruleId}, {'datum_housing_joint', 'datum_housing_ring'}); % the holes refer to the seat
        end

        function testAxisOfAShaft(tc)
            % the seats of the two rollers, not that of the four-point bearing with its radial
            % clearance; the ends of a shaft without bearings are its splines
            p = running(pinionOnThree(), {'journal_1', 'qj'; 'journal_2', 'roller'; 'journal_3', 'roller'});
            T = gbd.cad.drw.proposals(p);
            tc.verifyEqual(columns(T.datums, 'letter', 'surfaceIds'), {'A', {'journal_2'}; 'B', {'journal_3'}});
            % IT5/2 at 50 mm for every journal, the datums among them
            for k = 1:3
                f = itemOf(T.frames, sprintf('quill/journal_%d/total_runout', k));
                tc.verifyEqual({f.value_mm, f.datumRefs}, {0.0055, {'A-B'}});
            end
            [T, W] = propose(quill());
            tc.verifyEmpty(W);
            tc.verifyEqual(columns(T.datums, 'letter', 'surfaceIds', 'of'), {'A', {'spline_1'}, 'PD'; 'B', {'spline_2'}, 'PD'});
            f = itemOf(T.frames, 'quill/spline_1/circular_runout');
            tc.verifyEqual({f.value_mm, f.datumRefs}, {0.011, {'A-B'}});
        end

        function testSunCutOnItsFloatingShaft(tc)
            % no bearing and no bore: its one spline is the datum, an outer one of class 5h
            p = sunOnQuill();
            tc.verifyEqual(gbd.cad.drw.ruleKind(p), 'gear_shaft');
            [T, W] = propose(p);
            tc.verifyEmpty(W);
            tc.verifyEqual(columns(T.datums, 'letter', 'surfaceIds', 'of'), {'A', {'spline_1'}, 'PD'});
            tc.verifyEqual(columns(T.frames, 'key', 'datumRefs'), {'sun/teeth/circular_runout', {'A'}});
            tc.verifyEqual({T.classes.class}, {'4', '5h'});
        end

        function testPlanetPinOnRollers(tc)
            % Ø40: H4 in the planet and h4 on the pin, the grades the life of the design counts on
            % (gbd.calc.planetary.compute); the seats are two datums with a common axis; IT3 is 4 µm, IT5/2 5.5 µm
            T = gbd.cad.drw.proposals(pin());
            tc.verifyEqual(columns(T.fits, 'surfaceId', 'class'), {'seat_a', 's6'; 'race', 'h4'; 'seat_b', 's6'});
            tc.verifyEqual(columns(T.datums, 'letter', 'surfaceIds'), {'A', {'seat_a'}; 'B', {'seat_b'}});
            tc.verifyEqual(itemOf(T.frames, 'planet_pin/race/cylindricity').value_mm, 0.004, 'AbsTol', 1e-15);
            f = itemOf(T.frames, 'planet_pin/race/total_runout');
            tc.verifyEqual({f.value_mm, f.datumRefs}, {0.0055, {'A-B'}});
            T = gbd.cad.drw.proposals(planet('roller'));
            tc.verifyEqual({T.fits.class}, {'H4'});
            % both faces of a planet are toleranced, in total run-out
            tc.verifyEqual(nnz(endsWith({T.frames.key}, {'face_a/total_runout', 'face_b/total_runout'})), 2);
        end

        function testPlainPlanetBearing(tc)
            % Ø40 and Ø50 with 1.5 thousandths: 60 and 75 µm. ISO 286: H6 0/+16, e5 -50/-61,
            % f5 -25/-36, d5 -80/-91, so the mean clearances are 63.5, 38.5 and 93.5 µm
            for p = {running(pin(), {'race', 'plain'}), 'e5'; planet('plain'), 'H6'}.'
                [T, W] = propose(p{1});
                tc.verifyEmpty(W);
                id = [p{1}.id '/' p{1}.surfaces(strcmp({p{1}.surfaces.type}, 'raceway')).id];
                tc.verifyEqual(itemOf(T.fits, [id '/fit']).class, p{2});
                tc.verifyEqual(itemOf(T.surfaces, [id '/Ra']).Ra, 0.2);
                f = itemOf(T.frames, [id '/cylindricity']);
                tc.verifyTrue(endsWith(f.ruleId, '_plain'));
                tc.verifyFalse(contains(lower(f.explain_en), 'roller'));
            end
            tc.verifyEqual(gbd.cad.drw.filmClass(50, 0.0015, 'H6'), 'e5');
            tc.verifyEqual(gbd.cad.drw.filmClass(50, 0.0019, 'H6'), 'd5');
            tc.verifyEqual(gbd.cad.drw.filmClass(50, 0.0009, 'H6'), 'f5');
            % the clearance of the design where the surface has it
            p = running(pin(), {'race', 'plain'});
            [p.surfaces.psi] = deal(0.0009);
            tc.verifyEqual(itemOf(gbd.cad.drw.proposals(p).fits, 'planet_pin/race/fit').class, 'f5');
            % near that of the design at every size of a planet bearing
            for d = 20:5:150
                [ES, EI] = gbd.std.iso286.limits(d, 'H6');
                [es, ei] = gbd.std.iso286.limits(d, gbd.cad.drw.filmClass(d, 0.0015, 'H6'));
                tc.verifyEqual((ES + EI - es - ei) / 2 / d, 1.5, 'RelTol', 0.3, sprintf('%d mm', d));
                tc.verifyGreaterThan(EI - es, 0);
            end
        end

        function testALinerAndItsHoleHaveAPressFit(tc)
            % in a real plan: H7 in the casting and x6 on the liner, which hold no bearing; the
            % class of the bearing is on the bore of the liner alone
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            holes = 0;
            for p = P.parts(ismember({P.parts.kind}, {'liner', 'housing'}))
                q = gbd.cad.drw.seatBearings(p, P, res);
                T = gbd.cad.drw.proposals(q);
                classOf = @(s) T.fits(strcmp({T.fits.surfaceId}, s.id)).class;
                for s = q.surfaces
                    switch s.type
                        case 'liner_bore'
                            holes = holes + 1;
                            tc.verifyEqual({classOf(s), s.bearing}, {'H7', ''}, [p.id '/' s.id]);
                        case 'liner_outer'
                            tc.verifyEqual(classOf(s), 'x6', p.id);
                        case 'bearing_seat_housing'
                            tc.verifyEqual(p.kind, 'liner', [p.id '/' s.id]);
                            tc.verifyTrue(any(strcmp(classOf(s), {'K6', 'M6', 'JS6', 'H6'})), [p.id '/' s.id]);
                        case 'ring_gap'
                            tc.verifyEqual({classOf(s), p.kind}, {'H11', 'liner'}, [p.id '/' s.id]);
                    end
                end
            end
            tc.verifyEqual(holes, nnz(strcmp({P.parts.kind}, 'liner')));
        end

        function testSteelPartsStayTightInTheWarmHousing(tc)
            % the ring and the liner against the aluminium that grows more: both at 115 °C, and
            % the expansions of the T700 example [1/K]
            R = gbd.cad.drw.rules();
            cls = @(id) char(R.fits.class(R.fits.id == id));
            loss = (21.5e-6 - 12.3e-6) * (115 - 20) * 1000;           % µm per mm of diameter
            for d = [66 80 81 90 100 120 140 160 186 200 225 250 280 315 355 400 450 500]
                least = @(outside, bore) limitOf(d, outside, 2) - limitOf(d, bore, 1) - loss * d;
                tc.verifyGreaterThan(least(cls('fit_liner_outer'), cls('fit_liner_bore')), 0.5 * d, sprintf('liner %d', d));
                if d > 100
                    tc.verifyGreaterThan(least(cls('fit_ring_seat'), cls('fit_housing_ring')), 0, sprintf('ring %d', d));
                    tc.verifyLessThan(least(cls('fit_ring_seat'), 'T6'), 0, sprintf('T6 is no longer tight, %d', d));
                end
            end
        end

        function testEveryFittedCylinderIsSmoothEnough(tc)
            % the peaks of a surface, about five times Ra, against its cylindricity
            R = gbd.cad.drw.rules();
            for p = [everyPart(), rarer()]
                T = gbd.cad.drw.proposals(p{1}, R);
                for f = T.frames(strcmp({T.frames.characteristic}, 'cylindricity'))
                    Ra = T.surfaces(strcmp({T.surfaces.surfaceId}, f.surfaceId)).Ra;
                    tc.verifyLessThan(5 * Ra, 1000 * f.value_mm, f.key);
                end
            end
        end

        function testFitAboveFiveHundredMillimetres(tc)
            % the class stands on the drawing, a note says that its limits are not calculated
            p = ring();
            p.surfaces(strcmp({p.surfaces.id}, 'outer')).d = 540;
            [T, W] = gbd.cad.drw.proposals(p);
            tc.verifyEqual(itemOf(T.fits, 'ring/outer/fit').class, 'h5');
            tc.verifyEqual({W.code, W.field, W.severity}, {'fit_large', 'ring/outer/fit', 'info'});
            tc.verifyEmpty(notationLeaks(strjoin({W.msg_tr, W.msg_en, W.action_tr, W.action_en}, ' ')));
            p.surfaces(strcmp({p.surfaces.id}, 'outer')).d = 3200;
            [T, W] = gbd.cad.drw.proposals(p);
            tc.verifyEmpty(T.fits);
            tc.verifyTrue(ismember('fit_class', {W.code}));
        end

        function testSurfaceWithoutARuleSaysWhy(tc)
            T = gbd.cad.drw.proposals(pinion());                     % teeth in one piece with the shaft
            tc.verifyEqual({T.noRule.surfaceId}, {'face_a', 'face_b'});
            tc.verifySubstring(T.noRule(1).reason_tr, 'mille tek parçadır');
            tc.verifySubstring(T.noRule(1).reason_en, 'one piece with the shaft');
            T = gbd.cad.drw.proposals(carrier());
            tc.verifyEqual({T.noRule.surfaceId}, {'face_b'});
            f = itemOf(T.frames, 'carrier/plate_a/parallelism');
            tc.verifyEqual(f.datumRefs, {'B'});
            T = gbd.cad.drw.proposals(gear(), fixtureRules());       % a file without a word on it
            tc.verifySubstring(T.noRule(1).reason_en, 'no row for this surface');
            tc.verifySubstring(T.noRule(1).reason_tr, 'satır yok');
        end

        function testNoteOnTheMakersTables(tc)
            % once per part, on its first bearing fit: a hollow shaft, a light housing; not
            % for a solid shaft, nor for a part without a bearing seat
            R = gbd.cad.drw.rules();
            cases = {pinion(), 'pinion/journal_1/fit', 'içi boş', 'hollow'
                propShaft(), 'prop_shaft/journal_1/fit', 'içi boş', 'hollow'
                housing(), 'housing_front/seat_1/fit', 'hafif alaşım', 'light alloy'};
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
            % plates of 10.25 mm, 41 mm and the clearance of 1 mm at both sides apart
            tc.verifyEqual(gbd.cad.drw.surfaceName(p, p.surfaces(6)), {'omuz, z = 53,25 mm', 'shoulder, z = 53.25 mm'});
            p = running(gbd.cad.part.pin('planet_pin', 40, 62, 20), {'race', 'roller'});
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
                'frame_value', 'housing_halves', 'override_unknown'}));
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
                    clearance = strcmp(p{1}.kind, 'housing') && endsWith(f.surfaceId, '_holes');
                    tc.verifyGreaterThan(f.value_mm, 0, f.key);
                    tc.verifyLessThan(f.value_mm, 0.1 + 2 * clearance, f.key);        % that of a hole is its clearance to the bolt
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
                none = R.gdt.id(ismember(R.gdt.explain_en, {T.noRule.reason_en}));
                used = [used, {T.datums.ruleId}, {T.frames.ruleId}, {T.classes.ruleId}, cellstr(none).']; %#ok<AGROW>
            end
            tc.verifyEmpty(setdiff(cellstr(R.gdt.id).', used));
            tc.verifyFalse(any(R.gdt.value_rule == "fixed"), 'a tolerance follows the size of the part');
            tc.verifyEmpty(setdiff(cellstr(R.fits.surface_type(R.fits.role == "proposal")).', surfaceTypes()));
            tc.verifyEmpty(setdiff(cellstr(R.surface.surface_type).', surfaceTypes()));
        end

        function testSplineInsideAShaftHasTheClassOfAHub(tc)
            % the teeth outside are those of a shaft (h), the teeth in the mouth those of a hub (H)
            T = gbd.cad.drw.proposals(coupling());
            tc.verifyEqual({T.classes.surfaceId; T.classes.class}, {'spline_1', 'spline_2'; '5h', '5H'});
            tc.verifyEqual({T.datums.letter; T.datums.of}, {'A', 'B'; 'PD', 'PD'});
        end

        function testRealRulesOfABearingSeat(tc)
            % Ø50 k5 for the ball and m5 for the roller bearing (JTEKT, Table 9-4), form IT5/2,
            % shoulder IT5
            T = gbd.cad.drw.proposals(pinion());
            tc.verifyEqual({T.fits.class}, {'m5', 'k5'});
            tc.verifyEqual(itemOf(T.frames, 'pinion/journal_2/cylindricity').value_mm, 0.0055, 'AbsTol', 1e-15);
            f = itemOf(T.frames, 'pinion/shoulder_1/total_runout');
            tc.verifyEqual({f.value_mm, f.datumRefs}, {0.011, {'A-B'}});
            % the housing: wide open round the four-point bearing, tighter for a roller bearing under a
            % heavy load
            p = housing();
            [p.surfaces(3).type] = deal('ring_gap');
            T = gbd.cad.drw.proposals(p);
            tc.verifyEqual({T.fits.class}, {'JS6', 'K6', 'H11', 'H13'});
            [p.surfaces(1:3).load] = deal('light', 'heavy', 'heavy');
            T = gbd.cad.drw.proposals(p);
            tc.verifyEqual({T.fits.class}, {'JS6', 'M6', 'H11', 'H13'});
            tc.verifyEqual({T.surfaces(1:2).Ra}, {0.8, 0.8});
        end

        function testHolesOfAFlangeArePlacedAsOnePattern(tc)
            % ASME Y14.5-2018, B-3: a bolt hole may be off its place by the hole less the bolt;
            % with the circle of the holes 190 mm across, IT5 of its radius of 95 mm is 0.015 mm
            p = housing();
            T = gbd.cad.drw.proposals(p);
            size = @(name) p.params(strcmp({p.params.name}, name)).value;
            f = itemOf(T.frames, 'housing_front/bolt_holes/position');
            tc.verifyEqual(f.value_mm, size('d_bolt_hole') - size('d_bolt'), 'AbsTol', 1e-12);
            tc.verifyGreaterThan(f.value_mm, 0);
            tc.verifyEqual({f.zone, f.modifier, f.pattern, f.ruleId}, {'dia', 'mmc', 'CZ', 'pos_bolt_hole'});
            tc.verifyEqual(f.datumRefs, {'A', 'B', 'C'});
            f = itemOf(T.frames, 'housing_front/dowel_holes/position');
            tc.verifyEqual({f.modifier, f.pattern}, {'none', 'CZ'});
            p = propShaft();
            p.params(end + 1) = p.params(1);
            [p.params(end).name, p.params(end).value] = deal('flange_circle_d', 190);
            p.surfaces(end + 1) = p.surfaces(1);
            [p.surfaces(end).id, p.surfaces(end).type, p.surfaces(end).d] = deal('bolt_holes', 'bolt_hole', 16);
            f = itemOf(gbd.cad.drw.proposals(p).frames, 'prop_shaft/bolt_holes/position');
            tc.verifyEqual(f.value_mm, 0.015, 'AbsTol', 1e-12);
            tc.verifyEqual({f.modifier, f.pattern, f.datumRefs}, {'none', 'CZ', {'A-B'}});
        end

        function testGradesAtTheSizesOfTheExample(tc)
            % the T700 example had 10, 5, 10, 15, 20 and 20 µm: pins 82 mm off the axis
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
% The proposals with their warnings, without the notes (on the makers' tables, large fits and
% the two halves of the housing).
[T, W] = gbd.cad.drw.proposals(varargin{:});
W = W(~strcmp({W.severity}, 'info'));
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

function x = limitOf(d, cls, side)
% A limit deviation [µm] of an ISO 286 class: side 1 the upper, 2 the lower one.
x = cell(1, 2);
[x{:}] = gbd.std.iso286.limits(d, cls);
x = x{side};
end

function t = surfaceTypes()
t = {};
for p = [everyPart(), rarer()]
    if ~isempty(p{1}.surfaces)
        t = [t, {p{1}.surfaces.type}]; %#ok<AGROW>
    end
end
end

% ---------------------------------------------------------------- parts

function P = everyPart()
P = {pinion(), gear(), planet('roller'), ring(), pin(), propShaft(), carrier(), housing(), plate(), ...
    gbd.cad.part.bearing('brg_prop_qj', 80, 120, 24, 'qj')};
end

function p = plate()
% The plate between two halves of a housing, with a bearing on the output axis.
p = running(gbd.cad.part.plate('housing_mid', struct('z0', 100, 'z1', 110, 'circles', [0 0 240], ...
    'seats', [0 0 120 24 93], 'passes', zeros(0, 3), 'relief', zeros(0, 5), 'wall', [])), {'seat_1', 'roller'});
end

function P = rarer()
% Parts with what the others do not have: bores on a spline, the housing half that holds the
% ring gear, with and without a bearing seat on the output axis, two input axes, a shaft
% without bearings, a planet on a plain bearing with its pin, a bearing liner, one with a shoulder,
% a coupling with a spline in its mouth, a shaft whose flange has holes, and the two rings that go
% with a liner.
P = {gear(), carrier(), housing()};
P{1}.surfaces(strcmp({P{1}.surfaces.id}, 'bore')).on = 'spline';
P{2}.surfaces(strcmp({P{2}.surfaces.id}, 'hub')).on = 'spline';
P{3}.surfaces(3).type = 'ring_seat';
P{4} = P{3};
P{4}.surfaces(2) = [];
liner = gbd.cad.newPart('liner', 'pin');
liner.kind = 'liner';
liner.surfaces = surfacesOf({'outside', 'liner_outer', 110, 0, 24, [0 0]});
hole = twoInputs();
hole.surfaces(end + 1) = hole.surfaces(1);
[hole.surfaces(end).id, hole.surfaces(end).type] = deal('liner_1', 'liner_bore');
lined = liner;
lined.surfaces = surfacesOf({'outside', 'liner_outer', 110, 0, 29, [0 0]; 'bore', 'bearing_seat_housing', 100, 0, 24, [0 0]
    'shoulder', 'gear_face', NaN, 24, 24, [0 0]});
lined.surfaces = [lined.surfaces, surfacesOf({'free', 'ring_gap', 102, 35, 59, [0 0]})];
lined = running(lined, {'bore', 'roller'});
rings = {'retainer', 'spacer'; [], []};
for k = 1:2
    rings{2, k} = gbd.cad.newPart(rings{1, k}, rings{1, k});
    rings{2, k}.surfaces = surfacesOf({'face_a', 'gear_face', NaN, 0, 0, [0 0]; 'face_b', 'gear_face', NaN, 5, 5, [0 0]});
    rings{2, k}.params = struct('name', 'D_out', 'value', 130, 'unit', 'mm', 'source', '');
end
P = [P, {hole, quill(), sunOnQuill(), planet('plain'), running(pin(), {'race', 'plain'}), liner, lined, coupling(), flangeShaft()}, rings(2, :)];
end

function p = flangeShaft()
% A shaft whose flange has six bolt holes and two dowel holes on a circle of 160 mm.
spec = shaftSpec(80, {0, 20, 'spline', NaN; 80, 100, 'journal', 140; 220, 240, 'journal', 140}, 220);
at = @(n, d, turn) [80 * cosd(turn + (0:n - 1).' * 360 / n), 80 * sind(turn + (0:n - 1).' * 360 / n), repmat(d, n, 1)];
spec.flange.holes = at(6, 17, 0);
spec.flange.dowels = at(2, 16, 30);
p = running(gbd.cad.part.shaft('prop_shaft', spec), {'journal_1', 'roller'; 'journal_2', 'roller'});
end

function p = coupling()
p = gbd.cad.part.coupling('coupling', struct('d', 75, 'd_i', 45, 'L', 24, 'arm', 36, 'D_out', 94, 't', 9.5, ...
    'm', 2.5, 'z', 29, 'p', 80, 'crown_R', 6000, 'crown_drop', 0.012, 'angle_max', 0.001));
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
% Three planets 78.75 mm off the axis between plates 43 mm apart, a hub bore of 80 mm.
s = struct('m', 2.25, 'b', 41, 'ds', 87.75, 'dp', 69.75, 'dr', 227.25, 'brg', struct('d_pin', 40));
p = gbd.cad.part.carrier('carrier', struct('zs', 39, 'zp', 31, 'zr', 101, 'N', 3), s, 80);
end

function p = housing()
% The front half: a seat on the input axis, 140 mm off, then two on the output axis.
zones = struct('z0', 0, 'z1', 400, 'circles', [0 0 300; 0 140 240]);
walls = struct('z', 360, 'seats', [0 140 100 24; 0 0 140 30; 0 0 140 26], 'passes', []);
p = gbd.cad.part.housing('housing_front', struct('half', 'front', 'z0', 160, 'z1', 360, ...
    'joint', 160, 'zones', zones, 'walls', walls, 'dowels', true));
p = running(p, {'seat_1', 'ball'; 'seat_2', 'roller'; 'seat_3', 'qj'});
end

function p = twoInputs()
% A front half with seats on two input axes, 140 mm to either side of the output axis.
zones = struct('z0', 0, 'z1', 400, 'circles', [0 0 300; 0 140 240; 0 -140 240]);
walls = struct('z', 360, 'seats', [0 140 100 24; 0 -140 100 24; 0 0 140 30; 0 0 140 26], 'passes', []);
p = gbd.cad.part.housing('housing_front', struct('half', 'front', 'z0', 160, 'z1', 360, ...
    'joint', 160, 'zones', zones, 'walls', walls));
p = running(p, {'seat_1', 'roller'; 'seat_2', 'roller'; 'seat_3', 'roller'; 'seat_4', 'roller'});
end

function p = quill()
% A shaft that floats on a spline at each end.
p = gbd.cad.part.shaft('quill', shaftSpec(45, {0, 30, 'spline', NaN; 120, 160, 'spline', NaN}, []));
end

function p = sunOnQuill()
% A sun in one piece with a shaft that has a spline at its other end.
G = struct('z', 39, 'mn', 2.25, 'alpha_n', 20, 'beta', 0, 'hand', 'none', 'x', 0, 'b', 40, 'mate', '');
S = gbd.cad.part.shaft('sun', shaftSpec(45, {0, 45, 'spline', NaN; 120, 160, 'teeth', NaN}, []));
S.z0 = 120;
p = gbd.cad.part.gear('sun', G, [], struct('shaft', S));
end

function p = pinionOnThree()
% A shaft with a four-point bearing beside one of its two rollers.
p = gbd.cad.part.shaft('quill', shaftSpec(50, {0, 20, 'journal', 100; 20, 40, 'journal', 100; ...
    90, 110, 'journal', 100}, []));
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
