classdef GdtCalcTest < matlab.unittest.TestCase
    %GDTCALCTEST The geometric tolerance calculator: the rules of the tolerance frame, the
    %   measured deviation of position, the bonus and the virtual size at maximum and least
    %   material for a hole and a shaft, and the three texts of each characteristic
    %   (gbd.calc.gdt).

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.gdt.spec();
            bad = struct('field', {'gdt_t_mm', 'gdt_d_mm', 'gdt_dx_mm', 'gdt_dmin_mm', 'gdt_characteristic'}, ...
                'value', {[], NaN, 20, 0, 'yok_boyle'});
            verifyCalcBasics(tc, S, @gbd.calc.gdt.compute, bad);
            tc.verifyClass(S.fromDesign, 'function_handle');
        end

        function testFramesOfADesign(tc)
            % the tolerances on the drawings of a design of every architecture: each frame is
            % one the page can build, its limits of size those of the fit, and what is
            % measured on the part stays open until it is entered
            S = gbd.calc.gdt.spec();
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                sets = gbd.calc.gdt.designSets(res);
                tc.assertGreaterThan(numel(sets), 10, code{1});
                for s = sets
                    what = [code{1} ' ' s.label_en];
                    in = withSet(S, s);
                    out = gbd.calc.gdt.compute(in);
                    gbd.calc.validateOut(out, S);
                    c = checkOf(out, 'deviation');
                    tc.verifyEqual(c.state, 'not_evaluated', what);
                    [in.gdt_dx_mm, in.gdt_dy_mm, in.gdt_dev_mm] = deal(0);
                    in.gdt_d_mm = in.gdt_dmin_mm;
                    out = gbd.calc.gdt.compute(in);
                    tc.verifyEqual(checkOf(out, 'deviation').state, 'pass', what);
                    if ~isempty(in.gdt_dmin_mm)
                        tc.verifyLessThan(in.gdt_dmin_mm, in.gdt_dmax_mm, what);
                        tc.verifyLessThan(in.gdt_dmax_mm - in.gdt_dmin_mm, 0.4, what);      % H13 of a bolt hole is the widest
                    end
                end
            end
            % the journals of the study's input shaft: cylindricity and the common axis
            sets = gbd.calc.gdt.designSets(designCase('M1'));
            pinion = sets(startsWith({sets.label_en}, 'Pinion'));
            v = [pinion.values];
            tc.verifyTrue(any(strcmp({v.gdt_characteristic}, 'cylindricity')));
            tc.verifyTrue(any(strcmp({v.gdt_datum1}, 'A_B')));
        end

        function testPosition(tc)
            m = part();
            E = gbd.calc.gdt.evaluate('position', m);
            tc.verifyEqual(E.deviation, 0.1, 'AbsTol', 1e-12);
            % exactly at the tolerance: passes without a bonus
            m.modifier = 'none';
            E = gbd.calc.gdt.evaluate('position', m);
            tc.verifyTrue(E.ok);
            tc.verifyEqual([E.bonus, E.allowed], [0, 0.1]);
            tc.verifyEqual(E.virtual, NaN);
            % a width counts the offset along the tolerance only
            m.zone = 'width';
            tc.verifyEqual(gbd.calc.gdt.evaluate('position', m).deviation, 0.06, 'AbsTol', 1e-12);
        end

        function testBonus(tc)
            out = computed(struct());
            tc.verifyEqual(rowValue(out, 'dev'), 0.1, 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'bonus'), 0.06, 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'allowed'), 0.16, 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'virtual'), 9.9, 'AbsTol', 1e-9);
            tc.verifySubstring(out.summary_tr, '⌖ | Ø0,1 Ⓜ | A | B');
            tc.verifySubstring(out.summary_en, '⌖ | Ø0.1 Ⓜ | A | B');

            % hole and shaft, M and L: {feature, modifier, bonus, virtual size}
            cases = {
                'hole',  'mmc', 0.06, 9.9
                'hole',  'lmc', 0.04, 10.2
                'shaft', 'mmc', 0.04, 10.2
                'shaft', 'lmc', 0.06, 9.9
                };
            for k = 1:size(cases, 1)
                m = part();
                [m.feature, m.modifier] = cases{k, 1:2};
                E = gbd.calc.gdt.evaluate('position', m);
                what = strjoin(cases(k, 1:2), ' ');
                tc.verifyEqual([E.bonus, E.virtual], [cases{k, 3:4}], 'AbsTol', 1e-9, what);
                tc.verifyEqual(E.allowed, 0.1 + E.bonus, 'AbsTol', 1e-9, what);
            end
        end

        function testSizeOutsideItsLimits(tc)
            % its own finding, no bonus; the action says the way
            cases = {
                'hole',  9.98,  'büyüt',       'larger'
                'hole',  10.12, 'küçülmeli',   'smaller'
                'shaft', 9.98,  'kalınlaşmalı', 'larger'
                'shaft', 10.12, 'küçült',      'smaller'
                };
            for modifier = {'mmc', 'lmc'}
                for k = 1:size(cases, 1)
                    out = computed(struct('gdt_feature', cases{k, 1}, 'gdt_d_mm', cases{k, 2}, ...
                        'gdt_modifier', modifier{1}));
                    tc.verifyEqual(checkOf(out, 'size').state, 'finding');
                    tc.verifyEqual(rowValue(out, 'bonus'), 0);
                    tc.verifyEqual(rowValue(out, 'allowed'), 0.1);
                    w = warningsOn(out, 'gdt_d_mm');
                    tc.verifyEqual({w.code}, {'gdt_size'});
                    tc.verifySubstring(w.action_tr, cases{k, 3});
                    tc.verifySubstring(lower(w.action_en), cases{k, 4});
                    tc.verifySubstring(w.action_en, '10–10.1 mm');
                end
            end
            % limits the wrong way round
            out = computed(struct('gdt_dmax_mm', 9));
            tc.verifyEqual({warningsOn(out, 'gdt_dmax_mm').code}, {'gdt_size_order'});
            tc.verifyEqual({out.checks.state}, {'not_evaluated', 'not_evaluated'});
            % without M or L the deviation does not wait for the size
            out = computed(struct('gdt_dmax_mm', 9, 'gdt_modifier', 'none'));
            tc.verifyEqual(checkOf(out, 'deviation').state, 'pass');
            tc.verifyEqual(checkOf(out, 'size').state, 'not_evaluated');
        end

        function testDeviationBeyondTheBonus(tc)
            out = computed(struct('gdt_dx_mm', 0.09, 'gdt_dy_mm', 0));
            tc.verifyEqual(checkOf(out, 'deviation').state, 'finding');
            w = warningsOn(out, 'gdt_dx_mm');
            tc.verifyEqual({w.code}, {'gdt_deviation'});
            tc.verifySubstring(w.action_tr, '0,08 mm');     % half of 0.16
            tc.verifySubstring(w.action_en, '0.08 mm');
        end

        function testVirtualSizeStaysAboveZero(tc)
            out = computed(struct('gdt_t_mm', 10));
            tc.verifyEqual({warningsOn(out, 'gdt_t_mm').code}, {'gdt_virtual'});
            tc.verifyFalse(any(strcmp({out.rows.id}, 'virtual')));
        end

        function testZeroToleranceNeedsAMaterialCondition(tc)
            out = computed(struct('gdt_t_mm', 0));
            tc.verifyEqual(rowValue(out, 'allowed'), 0.06, 'AbsTol', 1e-9);
            tc.verifyEmpty(warningsOn(out, 'gdt_t_mm'));
            notEvaluated(tc, struct('gdt_t_mm', 0, 'gdt_modifier', 'none'), 'gdt_t_mm', 'gdt_value');
        end

        function testFormTakesNoDatum(tc)
            for c = {'straightness', 'flatness', 'circularity', 'cylindricity'}
                set = struct('gdt_characteristic', c{1}, 'gdt_zone', 'width', 'gdt_modifier', 'none', ...
                    'gdt_datum1', 'none', 'gdt_datum2', 'none');
                tc.verifyEqual(checkOf(computed(set), 'deviation').state, 'pass', c{1});
                set.gdt_datum1 = 'A';
                notEvaluated(tc, set, 'gdt_datum1', 'gdt_datum_form');
            end
        end

        function testOrientationNeedsADatum(tc)
            R = gbd.calc.gdt.rules();
            needs = R.characteristic(ismember(R.category, ["orientation", "location", "runout"]));
            tc.verifyNumElements(needs, 8);
            for c = reshape(cellstr(needs), 1, [])
                zone = 'width';
                if strcmp(c{1}, 'coaxiality')
                    zone = 'dia';
                end
                set = struct('gdt_characteristic', c{1}, 'gdt_zone', zone, 'gdt_modifier', 'none', ...
                    'gdt_datum1', 'none', 'gdt_datum2', 'none');
                notEvaluated(tc, set, 'gdt_datum1', 'gdt_datum_needed');
                set.gdt_datum1 = 'A_B';
                tc.verifyEqual(checkOf(computed(set), 'deviation').state, 'pass', c{1});
            end
        end

        function testModifierOnlyOnFeatureOfSize(tc)
            notEvaluated(tc, struct('gdt_feature', 'surface', 'gdt_zone', 'width'), ...
                'gdt_modifier', 'gdt_modifier_surface');
            for c = {'circular_runout', 'total_runout', 'profile_surface'}
                notEvaluated(tc, struct('gdt_characteristic', c{1}, 'gdt_zone', 'width'), ...
                    'gdt_modifier', 'gdt_modifier_none');
            end
        end

        function testZoneFitsTheCharacteristic(tc)
            notEvaluated(tc, struct('gdt_characteristic', 'symmetry'), 'gdt_zone', 'gdt_zone_width_only');
            notEvaluated(tc, struct('gdt_characteristic', 'coaxiality', 'gdt_zone', 'width'), ...
                'gdt_zone', 'gdt_zone_dia_only');
            notEvaluated(tc, struct('gdt_feature', 'surface', 'gdt_modifier', 'none'), ...
                'gdt_zone', 'gdt_zone_surface');
            notEvaluated(tc, struct('gdt_characteristic', 'coaxiality', 'gdt_feature', 'surface', ...
                'gdt_modifier', 'none'), 'gdt_feature', 'gdt_feature_surface');
        end

        function testDatumLettersSkipIOQ(tc)
            for letter = {'I', 'O', 'Q', 'a', 'AB', '1'}
                notEvaluated(tc, struct('gdt_datum2', letter{1}), 'gdt_datum2', 'gdt_datum_letter');
            end
            for letter = setdiff('A':'Z', 'IOQ')
                C = gbd.calc.gdt.frame('position', 0.1, 'dia', 'none', {letter}, true);
                tc.verifyEmpty(C.errors, letter);
            end
            S = gbd.calc.gdt.spec();
            for id = {'gdt_datum1', 'gdt_datum2', 'gdt_datum3'}
                tc.verifyEmpty(intersect(S.inputs(strcmp({S.inputs.id}, id{1})).choices, {'I', 'O', 'Q'}));
            end
        end

        function testDatumsInOrder(tc)
            notEvaluated(tc, struct('gdt_datum1', 'none'), 'gdt_datum2', 'gdt_datum_gap');
            % a position without a datum places several features to each other, a frame of one
            % feature needs one
            C = gbd.calc.gdt.frame('position', 0.1, 'dia', 'none', {}, true);
            tc.verifyEqual({C.errors.code}, {'gdt_datum_needed'});
            verifySays(tc, C.errors.msg{2}, {'datum', 'one feature'});
            verifySays(tc, C.errors.msg{1}, {'datum', 'tek bir özellik'});
            notEvaluated(tc, struct('gdt_datum2', 'A'), 'gdt_datum2', 'gdt_datum_repeat');
            notEvaluated(tc, struct('gdt_datum1', 'A_B'), 'gdt_datum2', 'gdt_datum_repeat');
            C = gbd.calc.gdt.frame('circular_runout', 0.02, 'width', 'none', {'A-A'}, true);
            tc.verifyEqual({C.errors.code}, {'gdt_datum_repeat'});
            C = gbd.calc.gdt.frame('circular_runout', 0.02, 'width', 'none', {'A-B', 'C'}, true);
            tc.verifyEqual(C.text, {'↗ | 0,02 | A-B | C', '↗ | 0.02 | A-B | C'});
        end

        function testRulesCarryTheirSources(tc)
            R = gbd.calc.gdt.rules();
            tc.verifyEqual(height(R), 14);
            tc.verifyEqual(numel(unique(R.characteristic)), 14);
            tc.verifyEqual(numel(unique(R.symbol)), 14);
            tc.verifyTrue(all(R.standard == "ISO"));
            tc.verifyTrue(all(ismember(R.datum, ["forbidden", "required", "optional"])));
            tc.verifyTrue(all(ismember(R.size_modifier, ["allowed", "forbidden"])));
            tc.verifyTrue(all(ismember(R.zone, ["dia", "width", "both"])));
            tc.verifyTrue(all(strlength(R.source_tr) > 0 & strlength(R.source_en) > 0));
            tc.verifyTrue(all(startsWith(R.source_url, 'https://')));
            tc.verifyTrue(all(strlength(R.read_date) == 10));
            tc.verifyEqual(R.datum(R.category == "form"), repmat("forbidden", 4, 1));
        end

        function testEveryCharacteristicExplained(tc)
            S = gbd.calc.gdt.spec();
            R = gbd.calc.gdt.rules();
            howto = struct('tr', strjoin(S.panels.howto_tr, newline), 'en', strjoin(S.panels.howto_en, newline));
            for c = reshape(cellstr(R.characteristic), 1, [])
                texts = {};
                for part = {'controls', 'measure', 'isnot'}
                    key = ['gdt_' part{1} '_' c{1}];
                    for lang = {'tr', 'en'}
                        t = gbd.ui.str(key, lang{1});
                        tc.verifyGreaterThan(numel(t), 80, [key ' ' lang{1}]);
                        tc.verifySubstring(howto.(lang{1}), t);
                        texts{end + 1} = t; %#ok<AGROW>
                    end
                end
                tc.verifyEqual(numel(unique(texts)), 6, c{1});
            end
        end

        function testTheExplanationStaysInTheDrawing(tc)
            % the texts under the frame are wrapped to the width of the axes, narrow or wide
            f = figure('Visible', 'off', 'Units', 'pixels', 'Position', [50 50 1000 400]);
            tc.addTeardown(@() close(f));
            out = computed(struct());
            wide = [380, 900];                  % pixels
            lines = zeros(1, 2);
            for k = 1:2
                clf(f);
                ax = axes(f, 'Units', 'pixels', 'Position', [10 10 wide(k) 320]); %#ok<LAXES>
                out.figures{1}(ax, 'tr');
                drawnow;
                T = findobj(ax, 'Type', 'text', 'FontSize', 9.5);
                tc.verifyNumElements(T, 3);
                for t = reshape(T, 1, [])
                    tc.verifyLessThanOrEqual(t.Extent(1) + t.Extent(3), ax.XLim(2));
                    lines(k) = lines(k) + size(char(t.String), 1);
                end
            end
            tc.verifyGreaterThan(lines(1), lines(2));
        end

        function testEveryCharacteristicDraws(tc)
            % both drawings of every characteristic, in each zone it takes
            R = gbd.calc.gdt.rules();
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            for k = 1:height(R)
                for zone = ["dia", "width"]
                    if ~any(R.zone(k) == [zone, "both"])
                        continue
                    end
                    set = struct('gdt_characteristic', char(R.characteristic(k)), 'gdt_zone', char(zone), ...
                        'gdt_modifier', 'none');
                    if R.datum(k) == "forbidden"
                        [set.gdt_datum1, set.gdt_datum2] = deal('none');
                    end
                    out = computed(set);
                    tc.verifyEqual(out.headline.state, 'pass', set.gdt_characteristic);
                    tc.verifyNumElements(out.figures, 2, set.gdt_characteristic);
                    for draw = out.figures
                        clf(f);
                        ax = axes(f); %#ok<LAXES> a fresh axes for each drawing
                        tc.verifyNotEmpty(draw{1}(ax, 'tr'), set.gdt_characteristic);
                        tc.verifyGreaterThan(numel(findobj(ax)), 3, set.gdt_characteristic);
                    end
                end
            end
        end
    end
