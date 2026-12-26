classdef TraceTest < matlab.unittest.TestCase
    methods (Test)
        function testAddAndOrder(tc)
            rec = gbd.trace.Recorder();
            add(rec, makeEntry('a'));
            add(rec, makeEntry('b'));
            tc.verifyEqual(ids(rec), {'a'; 'b'});
            E = entries(rec);
            tc.verifyEqual(numel(E), 2);
            tc.verifyEqual(E(2).id, 'b');
        end

        function testReferenceRequired(tc)
            % the reference of the method in both languages, each non-empty
            rec = gbd.trace.Recorder();
            for f = {'reference_tr', 'reference_en'}
                e = makeEntry('a');
                e.(f{1}) = '';
                tc.verifyError(@() add(rec, e), 'gbd:trace:field', f{1});
                tc.verifyError(@() add(rec, rmfield(makeEntry('a'), f{1})), 'gbd:trace:field', f{1});
            end
            add(rec, makeEntry('a'));
            E = entries(rec);
            tc.verifyEqual({E.reference_tr, E.reference_en}, {'Kitap bölüm 1', 'Book ch. 1'});
            tc.verifyFalse(isfield(E, 'reference'));
        end

        function testMissingFieldAndBadOp(tc)
            rec = gbd.trace.Recorder();
            e = rmfield(makeEntry('a'), 'title_en');
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
            e = makeEntry('a');
            e.checks = gbd.trace.check('x', 1, '>=', 0);
            e.checks(1).op = '=>';
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
            e = makeEntry('a');
            e.inputs = table(1, 'VariableNames', {'name'});
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
        end

        function testDuplicateId(tc)
            rec = gbd.trace.Recorder();
            add(rec, makeEntry('a'));
            tc.verifyError(@() add(rec, makeEntry('a')), 'gbd:trace:duplicate');
        end

        function testEmptyFormulaAndChecksAllowed(tc)
            rec = gbd.trace.Recorder();
            e = makeEntry('a');
            e.formula_tex = '';
            e.checks = repmat(gbd.trace.check('x', 1, '>=', 0), 0, 1);
            add(rec, e);
            tc.verifyEqual(numel(entries(rec)), 1);
        end

        function testNotesOptional(tc)
            % note_tr / note_en: optional text, stored as '' when left out
            rec = gbd.trace.Recorder();
            add(rec, makeEntry('a'));
            e = makeEntry('b');
            e.note_tr = 'Not';
            e.note_en = 'Note';
            add(rec, e);
            E = entries(rec);
            tc.verifyEqual({E.note_tr}, {'', 'Not'});
            tc.verifyEqual({E.note_en}, {'', 'Note'});
            e = makeEntry('c');
            e.note_tr = 5;
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
        end

        function testCheckPass(tc)
            tc.verifyTrue(gbd.trace.check('S_H', 1.21, '>=', 1.2).pass);
            tc.verifyFalse(gbd.trace.check('n', 1750, '<=', 1703.51).pass);
            tc.verifyTrue(gbd.trace.check('z', 3, '==', 3).pass);
            tc.verifyFalse(gbd.trace.check('z', NaN, '>=', 0).pass);
            % the strict comparisons
            tc.verifyTrue(gbd.trace.check('M', 0.7, '<', 1).pass);
            tc.verifyFalse(gbd.trace.check('M', 1, '<', 1).pass);
            tc.verifyTrue(gbd.trace.check('z', 1, '>', 0).pass);
            tc.verifyFalse(gbd.trace.check('z', 0, '>', 0).pass);
            tc.verifyFalse(gbd.trace.check('M', NaN, '<', 1).pass);
            tc.verifyError(@() gbd.trace.check('z', 1, '=>', 0), 'gbd:trace:field');
        end

        function testStrictOpsShownInTheReport(tc)
            % an entry with strict checks is recorded, and the report writes their
            % operators as such, not as "="
            e = makeEntry('a');
            e.checks = [gbd.trace.check('M', 0.7, '<', 1); gbd.trace.check('z', 1, '>', 0)];
            rec = gbd.trace.Recorder();
            add(rec, e);
            html = gbd.report.entryHtml(entries(rec), 1, 'en', []);
            tc.verifySubstring(html, '<td class="op">&lt;</td>');
            tc.verifySubstring(html, '<td class="op">&gt;</td>');
            tc.verifyFalse(contains(html, '<td class="op">=</td>'));
            e.checks = gbd.trace.check('z', 3, '==', 3);           % the equality keeps its sign
            rec = gbd.trace.Recorder();
            add(rec, e);
            tc.verifySubstring(gbd.report.entryHtml(entries(rec), 1, 'en', []), '<td class="op">=</td>');
        end

        function testEntryHelpers(tc)
            % gbd.trace.entry, inTable, outTable and noChecks build what the recorder
            % takes: cell value columns, no check at all as a 0x1 check array
            e = gbd.trace.entry('a', 'Baslik', 'Title', 'T = P/\omega', ...
                gbd.trace.inTable({'P', 1000, 'kW', 'user'; 'mode', 'auto', '', 'user'}), ...
                gbd.trace.outTable({'T', 388.5, 'Nm'}), 'Kitap bölüm 1', 'Book ch. 1', ...
                gbd.trace.noChecks(), 'Not', 'Note');
            rec = gbd.trace.Recorder();
            add(rec, e);
            E = entries(rec);
            tc.verifyEqual(E.inputs.value, {1000; 'auto'});
            tc.verifyEqual(E.outputs.Properties.VariableNames, {'name', 'value', 'unit'});
            tc.verifyEqual(size(E.checks), [0 1]);
            tc.verifyEqual(fieldnames(E.checks)', {'quantity', 'value', 'op', 'limit', 'pass'});
            tc.verifyEqual({E.note_tr, E.note_en}, {'Not', 'Note'});
        end

        function testCheckMessage(tc)
            % the first failed check of an entry, named with its step, value and limit in
            % the number format of each language
            e = makeEntry('derived.tip');
            e.checks = [gbd.trace.check('M_tip', 0.8, '<=', 0.85); gbd.trace.check('M_tip,0', 1.25, '<', 1)];
            [tr, en] = gbd.trace.checkMessage(e);
            tc.verifyEqual(tr, '“Baslik” adımında bir kontrol geçmedi. M_tip,0 = 1,25 çıktı, 1 değerinden küçük olmalı.');
            tc.verifyEqual(en, 'A check did not pass in the step “Title”. M_tip,0 is 1.25 and must be below 1.');
            % the step by the head of its title, the limit in words
            e.title_en = 'Propeller tip Mach number (cruise and static)';
            e.checks = gbd.trace.check('M_tip', 0.9, '<=', 0.85);
            [~, en] = gbd.trace.checkMessage(e);
            tc.verifyEqual(en, 'A check did not pass in the step “Propeller tip Mach number”. M_tip is 0.9 and must be at most 0.85.');
            % a check not evaluated (an infinite value) is passed over for one that failed
            e.checks = [gbd.trace.check('S', Inf, '<=', 2); gbd.trace.check('M_tip', 0.9, '<=', 0.85)];
            [~, en] = gbd.trace.checkMessage(e);
            tc.verifySubstring(en, 'M_tip is 0.9');
        end

        function testGuidesOptional(tc)
            % guide_tr / guide_en: the guide of the step, the empty guide when left out;
            % anything else than the six parts, each a cell row of texts, is refused
            rec = gbd.trace.Recorder();
            add(rec, makeEntry('a'));
            g = gbd.trace.guide('Amaç.', {'Yöntem.'}, {['Hesap.' newline 'x = 1']}, {'Anlam.'}, {'b'}, {'Varsayım.'});
            e = makeEntry('b');
            [e.guide_tr, e.guide_en] = deal(g);
            add(rec, e);
            E = entries(rec);
            tc.verifyEqual(E(1).guide_tr, gbd.trace.guide());
            tc.verifyEqual(fieldnames(E(1).guide_en)', {'purpose', 'method', 'design', 'meaning', 'next', 'assumptions'});
            tc.verifyEqual(E(2).guide_tr.purpose, {'Amaç.'});
            tc.verifyEqual(E(2).guide_en.design, {['Hesap.' newline 'x = 1']});
            e = makeEntry('c');
            e.guide_tr = struct('purpose', {{'a'}});
            e.guide_en = gbd.trace.guide();
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
            tc.verifyError(@() gbd.trace.guide('a', 1, {}, {}, {}, {}), 'gbd:trace:guide');
            % gbd.trace.entry takes them after the notes
            e = gbd.trace.entry('d', 'Baslik', 'Title', '', gbd.trace.inTable({'P', 1, 'kW', 'user'}), ...
                gbd.trace.outTable({'T', 2, 'Nm'}), 'Kitap bölüm 1', 'Book ch. 1', gbd.trace.noChecks(), ...
                '', '', g, g);
            add(rec, e);
            E = entries(rec);
            tc.verifyEqual(E(end).guide_en, g);
        end

        function testGuideRelationsCarryTheEntryValues(tc)
            % gbd.trace.guideCalc writes a relation with the values of the entry's rows in
            % the format of each language, keeps a quantity computed on the way for the
            % relations after it, leaves out a relation whose symbol has no value, and
            % leaves out a relation that does not give the value of its row; it keeps a
            % sentence item marked as one and leaves out a heading without a line
            V = gbd.trace.guideValues({'T', 388.483, 'N·m', 'iz: a'; 'β', 15, '°', 'iz: a'}, ...
                {'d_1', 64.18706, 'mm'; 'F_t1', 2000 * 388.483 / 64.18706, 'N'});
            items = {{'Kuvvet.', 'Force.', {'F_t1', '2000·T/d_1', @(v) 2000 * v('T') / v('d_1')}, ...
                {'q', '0.5·F_t1/cos(β), 1', @(v) 0.5 * v('F_t1') / cosd(v('β')), 'N'}, ...
                {'w', 'q·x_9', @(v) v('q')}}, {'Yok.', 'None.', {'z', 'y_1', @(v) v('y_1')}}};
            tr = gbd.trace.guideCalc(V, items, 'tr');
            en = gbd.trace.guideCalc(V, items, 'en');
            tc.verifyEqual(tr, {['Kuvvet.' newline 'F_t1 = 2000·T/d_1 = 2000·388,48/64,187 = 12.105 N' newline ...
                'q = 0,5·F_t1/cos(β); 1 = 0,5·12.105/cos(15°); 1 = 6.265,9 N']});
            tc.verifyEqual(en, {['Force.' newline 'F_t1 = 2000·T/d_1 = 2000·388.48/64.187 = 12,105 N' newline ...
                'q = 0.5·F_t1/cos(β), 1 = 0.5·12,105/cos(15°), 1 = 6,265.9 N']});
            tc.verifyTrue(isKey(V, 'q'));
            bad = {{'Kuvvet.', 'Force.', {'F_t1', '1000·T/d_1', @(v) 1000 * v('T') / v('d_1')}, ...
                {'F_t1', '2000·T/d_1', @(v) 2000 * v('T') / v('d_1')}}};
            tc.verifyEqual(gbd.trace.guideCalc(V, bad, 'en'), ...
                {['Force.' newline 'F_t1 = 2000·T/d_1 = 2000·388.48/64.187 = 12,105 N']});
            % a sentence marked as one (a struct of tr and en) is kept as written; a
            % heading of its labels alone, without a line, is left out
            items = {struct('tr', 'Değerler adımdan gelir.', 'en', 'The values come from the step.'), ...
                {'Başlık.', 'Heading.'}, {'Yok.', 'None.', {'z', 'y_1', @(v) v('y_1')}}};
            tc.verifyEqual(gbd.trace.guideCalc(V, items, 'tr'), {'Değerler adımdan gelir.'});
            tc.verifyEqual(gbd.trace.guideCalc(V, items, 'en'), {'The values come from the step.'});
        end

        function testGuideChecksGiveTheMargins(tc)
            % each check with its margin in the format of the language; the governing one
            checks = [gbd.trace.check('S_H', 1.2369, '>=', 1.2); gbd.trace.check('v_1', 73.9, '<=', 200)
                      gbd.trace.check('n_gap', 6367, '>=', 1); gbd.trace.check('p', 1, '==', 1)
                      gbd.trace.check('S_F', 1.4, '>=', 1.5)];
            [tr, k, m] = gbd.trace.guideChecks(checks, 'tr', {'n_gap'});
            en = gbd.trace.guideChecks(checks, 'en', {'n_gap'});
            tc.verifyEqual(tr, {'S_H = 1,2369 ≥ 1,2: pay %3,1', 'v_1 = 73,9 ≤ 200: pay %63', ...
                'n_gap = 6.367 ≥ 1: sağlanıyor', 'p = 1 (gereken 1): sağlanıyor', 'S_F = 1,4 ≥ 1,5: sağlanmıyor, %6,7 eksik'});
            tc.verifyEqual(en, {'S_H = 1.2369 ≥ 1.2: margin 3.1 %', 'v_1 = 73.9 ≤ 200: margin 63 %', ...
                'n_gap = 6,367 ≥ 1: met', 'p = 1 (required 1): met', 'S_F = 1.4 ≥ 1.5: not met, short by 6.7 %'});
            tc.verifyEqual(k, 5);
            tc.verifyEqual(m, (1.4 - 1.5) / 1.5, 'RelTol', 1e-12);
        end

        function testGuideLinesTypeset(tc)
            % the symbols with an underscore typeset by gbd.ui.symbolHtml, the powers set
            % as superscripts, the rest escaped; no underscore is left on the page
            tc.verifyEqual(gbd.ui.typesetHtml('F_t1 = 2000·T_design/d_1 < 5'), ...
                'F<sub>t1</sub> = 2000·T<sub>design</sub>/d<sub>1</sub> &lt; 5');
            tc.verifyEqual(gbd.ui.typesetHtml('K_Fβ = K_Hβ^(N_F), (C/P)^(10/3), x^2'), ...
                'K<sub>Fβ</sub> = K<sub>Hβ</sub><sup>N<sub>F</sub></sup>, (C/P)<sup>10/3</sup>, x<sup>2</sup>');
            tc.verifyEqual(gbd.ui.typesetHtml('S_H,sp ve n_sets,N=3; d_o⁴'), ...
                'S<sub>H,sp</sub> ve n<sub>sets,N=3</sub>; d<sub>o</sub>⁴');
            % a power with its sign, and a caret with no power after it, which stays
            tc.verifyEqual(gbd.ui.typesetHtml('10^−6, x^-1, y^ = 2'), ...
                ['10<sup>−6</sup>, x<sup>-1</sup>, y' gbd.ui.esc('^') ' = 2']);
            tc.verifyEqual(gbd.ui.typesetHtml('z^−'), ['z' gbd.ui.esc('^') '−']);
        end

        function testTaggedSymbolIsOneSymbol(tc)
            % the planet count or module of a stage tagged after a comma (N,2, m,1), as two
            % planetary stages that share an entry write them, is one symbol: matched whole
            % by gbd.trace.symbolPattern, substituted whole by gbd.trace.guideCalc, its tag
            % set as a subscript on the page; a decimal comma or a list after a word is
            % none, and an unknown tagged symbol leaves its line out
            p = gbd.trace.symbolPattern();
            tc.verifyEqual(regexp('m_planets,2 = N,2·m_planet,2 + m,1', p, 'match'), ...
                {'m_planets,2', 'N,2', 'm_planet,2', 'm,1'});
            tc.verifyEqual(regexp('N = 3,5; (N, 2); N,2x', p, 'match'), {'N', 'N', 'N'});
            V = gbd.trace.guideValues({'N,2', 5, '–', 'iz: a'; 'm_planet,2', 1.25, 'kg', 'iz: a'}, ...
                {'m_planets,2', 6.25, 'kg'});
            items = {{'Planetler.', 'Planets.', {'m_planets,2', 'N,2·m_planet,2', @(v) v('N,2') * v('m_planet,2')}}};
            tc.verifyEqual(gbd.trace.guideCalc(V, items, 'en'), ...
                {['Planets.' newline 'm_planets,2 = N,2·m_planet,2 = 5·1.25 = 6.25 kg']});
            tc.verifyEqual(gbd.trace.guideCalc(V, items, 'tr'), ...
                {['Planetler.' newline 'm_planets,2 = N,2·m_planet,2 = 5·1,25 = 6,25 kg']});
            none = {{'Planetler.', 'Planets.', {'m_x', 'N,3·m_planet,2', @(v) v('N,3') * v('m_planet,2'), 'kg'}}};
            tc.verifyEmpty(gbd.trace.guideCalc(V, none, 'en'));
            tc.verifyEqual(gbd.ui.typesetHtml('m_planets,2 = N,2·m_planet,2'), ...
                'm<sub>planets,2</sub> = N<sub>2</sub>·m<sub>planet,2</sub>');
            tc.verifyEqual(gbd.ui.symbolHtml('N,2'), 'N<sub>2</sub>');
            tc.verifyEqual(gbd.ui.typesetHtml('N = 3,5 ve N, 2'), 'N = 3,5 ve N, 2');
        end

        function testGuideNumbersAndUnits(tc)
            % the numbers of a guide: five significant digits, a small value as a power of
            % ten, the noise of a percent difference as 0; the unit attached as the
            % language writes it; English keeps no thousands separator in the arguments of
            % a function, Turkish separates them with '; '
            tc.verifyEqual(gbd.trace.guideNumber(7.85e-6, 'tr'), '7,85·10⁻⁶');
            tc.verifyEqual(gbd.trace.guideNumber(2.68e-6, 'en'), '2.68·10⁻⁶');
            tc.verifyEqual(gbd.trace.guideNumber(9.99996e-5, 'en'), '1·10⁻⁴');
            tc.verifyEqual(gbd.trace.guideNumber(2.2e-14, 'en', 'Unit', '%', 'Attach', true), '0 %');
            tc.verifyEqual(gbd.trace.guideNumber(0.21806, 'tr', 'Unit', '%', 'Attach', true), '%0,21806');
            tc.verifyEqual(gbd.trace.guideNumber(15, 'en', 'Unit', '°', 'Attach', true), '15°');
            tc.verifyEqual(gbd.trace.guideNumber(1240, 'en', 'Plain', true), '1240');
            tc.verifyEqual(gbd.trace.guideNumber(1240, 'tr', 'Plain', true), '1.240');
            V = gbd.trace.guideValues({'S_ut', 1240, 'MPa', 'iz: a'; 'ρ', 7.85e-6, 'kg/mm³', 'iz: a'}, ...
                {'S_e', 620, 'MPa'; 'w', 7.85e-6 * 1240, 'kg'});
            items = {{'Sınır.', 'Limit.', {'S_e', 'min(0.5·S_ut, 700)', @(v) min(0.5 * v('S_ut'), 700)}, ...
                {'w', 'ρ·S_ut', @(v) v('ρ') * v('S_ut')}, {'q', '25·w/w', @(v) 25 * v('w') / v('w'), '%'}}};
            tc.verifyEqual(gbd.trace.guideCalc(V, items, 'en'), {['Limit.' newline ...
                'S_e = min(0.5·S_ut, 700) = min(0.5·1240, 700) = 620 MPa' newline ...
                'w = ρ·S_ut = 7.85·10⁻⁶·1,240 = 0.009734 kg' newline 'q = 25·w/w = 25·0.009734/0.009734 = 25 %']});
            tc.verifyEqual(gbd.trace.guideCalc(V, items, 'tr'), {['Sınır.' newline ...
                'S_e = min(0,5·S_ut; 700) = min(0,5·1.240; 700) = 620 MPa' newline ...
                'w = ρ·S_ut = 7,85·10⁻⁶·1.240 = 0,009734 kg' newline 'q = 25·w/w = 25·0,009734/0,009734 = %25']});
        end

        function testGuideChecksCarryUnitsAndLifeInLoad(tc)
            % with the rows of the entry the values and limits carry their units; a life
            % check is compared by its margin in load, (L/L_req)^(1/p) − 1, and gives both
            V = gbd.trace.guideValues({'L_10,req', 12000, 'h', 'p: x'; 'DN_max', 2e6, 'mm·rpm', 'p: x'}, ...
                {'L_10,mis', 20286, 'h'; 'DN_in', 968000, 'mm·rpm'});
            checks = [gbd.trace.check('L_10,mis', 20286, '>=', 12000); gbd.trace.check('DN_in', 968000, '<=', 2e6)];
            [en, k, m] = gbd.trace.guideChecks(checks, 'en', {}, 'Units', V, 'Lives', {'L_10,mis', 10/3});
            tr = gbd.trace.guideChecks(checks, 'tr', {}, 'Units', V, 'Lives', {'L_10,mis', 10/3});
            tc.verifyEqual(en, {'L_10,mis = 20,286 h ≥ 12,000 h: margin 69 % (17 % in load)', ...
                'DN_in = 968,000 mm·rpm ≤ 2,000,000 mm·rpm: margin 52 %'});
            tc.verifyEqual(tr, {'L_10,mis = 20.286 h ≥ 12.000 h: pay %69 (yükte %17)', ...
                'DN_in = 968.000 mm·rpm ≤ 2.000.000 mm·rpm: pay %52'});
            tc.verifyEqual(k, 1);
            tc.verifyEqual(m, (20286 / 12000)^(3/10) - 1, 'RelTol', 1e-12);
            % without the life rule the hours margin, 69 %, would not govern over DN's 52 %
            [~, k] = gbd.trace.guideChecks(checks, 'en', {}, 'Units', V);
            tc.verifyEqual(k, 2);
        end

    end
end

function e = makeEntry(id)
e.id = id;
e.title_tr = 'Baslik';
e.title_en = 'Title';
e.formula_tex = 'T = P/\omega';
e.inputs = table({'P'}, {1000}, {'kW'}, {'user'}, 'VariableNames', {'name','value','unit','source'});
e.outputs = table({'T'}, {388.5}, {'Nm'}, 'VariableNames', {'name','value','unit'});
e.reference_tr = 'Kitap bölüm 1';
e.reference_en = 'Book ch. 1';
e.checks = gbd.trace.check('S_H', 1.21, '>=', 1.2);
end
