classdef FitsCalcTest < matlab.unittest.TestCase
    %FITSCALCTEST The ISO fits calculator (gbd.calc.fits): the fit of two ISO 286 classes,
    %   the bore and outside diameter bands of bearing rings, the makers' seat suggestions
    %   and the change of a fit with temperature.
    %
    %   Independent checks: the shaft and housing bore deviations of NSK, "For Proper
    %   Handling of Rolling Bearings" (CAT. No. E9010c, Appendix Tables 1 and 2), and the
    %   ring bands and recommended fits of the JTEKT pages 7-1000 (Table 7-3) and 9-4000
    %   (Table 9-4), all read 2026-12-21.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.fits.spec();
            inner = struct('fits_mode', 'inner');
            outer = struct('fits_mode', 'outer');
            bad = struct('field', {'D_mm', 'T_hole_C', 'alpha_shaft', 'hole_class', 'fits_mode', ...
                'ring_class', 'ring_load', 'D_mm'}, ...
                'value', {[], NaN, 1, 'Q7', 'none', 'P9', 'both', 900}, ...
                'set', {[], [], [], [], [], inner, inner, outer});
            verifyCalcBasics(tc, S, @gbd.calc.fits.compute, bad);
        end

        function testIsoFits(tc)
            F = gbd.calc.fits.fit(50, 'H7', 'g6', []);
            tc.verifyEqual([F.ES F.EI F.es F.ei], [25 0 -9 -25]);
            tc.verifyEqual([F.Pmax F.Pmin], [50 9]);
            tc.verifyEqual(F.kind, 'clearance');
            F = gbd.calc.fits.fit(50, 'H7', 's6', []);
            tc.verifyEqual([F.Pmax F.Pmin], [-18 -59]);
            tc.verifyEqual(F.kind, 'interference');
            F = gbd.calc.fits.fit(50, 'H7', 'k6', []);
            tc.verifyEqual([F.Pmax F.Pmin], [23 -18]);
            tc.verifyEqual(F.kind, 'transition');
            % a smallest clearance of zero is still a clearance fit
            tc.verifyEqual(gbd.calc.fits.fit(50, 'H7', 'h6', []).kind, 'clearance');
            % the page gives the same numbers
            out = computeWith(struct('shaft_class', 's6', 'fit_wanted', 'interference'));
            tc.verifyEqual(checkOf(out, 'fit_kind').state, 'pass');
            tc.verifyEqual([rowValue(out, 'Pmax'), rowValue(out, 'Pmin')], [-18 -59]);
        end

        function testAnotherKindThanWanted(tc)
            % the action names a deviation that is enough and a class that gives the kind
            cases = {
                's6', 'clearance',    'en çok',   'at most',  '0'     % es at most EI
                'g6', 'interference', 'en az',    'at least', '25'    % ei at least ES
                'g6', 'transition',   'üstünde',  'above',    '0'     % es above EI
                's6', 'transition',   'altında',  'below',    '25'    % ei below ES
                };
            for k = 1:size(cases, 1)
                [cls, wanted, tr, en, bound] = cases{k, :};
                what = [cls ' ' wanted];
                out = computeWith(struct('shaft_class', cls, 'fit_wanted', wanted));
                tc.verifyEqual(checkOf(out, 'fit_kind').state, 'finding', what);
                w = out.warnings(strcmp({out.warnings.code}, 'fits_kind_missed'));
                tc.assertNumElements(w, 1, what);
                tc.verifySubstring(w.action_tr, tr);
                tc.verifySubstring(lower(w.action_en), en);
                tc.verifySubstring(w.action_en, [' ' bound ' µm']);
                named = regexp(w.action_en, 'that does this: (\w+)\.', 'tokens', 'once');
                tc.assertNotEmpty(named, what);
                out = computeWith(struct('shaft_class', named{1}, 'fit_wanted', wanted));
                tc.verifyEqual(checkOf(out, 'fit_kind').state, 'pass', [what ' -> ' named{1}]);
            end
        end

        function testTheSummarySaysTheKindTheAmountAndTheVerdict(tc)
            % each amount a positive number under its own word; then whether that suits what
            % is wanted, or the ring and its load
            said = @(out) {out.summary_tr, out.summary_en};
            verifySays(tc, said(computeWith(struct())), {'Ø50 H7/g6', 9, 50, struct('tr', 'boşluklu', 'en', 'clearance fit'), ...
                struct('tr', 'İstenen de budur', 'en', 'the fit wanted')});
            out = computeWith(struct('shaft_class', 's6'));
            verifySays(tc, said(out), {18, 59, struct('tr', 'kalındır', 'en', 'thicker'), ...
                struct('tr', 'istenen boşluklu', 'en', 'a clearance fit is wanted')});
            tc.verifyFalse(contains(out.summary_tr, '-'), 'no negative amount in the sentence');
            verifySays(tc, {out.headline.label_tr, out.headline.label_en}, {struct('tr', 'eksi', 'en', 'negative')});
            % the line on the page: a sentence for each case, without a sign
            tc.verifyEqual(out.headline.line_tr, 'En gevşek durumda bile 18 µm sıkılık kalıyor');
            tc.verifyEqual(out.headline.line_en, 'Even in the loosest pair an interference of 18 µm remains');
            loose = computeWith(struct());
            tc.verifyEqual(loose.headline.line_tr, 'En gevşek durumda 50 µm boşluk kalıyor');
            tc.verifyEqual(loose.headline.line_en, 'In the loosest pair a clearance of 50 µm remains');
            out = computeWith(struct('shaft_class', 'k6', 'fit_wanted', 'transition'));
            verifySays(tc, said(out), {rowValue(out, 'Pmax'), -rowValue(out, 'Pmin'), struct('tr', 'ara geçme', 'en', 'transition')});
            in = struct('fits_mode', 'inner', 'D_mm', 40, 'shaft_class', 'k5');
            verifySays(tc, said(computeWith(in)), {2, 21, 'k5', struct('tr', 'uygundur', 'en', 'suits')});
            in.shaft_class = 'g6';
            verifySays(tc, said(computeWith(in)), {struct('tr', 'fazla gevşektir', 'en', 'too loose')});
        end

        function testEveryInputSaysWhatItIs(tc)
            for d = gbd.calc.fits.spec().inputs
                tc.verifyNotEmpty(gbd.calc.helpText('calc.fits', d, 'tr'), d.id);
                tc.verifyNotEmpty(gbd.calc.helpText('calc.fits', d, 'en'), d.id);
            end
        end

        function testClassesOfThePageAgreeWithTheMakersTable(tc)
            % two sizes per class: NSK, Appendix Tables 1 and 2 ([upper lower])
            cases = {
                40, 'js5', [5.5 -5.5], 100, 'js5', [7.5 -7.5], 40, 'k5', [13 2], 75, 'k5', [15 2]
                40, 'm5', [20 9], 75, 'm5', [24 11], 45, 'n6', [33 17], 75, 'n6', [39 20]
                40, 'j5', [6 -5], 75, 'j5', [6 -7], 45, 'p6', [42 26], 100, 'p6', [59 37]
                90, 'J6', [16 -6], 45, 'J6', [10 -6], 90, 'J7', [22 -13], 45, 'J7', [14 -11]
                90, 'K6', [4 -18], 45, 'K6', [3 -13], 90, 'M6', [-6 -28], 45, 'M6', [-4 -20]
                90, 'N6', [-16 -38], 45, 'N6', [-12 -28], 90, 'N7', [-10 -45], 45, 'N7', [-8 -33]
                90, 'P7', [-24 -59], 45, 'P7', [-17 -42], 90, 'M7', [0 -35], 45, 'G6', [25 9]
                };
            cases = [cases(:, 1:3); cases(:, 4:6); cases(:, 7:9); cases(:, 10:12)];
            for k = 1:size(cases, 1)
                [u, l] = gbd.std.iso286.limits(cases{k, 1}, cases{k, 2});
                tc.verifyEqual([u l], cases{k, 3}, sprintf('%s at %g mm', cases{k, 2}, cases{k, 1}));
            end
            % every class the page offers is defined at a common size
            S = gbd.calc.fits.spec();
            for id = {'hole_class', 'shaft_class'}
                d = S.inputs(strcmp({S.inputs.id}, id{1}));
                for c = reshape(d.choices, 1, [])
                    [u, l] = gbd.std.iso286.limits(60, c{1});
                    tc.verifyGreaterThan(u, l, c{1});
                end
            end
        end

        function testTemperatureOpensAnAluminiumSeat(tc)
            % a steel ring in an aluminium housing, both at 100 °C: the play grows by
            % D (alpha_hole - alpha_shaft) dT = 90 mm x 9e-6 x 80 = 64.8 µm
            r = gbd.calc.fits.ring(90, 'outside', 'Normal');
            dT = struct('T_hole', 100, 'T_shaft', 100, 'alpha_hole', 21.5e-6, 'alpha_shaft', 12.5e-6);
            cold = gbd.calc.fits.fit(90, 'K7', [r.upper r.lower], []);
            hot = gbd.calc.fits.fit(90, 'K7', [r.upper r.lower], dT);
            tc.verifyEqual([cold.Pmax cold.Pmin], [25 -25]);
            tc.verifyEqual([hot.Pmax hot.Pmin] - [cold.Pmax cold.Pmin], [64.8 64.8], 'AbsTol', 1e-9);
            tc.verifyEqual([hot.P20max hot.P20min], [cold.Pmax cold.Pmin]);
            tc.verifyEqual({cold.kind, hot.kind}, {'transition', 'clearance'});
            % each part at its own temperature: a warm shaft in a cold hub tightens
            dT = struct('T_hole', 20, 'T_shaft', 120, 'alpha_hole', 12e-6, 'alpha_shaft', 12e-6);
            F = gbd.calc.fits.fit(50, 'H7', 'g6', dT);
            tc.verifyEqual([F.Pmax F.Pmin], [50 9] - 60, 'AbsTol', 1e-9);
            % the page: a finding in aluminium, not in steel; the limit is the play of G7,
            % 47 + 15 µm
            in = struct('fits_mode', 'outer', 'ring_class', 'Normal', 'D_mm', 90, 'hole_class', 'K7', ...
                'ring_load', 'stationary', 'T_hole_C', 100, 'T_shaft_C', 100, 'alpha_hole', 21.5e-6);
            out = computeWith(in);
            c = checkOf(out, 'ring_play');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual([c.value c.limit], [89.8 62], 'AbsTol', 1e-9);
            w = out.warnings(strcmp({out.warnings.code}, 'fits_ring_play'));
            tc.verifyEqual(w.field, 'hole_class');
            verifySays(tc, {w.action_tr, w.action_en}, {'ES', struct('tr', 'en çok', 'en', 'at most')});
            tc.verifyTrue(any(strcmp({out.warnings.code}, 'fits_kind_changes')));
            % the makers' JS6 would be looser still: it is not recommended here
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'fits_seat')));
            in.alpha_hole = 12.5e-6;
            out = computeWith(in);
            tc.verifyEqual(checkOf(out, 'ring_play').state, 'pass');
            tc.verifyTrue(any(strcmp({out.warnings.code}, 'fits_seat')));
        end

        function testRingBands(tc)
            file = fullfile(root(), 'data', 'bearing_tolerances.csv');
            T = gbd.lib.readLibrary(file, {'d_lo', 'd_hi', 'upper_um', 'lower_um'});
            tc.verifyTrue(all(startsWith(T.source_url, 'https://')));
            tc.verifyTrue(all(strlength(T.read_date) == 10));
            for side = ["bore", "outside"]
                for cls = ["Normal", "P6", "P5"]
                    t = T(T.side == side & T.class == cls, :);
                    what = char(side + " " + cls);
                    tc.verifyEqual(t.d_lo(1), 0, what);
                    tc.verifyEqual(t.d_hi(end), 500, what);
                    tc.verifyEqual(t.d_lo(2:end), t.d_hi(1:end - 1), what);
                    tc.verifyTrue(all(t.upper_um == 0 & t.lower_um < 0), what);
                    tc.verifyTrue(all(diff(t.lower_um) <= 0), what);
                end
                % a finer class is never wider
                w = @(c) T.lower_um(T.side == side & T.class == c);
                tc.verifyTrue(all(w("P5") > w("P6") & w("P6") > w("Normal")), char(side));
            end
            % both diameters run downwards from the nominal size; a step holds its upper end
            r = gbd.calc.fits.ring(50, 'bore', 'Normal');
            tc.verifyEqual([r.upper r.lower r.d_lo r.d_hi], [0 -12 30 50]);
            tc.verifyEqual(gbd.calc.fits.ring(50.01, 'bore', 'Normal').lower, -15);
            tc.verifyEqual(gbd.calc.fits.ring(75, 'bore', 'P5').lower, -9);
            tc.verifyEqual(gbd.calc.fits.ring(90, 'outside', 'P6').lower, -13);
            % beyond the table there is no band
            tc.verifyTrue(isnan(gbd.calc.fits.ring(600, 'bore', 'Normal').lower));
        end

        function testRingOnAShaftIsTighterThanInAnHHole(tc)
            % k5 on Ø40: 2 to 25 µm of interference with a Normal bore (0/-12), a
            % transition fit in an H7 hole (0/+25)
            in = struct('fits_mode', 'inner', 'ring_class', 'Normal', 'D_mm', 40, 'shaft_class', 'k5');
            out = computeWith(in);
            tc.verifyEqual([rowValue(out, 'Pmax'), rowValue(out, 'Pmin')], [-2 -25]);
            tc.verifyEqual([rowValue(out, 'PHmax'), rowValue(out, 'PHmin')], [23 -13]);
            tc.verifyEqual(checkOf(out, 'ring_tight').state, 'pass');
            w = out.warnings(strcmp({out.warnings.code}, 'fits_ring_band'));
            tc.verifyNumElements(w, 1);
            tc.verifyEqual(w.severity, 'info');
            tc.verifySubstring(w.msg_en, [char(8722) '12']);        % the minus sign of the texts
            % the page starts with class P5, in which the bearings of a gearbox are ordered:
            % its bore (0/-8) takes 4 µm off the tightest pair
            out = computeWith(rmfield(in, 'ring_class'));
            tc.verifyEqual([rowValue(out, 'Pmax'), rowValue(out, 'Pmin')], [-2 -21]);
            tc.verifyEqual(checkOf(out, 'ring_tight').state, 'pass');
        end

        function testRingLoadCases(tc)
            % a rotating load: the mean fit is judged; play in the loosest pair is a warning
            in = struct('fits_mode', 'inner', 'ring_class', 'Normal', 'D_mm', 40, 'shaft_class', 'js5', 'PC', 0.03);
            out = computeWith(in);
            c = checkOf(out, 'ring_tight');
            tc.verifyEqual(c.state, 'pass');
            tc.verifyEqual(c.value, -6);
            % js5 is the class recommended for the light load: a note, no other class
            w = out.warnings(strcmp({out.warnings.code}, 'fits_loosest_pair'));
            tc.verifyEqual(w.severity, 'info');
            tc.verifySubstring(w.action_en, '(js5)');
            tc.verifySubstring(w.action_tr, 'Bir şey yapman gerekmez');
            tc.verifyEmpty(suggested(out, 'js5'));
            % g6 slides: a finding that names a class that holds
            in.shaft_class = 'g6';
            out = computeWith(in);
            tc.verifyEqual(checkOf(out, 'ring_tight').state, 'finding');
            w = out.warnings(strcmp({out.warnings.code}, 'fits_ring_slack'));
            tc.verifyEqual(w.field, 'shaft_class');
            tc.verifySubstring(w.action_tr, 'daha kalın');
            tc.verifySubstring(w.action_tr, 'js5');
            tc.verifySubstring(w.action_en, 'thicker');
            in.shaft_class = 'k5';
            tc.verifyEqual(checkOf(computeWith(in), 'ring_tight').state, 'pass');
            % the same class is no finding for a ring that stands to the load
            in.shaft_class = 'g6';
            in.ring_load = 'stationary';
            tc.verifyEqual(checkOf(computeWith(in), 'ring_play').state, 'pass');
        end

        function testNoClassIsSuggestedAndThenRejected(tc)
            % every class the page suggests: one class in all its messages, and the page
            % with that class entered passes its check and asks for no other
            shafts = {'f7', 'g6', 'h5', 'js5', 'k5', 'm6', 'r6'};
            holes = {'F7', 'G7', 'H7', 'JS6', 'K6', 'M7', 'P7'};
            n = 0;
            for D = [10 30 55 90 150 250 450]
                for PC = [0 0.03 0.08 0.2]
                    for kind = {'ball', 'roller'}
                        for load = {'rotating', 'stationary'}
                            for mode = {'inner', 'outer'}
                                n = n + trySeats(tc, struct('fits_mode', mode{1}, 'D_mm', D, ...
                                    'PC', PC, 'brg_kind', kind{1}, 'ring_load', load{1}), shafts, holes);
                            end
                        end
                    end
                end
            end
            % an aluminium housing at 100 °C, where some recommended classes come loose
            for PC = [0.03 0.2]
                for load = {'rotating', 'stationary'}
                    n = n + trySeats(tc, struct('fits_mode', 'outer', 'D_mm', 90, 'PC', PC, ...
                        'brg_kind', 'ball', 'ring_load', load{1}, 'T_hole_C', 100, 'T_shaft_C', 100, ...
                        'alpha_hole', 21.5e-6), shafts, holes);
                end
            end
            tc.verifyGreaterThan(n, 300);
        end

        function testNoSeatInTheTablesIsSaid(tc)
            for c = {250, 0.02; 300, 0.08}'
                out = computeWith(struct('fits_mode', 'inner', 'D_mm', c{1}, 'shaft_class', 'n6', 'PC', c{2}));
                w = out.warnings(strcmp({out.warnings.code}, 'fits_no_seat'));
                tc.assertNumElements(w, 1);
                tc.verifyEqual(w.severity, 'info');
            end
            out = computeWith(struct('fits_mode', 'inner', 'D_mm', 250, 'shaft_class', 'n6', 'PC', 0.08));
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'fits_no_seat')));
        end

        function testBearingWithoutLoadIsLight(tc)
            % the QJ bearings of a design with spur stages carry no thrust: P/C is 0, not 1
            sets = gbd.calc.fits.designSets(designCase('M3'));
            P = gbd.arch.parts(designCase('M3')).bearings;
            idle = find(arrayfun(@(b) max(b.ref.P) == 0, P));
            tc.assertGreaterThanOrEqual(numel(idle), 2);
            for k = reshape(idle, 1, [])
                v = sets(k).values;
                tc.verifyEqual({v.PC, v.shaft_class}, {0, 'js5'}, P(k).key);
                out = gbd.calc.fits.compute(withSet(gbd.calc.fits.spec(), sets(k)));
                tc.verifyFalse(any(strcmp({out.warnings.code}, 'fits_no_heavy_row')));
            end
        end

        function testSuggestedClassesHold(tc)
            % every seat of the table, at a size inside its row with a ring of class Normal
            % and of class P5 at 20 °C, passes the check of its own load case
            T = gbd.lib.readLibrary(fullfile(root(), 'data', 'bearing_seats.csv'), {'d_lo', 'd_hi'});
            tc.verifyTrue(all(startsWith(T.source_url, 'https://')));
            level = struct('light', 0.03, 'normal', 0.08, 'heavy', 0.2);
            for k = 1:height(T)
                d = (T.d_lo(k) + T.d_hi(k)) / 2;
                PC = level.(T.level(k));
                S = gbd.calc.fits.seat(char(T.side(k)), d, char(T.load(k)), char(T.type(k)), PC);
                tc.verifyEqual({S.class, S.level, S.exact}, {char(T.class(k)), char(T.level(k)), true});
                in = struct('D_mm', d, 'ring_load', char(T.load(k)), 'brg_kind', char(T.type(k)), 'PC', PC);
                if T.side(k) == "bore"
                    in.fits_mode = 'inner';
                    in.shaft_class = S.class;
                else
                    in.fits_mode = 'outer';
                    in.hole_class = S.class;
                end
                id = 'ring_play';
                if T.load(k) == "rotating"
                    id = 'ring_tight';
                end
                for class = {'Normal', 'P5'}
                    in.ring_class = class{1};
                    out = computeWith(in);
                    where = sprintf('row %d, %s', k, class{1});
                    tc.verifyEqual(checkOf(out, id).state, 'pass', where);
                    tc.verifyFalse(any(strcmp({out.warnings.code}, 'fits_seat')), where);
                end
            end
        end

        function testSeat(tc)
            % JTEKT, Table 9-4 (1): the steps of the load, 5 and 10 % of C
            s = @(PC) gbd.calc.fits.seat('bore', 75, 'rotating', 'roller', PC);
            tc.verifyEqual({s(0.05).level, s(0.051).level, s(0.10).level, s(0.101).level}, ...
                {'light', 'normal', 'normal', 'heavy'});
            tc.verifyEqual({s(0.05).class, s(0.08).class, s(0.12).class}, {'k5', 'm5', 'n6'});
            % without a load the normal one
            tc.verifyEqual(gbd.calc.fits.seat('bore', 75, 'rotating', 'roller').level, 'normal');
            % no row for a heavily loaded ball bearing: the row of the normal load, marked
            S = gbd.calc.fits.seat('bore', 45, 'rotating', 'ball', 0.2);
            tc.verifyEqual({S.class, S.exact, S.level}, {'k5', false, 'heavy'});
            out = computeWith(struct('fits_mode', 'inner', 'D_mm', 45, 'shaft_class', 'k5', 'PC', 0.2));
            tc.verifyEqual({warningsOn(out, 'PC').code}, {'fits_no_heavy_row'});
            % beyond the tables nothing is suggested
            tc.verifyEqual(gbd.calc.fits.seat('bore', 450, 'rotating', 'ball', 0.08).class, '');
            tc.verifyEqual(gbd.calc.fits.seat('outside', 90, 'rotating', 'ball', 0.08).class, 'N7');
        end

        function testStudySeats(tc)
            % the seven bearings: the inner ring turns under the load; the planet: its bore
            res = designCase('M1');
            sets = gbd.calc.fits.designSets(res);
            tc.assertNumElements(sets, 8);
            S = gbd.calc.fits.spec();
            P = gbd.arch.parts(res);
            % rollers of Ø40: the table has no row for heavy loads (P/C above 0.10) there, that of normal loads counts
            classes = {'k5', 'k5', 'k5', 'k5', 'k5', 'n6', 'n6'};
            for k = 1:7
                v = sets(k).values;
                tc.verifyEqual({v.fits_mode, v.ring_load}, {'inner', 'rotating'});
                tc.verifyEqual(v.D_mm, P.bearings(k).d);
                tc.verifyEqual(v.shaft_class, classes{k}, P.bearings(k).key);
                out = gbd.calc.fits.compute(withSet(S, sets(k)));
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(checkOf(out, 'ring_tight').state, 'pass', P.bearings(k).key);
                tc.verifyLessThan(out.headline.value, 0);
                tc.verifyEqual(fieldnames(sets(k).entry), fieldnames(v));
                % the same shaft with a sliding class is a finding
                in = withSet(S, sets(k));
                in.shaft_class = 'g6';
                tc.verifyEqual(checkOf(gbd.calc.fits.compute(in), 'ring_tight').state, 'finding');
            end
            % the largest load of the mission, not its mean, over the rating required
            tc.verifyEqual(sets(1).values.PC, 6894.1 / 67462.9, 'RelTol', 1e-4);
            v = sets(8).values;
            tc.verifyEqual({v.fits_mode, v.ring_load, v.hole_class}, {'outer', 'rotating', 'P7'});
            tc.verifyEqual(v.D_mm, traceValue(res, 'layout.bearings', 'D_or'), 'RelTol', 1e-12);
            out = gbd.calc.fits.compute(withSet(S, sets(8)));
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'ring_tight').state, 'pass');
        end

        function testClassOutsideIso286IsNotEvaluated(tc)
            tc.verifyError(@() gbd.calc.fits.fit(10, 'H7', 't6', []), 'gbd:iso286:notComputed');
            S = gbd.calc.fits.spec();
            out = computeWith(struct('D_mm', 10, 'shaft_class', 't6'));
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'fit_kind').state, 'not_evaluated');
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            tc.verifyEqual({warningsOn(out, 'shaft_class').code}, {'fits_not_defined'});
            tc.verifyEmpty(out.figures);
        end

        function testDrawing(tc)
            % the zones are drawn to scale on the zero line, their limits written
            out = computeWith(struct('T_hole_C', 80, 'T_shaft_C', 20));
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            for lang = {'tr', 'en'}
                clf(f);
                ax = axes(f); %#ok<LAXES>
                out.figures{1}(ax, lang{1});
                p = findobj(ax, 'Type', 'patch');
                tc.assertNumElements(p, 4);
                y = zeros(4, 3);
                for k = 1:4
                    y(k, :) = [min(p(k).XData), min(p(k).YData), max(p(k).YData)];
                end
                y = sortrows(y);
                % 50 x 12.5e-6 x 60 = 37.5 µm more clearance in operation
                tc.verifyEqual(y(:, 2:3), [0 25; -25 -9; 9 50; 46.5 87.5], 'AbsTol', 1e-9);
                t = findobj(ax, 'Type', 'text');
                tc.verifyTrue(any(strcmp({t.String}, '+25')));
                tc.verifyTrue(any(strcmp({t.String}, [char(8722) '9'])));
                tc.verifySubstring(strjoin(cellstr(ax.XTickLabel)'), 'newline20');
            end
            % a transition fit: its clearance and its interference in two colours
            out = computeWith(struct('shaft_class', 'k6', 'fit_wanted', 'transition'));
            clf(f);
            ax = axes(f);
            out.figures{1}(ax, 'tr');
            tc.verifyNumElements(findobj(ax, 'Type', 'patch'), 4);
        end
    end
end

function out = computeWith(set)
% The output of the page with the defaults and the values of set.
in = gbd.calc.defaults(gbd.calc.fits.spec());
for f = reshape(fieldnames(set), 1, [])
    in.(f{1}) = set.(f{1});
end
out = gbd.calc.fits.compute(in);
end

function n = trySeats(tc, set, shafts, holes)
% Enters each class, then the one the page suggests; n, how many suggestions it followed.
field = 'shaft_class';
classes = shafts;
if strcmp(set.fits_mode, 'outer')
    field = 'hole_class';
    classes = holes;
end
id = 'ring_tight';
if strcmp(set.ring_load, 'stationary')
    id = 'ring_play';
end
n = 0;
for c = classes
    set.(field) = c{1};
    what = sprintf('%s %g mm, P/C %g, %s, %s, %s', set.fits_mode, set.D_mm, set.PC, set.brg_kind, ...
        set.ring_load, c{1});
    next = suggested(computeWith(set), c{1});
    tc.verifyLessThanOrEqual(numel(next), 1, [what ': ' strjoin(next, ', ')]);
    for s = next
        set.(field) = s{1};
        out = computeWith(set);
        tc.verifyEqual(checkOf(out, id).state, 'pass', [what ' -> ' s{1}]);
        tc.verifyEmpty(suggested(out, s{1}), [what ' -> ' s{1}]);
        tc.verifyFalse(any(strcmp({warningsOn(out, field).severity}, 'warning')), [what ' -> ' s{1}]);
        n = n + 1;
    end
end
end

function names = suggested(out, entered)
% The classes other than the one entered that the messages of the page name.
w = out.warnings(ismember({out.warnings.code}, {'fits_ring_slack', 'fits_loosest_pair', 'fits_ring_play', ...
    'fits_seat', 'fits_no_heavy_row'}));
names = regexp(strjoin([{w.action_en}, {w(strcmp({w.code}, 'fits_no_heavy_row')).msg_en}], ' '), ...
    '(?<!\w)(?:JS|js|[A-Za-z])\d(?!\w)', 'match');
names = setdiff(unique(names), entered);
names = reshape(names, 1, []);
end

function r = root()
r = fileparts(fileparts(mfilename('fullpath')));
end