end

function m = part()
% The sample part: a hole 10.00 to 10.10 mm, position 0.10 at M, measured 10.06.
m = struct('t', 0.1, 'zone', 'dia', 'modifier', 'mmc', 'feature', 'hole', 'dmin', 10, 'dmax', 10.1, ...
    'd', 10.06, 'dx', 0.03, 'dy', 0.04, 'dev', NaN);
end

function out = computed(set)
% The output of the page with the fields of set over its defaults, held to the contract.
S = gbd.calc.gdt.spec();
out = gbd.calc.gdt.compute(withSet(S, struct('values', set)));
gbd.calc.validateOut(out, S);
end

function notEvaluated(tc, set, field, code)
% The inputs set break one rule: its error on field, and a deviation not evaluated that
% names the field in both languages.
out = computed(set);
what = [code ' ' field];
W = warningsOn(out, field);
tc.verifyNotEmpty(W, what);
tc.verifyTrue(any(strcmp({W.code}, code) & strcmp({W.severity}, 'error')), what);
c = checkOf(out, 'deviation');
tc.verifyEqual(c.state, 'not_evaluated', what);
tc.verifyEqual(out.headline.state, 'not_evaluated', what);
S = gbd.calc.gdt.spec();
d = S.inputs(strcmp({S.inputs.id}, field));
tc.verifySubstring(c.reason_tr, d.label_tr);
tc.verifySubstring(c.reason_en, d.label_en);
end
