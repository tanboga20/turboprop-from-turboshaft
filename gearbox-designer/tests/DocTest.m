classdef DocTest < matlab.unittest.TestCase
%DOCTEST The document model of every report (gbd.report.doc) and the report of a calculator.
%   The nine sections in their order, an empty one saying why; a formula written once in
%   symbols and once with its numbers, in the number format of each language, its value
%   computed from the template and compared with the result; the signs a template may hold
%   and the errors of one that cannot be read; tables whose head comes again on every
%   page; a drawing that fails named in its place; the same page for the same document;
%   several documents joined into one; what validate refuses; the PDF with bookmarks and
%   page numbers (skipped without Microsoft Edge). Then gbd.report.calcDocument: every
%   calculator of the catalog, its defaults computed, gives a valid document in both
%   languages, the origin of each input is said, and the steps of a calculator with a
%   story lead with their numbers to the rows of its result.

    methods (Test)

        % ---- the document
        function testNineSectionsInOrder(tc)
            B = sample();
            % added out of order: the order of the page stays
            B = gbd.report.doc.add(B, 'sources', gbd.report.doc.text('Kaynak.', 'Source.'));
            B = gbd.report.doc.add(B, 'purpose', gbd.report.doc.text('Amaç.', 'Purpose.'));
            gbd.report.doc.validate(B);
            ids = {'purpose', 'inputs', 'method', 'results', 'figures', 'checks', 'actions', 'limits', 'sources'};
            for lang = {'tr', 'en'}
                page = gbd.report.doc.html(B, lang{1});
                heads = regexp(page, '<h2>(.*?)</h2>', 'tokens');
                names = cellfun(@(s) gbd.ui.str(['doc_sec_' s], lang{1}), ids, 'UniformOutput', false);
                names = arrayfun(@(k) sprintf('%d. %s', k, gbd.ui.esc(names{k})), 1:9, 'UniformOutput', false);
                tc.verifyEqual([heads{:}], names, lang{1});
                tc.verifySubstring(page, ['<html lang="' lang{1} '">']);
            end
            tc.verifyError(@() gbd.report.doc.add(B, 'summary', {}), 'gbd:report:doc');
            tc.verifyError(@() gbd.report.doc.html(B, 'de'), 'gbd:report:lang');
        end

        function testEmptySectionSaysWhy(tc)
            B = sample();
            B = gbd.report.doc.add(B, 'figures', {}, {'Çizim yok: mil seçilmedi.', 'No drawing: no shaft was chosen.'});
            gbd.report.doc.validate(B);
            page = gbd.report.doc.html(B, 'tr');
            tc.verifySubstring(page, 'Çizim yok: mil seçilmedi.');
            tc.verifySubstring(gbd.report.doc.html(B, 'en'), 'No drawing: no shaft was chosen.');
            % without a reason of its own: the general one, for each of the other eight
            tc.verifyEqual(numel(regexp(page, '<p class="empty">')), 9);
            tc.verifySubstring(page, gbd.ui.esc(gbd.ui.str('doc_none_actions', 'tr')));
        end

        function testLeadStandsBeforeTheSections(tc)
            B = gbd.report.doc.add(sample(), 'lead', gbd.report.doc.text('Güvenlik 1,8.', 'Safety 1.8.', ...
                'Style', 'big', 'State', 'pass'));
            page = gbd.report.doc.html(B, 'en');
            tc.verifyLessThan(strfind(page, 'Safety 1.8.'), strfind(page, '<h2>'));
            tc.verifySubstring(page, '<p class="big pass">Safety 1.8.</p>');
        end

        function testListsAndSymbolsAreTypeset(tc)
            B = gbd.report.doc.add(sample(), 'limits', gbd.report.doc.text({'S_H en az 1,2.', 'İkinci & son.'}, ...
                {'S_H at least 1.2.', 'Second & last.'}));
            page = gbd.report.doc.html(B, 'tr');
            tc.verifySubstring(page, '<li>S<sub>H</sub> en az 1,2.</li>');
            tc.verifySubstring(page, '<li>İkinci &amp; son.</li>');
            % a difference is one word in a formula, where a space multiplies
            F = gbd.report.doc.fill('«\Delta T»/2', {'\Delta T', 30}, 'en');
            tc.verifyEqual(F.symbols, 'ΔT/2');
            tc.verifySubstring(F.symbols_html, '<mi>ΔT</mi>');
        end

        % ---- formulas
        function testFormulaWithNumbers(tc)
            V = {'F_t', 6000; 'b', 52; 'm_n', 2};
            F = gbd.report.doc.fill('«F_t»/(«b» «m_n»)', V, 'tr', 'Significant', 4);
            tc.verifyEqual(F.symbols, 'Ft/(b mn)');
            tc.verifyEqual(F.numbers, '6.000/(52·2) = 57,69');
            tc.verifyEqual(F.value, 6000 / 104, 'RelTol', 1e-15);
            tc.verifyEqual(F.used, {'F_t', 'b', 'm_n'});
            % by default as many digits as the pages show, so a reader finds the same number
            F = gbd.report.doc.fill('«F_t»/(«b» «m_n»)', V, 'tr', 'Symbol', '\sigma_{0}', 'Unit', 'MPa');
            tc.verifyEqual(F.numbers, ['σ0 = 6.000/(52·2) = ' gbd.ui.fmt(6000 / 104, 'tr') ' MPa']);
            tc.verifySubstring(F.numbers_html, '<mfrac><mrow><mn>6.000</mn></mrow><mrow><mn>52</mn><mo>·</mo><mn>2</mn></mrow></mfrac>');
            tc.verifySubstring(F.symbols_html, '<msub><mi>F</mi><mtext>t</mtext></msub>');
        end

        function testUnitsAndDecimalMarkByLanguage(tc)
            V = {'R_{p0.2}', 640.5; 'A', 1000};
            tr = gbd.report.doc.fill('0.9 «R_{p0.2}» «A»/1000', V, 'tr', 'Symbol', 'F', 'Unit', 'kN');
            en = gbd.report.doc.fill('0.9 «R_{p0.2}» «A»/1000', V, 'en', 'Symbol', 'F', 'Unit', 'kN');
            tc.verifyEqual(tr.symbols, 'F = 0,9 Rp0,2 A/1.000');
            tc.verifyEqual(en.symbols, 'F = 0.9 Rp0.2 A/1,000');
            tc.verifyEqual(tr.numbers, 'F = 0,9·640,5·1.000/1.000 = 576,45 kN');
            tc.verifyEqual(en.numbers, 'F = 0.9·640.5·1,000/1,000 = 576.45 kN');
            % a pure number has no unit behind it
            F = gbd.report.doc.fill('«A»/1000', V, 'en', 'Unit', '–');
            tc.verifyEqual(F.numbers, '1,000/1,000 = 1');
        end

        function testSignsOfATemplate(tc)
            v = @(tpl, varargin) gbd.report.doc.fill(tpl, varargin, 'en').value;
            tc.verifyEqual(v('2 + 3*4 - 6/2/3'), 13, 'AbsTol', 1e-14);
            tc.verifyEqual(v('-2^2 + (-2)^2 + 2^-1'), 0.5, 'AbsTol', 1e-14);
            tc.verifyEqual(v('2 π [1 + 1]'), 4 * pi, 'RelTol', 1e-15);
            tc.verifyEqual(v('sqrt(9) + cbrt(8) + abs(-3) + ln(exp(2)) + log10(1000)'), 13, 'AbsTol', 1e-12);
            tc.verifyEqual(v('sin(30°) + cos(60°) + tan(45°)'), 2, 'AbsTol', 1e-14);
            tc.verifyEqual(v('(asin(1) + acos(1) + atan(1)) 180/π'), 135, 'AbsTol', 1e-12);
            tc.verifyEqual(v('min(3, 1, 2) + max(4, 5)'), 6);
            x = {'x', -2};
            F = gbd.report.doc.fill('3 - «x» + «x»^2', x, 'en');
            tc.verifyEqual(F.numbers, '3 − (−2) + (−2)² = 9');
            F = gbd.report.doc.fill('min(0.5 «x», 3)', x, 'tr');
            tc.verifyEqual(F.numbers, 'min(0,5·(−2); 3) = −1');
            % a long sum goes on in a second line
            F = gbd.report.doc.fill(strjoin(repmat({'«x»'}, 1, 9), ' + '), {'x', 2}, 'tr');
            tc.verifyEqual(F.value, 18);
            tc.verifyEqual(numel(strfind(F.numbers_html, '<mtr>')), 2);
            tc.verifyEqual(numel(strfind(F.numbers_html, '<mn>2</mn>')), 9);
            % degrees stand at their number
            tc.verifyEqual(gbd.report.doc.fill('10 «x»', {'x', 2}, 'tr', 'Unit', '°').numbers, '10·2 = 20°');
            % an unknown value: a dash, and no result, not even from min
            F = gbd.report.doc.fill('min(«x», 3)', {'x', []}, 'tr');
            tc.verifyEqual(F.numbers, 'min(—; 3) = —');
            tc.verifyTrue(isnan(F.value));
        end

        function testTemplateThatCannotBeRead(tc)
            for tpl = {'2 +', '(2', '2)', 'system(1)', 'sqrt(1, 2)', 'min(1)', '2 & 3', '«x', ''}
                tc.verifyError(@() gbd.report.doc.fill(tpl{1}, {'x', 1}, 'tr'), 'gbd:report:formula', tpl{1});
            end
            tc.verifyError(@() gbd.report.doc.fill('«y»', {'x', 1}, 'tr'), 'gbd:report:formula');
        end

        function testFormulaExplainsItsSymbols(tc)
            b = gbd.report.doc.formula('«F»/«A»', {'F', 1000, 'N', 'Kuvvet', 'Force'; 'A', 50, 'mm²', 'Kesit', 'Section'}, ...
                20, 'MPa', 'Symbol', '\sigma', 'Text', {'Gerilme.', 'The stress.'}, 'Source', {'Kitap', 'Book'});
            page = gbd.report.doc.html(gbd.report.doc.add(sample(), 'method', b), 'tr');
            tc.verifySubstring(page, 'F = 1.000 N</span>: Kuvvet');
            tc.verifySubstring(page, 'A = 50 mm²</span>: Kesit');
            tc.verifySubstring(page, 'Kaynak: Kitap');
            % a formula that cannot be written: said in its place
            b = gbd.report.doc.formula('«F»/', {'F', 1}, 1, '');
            page = gbd.report.doc.html(gbd.report.doc.add(sample(), 'method', b), 'tr');
            tc.verifySubstring(page, '<p class="error">');
        end

        % ---- tables
        function testLongTableRepeatsItsHead(tc)
            W = struct('id', {'part', 'mass', 'sym', 'state', 'why'}, 'label_tr', {'Parça', 'Kütle', 'Sembol', 'Durum', ''}, ...
                'label_en', {'Part', 'Mass', 'Symbol', 'State', ''}, 'type', {'text', 'number', 'symbol', 'state', 'note'});
            C = repmat({{'Dişli', 'Gear'}, 1234.5, 'm_{g}', 'finding', 'Ağır.'}, 200, 1);
            C{1, 2} = Inf;
            C{2, 2} = NaN;
            B = gbd.report.doc.add(sample(), 'results', gbd.report.doc.table(C, W));
            gbd.report.doc.validate(B);
            page = gbd.report.doc.html(B, 'tr');
            tc.verifyEqual(numel(regexp(page, '<thead>')), 1);
            tc.verifySubstring(page, 'thead{display:table-header-group}');
            tc.verifySubstring(page, 'break-inside:avoid');
            tc.verifyEqual(numel(regexp(page, '<td class="num">1\.234,5</td>')), 198);
            tc.verifySubstring(page, '<td class="num">∞ (sınırsız)</td>');
            tc.verifySubstring(page, '<td class="num">—</td>');
            tc.verifySubstring(page, '<td class="sym">m<sub>g</sub></td>');
            tc.verifySubstring(page, ['<td class="state finding">' gbd.ui.str('page_state_finding', 'tr') '</td>']);
            tc.verifySubstring(gbd.report.doc.html(B, 'en'), '<td>Gear</td>');
            % a table made by a function, and the columns of a MATLAB table
            b = gbd.report.doc.table(@(lang) {lang, 1, 'x', 'pass', ''}, W);
            page = gbd.report.doc.html(gbd.report.doc.add(sample(), 'results', b), 'en');
            tc.verifySubstring(page, '<td>en</td>');
            T = addprop(table([1; 2]), {'label_tr', 'label_en'}, {'variable', 'variable'});
            T.Properties.VariableUnits = {'mm'};
            T.Properties.CustomProperties.label_tr = {'Çap'};
            T.Properties.CustomProperties.label_en = {'Diameter'};
            page = gbd.report.doc.html(gbd.report.doc.add(sample(), 'results', gbd.report.doc.table(T, [])), 'tr');
            tc.verifySubstring(page, '<th class="num">Çap [mm]</th>');
        end

        function testGroupRowsOfATable(tc)
            W = struct('id', {'group', 'part'}, 'label_tr', {'', 'Parça'}, 'label_en', {'', 'Part'}, 'type', {'group', 'text'});
            C = {'Miller', 'Mil 1'; 'Miller', 'Mil 2'; 'Dişliler', 'Pinyon'};
            page = gbd.report.doc.html(gbd.report.doc.add(sample(), 'inputs', gbd.report.doc.table(C, W)), 'tr');
            tc.verifyEqual(regexp(page, '(?<=<tr class="group"><td colspan="1">)[^<]*', 'match'), {'Miller', 'Dişliler'});
        end

        % ---- drawings
        function testBrokenFigureIsNamed(tc)
            B = gbd.report.doc.add(sample(), 'figures', { ...
                gbd.report.doc.figure(@(ax, lang) curve(ax, lang)), ...
                gbd.report.doc.figure(@(ax, lang) broken(ax, lang), {'Kuvvetler', 'Forces'}), ...
                gbd.report.doc.figure('C:\none\there.png', {'Kesit', 'Section'})});
            page = gbd.report.doc.html(B, 'tr');
            tc.verifyEqual(numel(regexp(page, '<img src="data:image/png;base64,')), 1);
            tc.verifySubstring(page, '<figcaption>Çizim 1: Sehim</figcaption>');
            tc.verifySubstring(page, 'Çizim 2: Kuvvetler çizilemedi.');
            tc.verifySubstring(page, 'no curve');
            tc.verifySubstring(page, 'Çizim 3: Kesit çizilemedi.');
            tc.verifyError(@() gbd.report.doc.validate(B), 'gbd:report:doc');      % the missing file
        end

        % ---- the same page, joined documents
        function testAxesWithACommaKeepTheirNumbers(tc)
            % MATLAB leaves the common factor of an axis out beside labels written by hand
            fig = figure('Visible', 'off', 'Position', [0 0 900 500]);
            closer = onCleanup(@() close(fig));
            ax = axes(fig);
            plot(ax, [0 1], [1.2e5 1.3e5]);
            drawnow
            tc.assertEqual(double(ax.YAxis.Exponent), 5);
            gbd.report.doc.commaTicks(fig);
            yyaxis(ax, 'right');
            plot(ax, [0 1], [0 0.5]);
            gbd.report.doc.commaTicks(fig);
            for r = {ax.XAxis, ax.YAxis(1), ax.YAxis(2)}
                words = cellstr(r{1}.TickLabels);
                tc.verifyFalse(any(contains(words, '.')));
                tc.verifyEqual(str2double(strrep(words(:), ',', '.')), r{1}.TickValues(:), 'AbsTol', 1e-9);
                tc.verifyEqual(double(r{1}.Exponent), 0);
            end
            tc.verifyTrue(any(contains(cellstr(ax.YAxis(2).TickLabels), ',')));
            tc.verifyGreaterThan(ax.YAxis(1).TickValues(end), 1e5);
        end

        function testSameDocumentSamePage(tc)
            B = gbd.report.doc.add(sample(), 'figures', gbd.report.doc.figure(@(ax, lang) curve(ax, lang)));
            page = gbd.report.doc.html(B, 'tr');
            tc.verifyEqual(gbd.report.doc.html(B, 'tr'), page);
            words = regexprep(page, 'data:image[^"]*', '');
            tc.verifyEmpty(regexp(words, '20\d\d', 'once'), 'no date');
            tc.verifyEmpty(regexp(page, 'https?://', 'once'));          % nothing fetched
        end

        function testJoinedDocumentsAreChapters(tc)
            A = sample();
            C = sample();
            [C.title_tr, C.title_en] = deal('Cıvata', 'Bolt');
            J = gbd.report.doc.join('all', {'Genel rapor', 'Overall report'}, {A, C}, 'Foot', {'Dip.', 'Foot.'});
            J = gbd.report.doc.add(J, 'purpose', gbd.report.doc.text('Bütün analizler.', 'Every analysis.'));
            gbd.report.doc.validate(J);
            page = gbd.report.doc.html(J, 'tr');
            heads = regexp(page, '<h1>(.*?)</h1>', 'tokens');
            tc.verifyEqual([heads{:}], {'Genel rapor', 'Mil', 'Cıvata'});
            tc.verifySubstring(page, '<a href="#part2">Cıvata</a>');
            tc.verifySubstring(page, 'id="part2"');
            % the empty sections of the whole are left out, those of a chapter say why
            tc.verifyEqual(numel(regexp(page, '<h2>\d')), 1 + 9 + 9);
            tc.verifySubstring(page, 'content:"Dip."');
        end

        function testValidateNamesWhatIsWrong(tc)
            B = sample();
            bad = @(section, block) @() gbd.report.doc.validate(gbd.report.doc.add(B, section, block));
            tc.verifyError(bad('purpose', gbd.report.doc.text('Bir.', '')), 'gbd:report:doc');
            tc.verifyError(bad('limits', gbd.report.doc.text({'a', 'b'}, {'a'})), 'gbd:report:doc');
            tc.verifyError(bad('method', gbd.report.doc.formula('2 + 2', {}, 5, '')), 'gbd:report:doc');
            tc.verifyWarningFree(bad('method', gbd.report.doc.formula('2 + 2', {}, 4, '')));
            tc.verifyError(bad('results', gbd.report.doc.table({1, 2}, struct('id', 'a', 'label_tr', 'A', ...
                'label_en', 'A', 'type', 'number'))), 'gbd:report:doc');
            c = gbd.calc.check('a', {'A', 'A'}, 'pass', 1, 2, 'N', {'', ''});
            c.state = 'approved';
            tc.verifyError(bad('checks', gbd.report.doc.check(c)), 'gbd:report:doc');
        end

        % ---- paper
        function testPdfHasBookmarks(tc)
            tc.assumeNotEmpty(gbd.report.edgePath(), 'Microsoft Edge is not installed on this computer.');
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            W = struct('id', 'x', 'label_tr', 'Sayı', 'label_en', 'Number', 'type', 'number');
            B = gbd.report.doc.add(sample(), 'results', gbd.report.doc.table(num2cell((1:150).'), W));
            html = fullfile(folder, 'rapor.html');
            gbd.io.writeAtomic(html, gbd.report.doc.html(B, 'tr'));
            pdf = fullfile(folder, 'rapor.pdf');
            [ok, why] = gbd.report.printPdf(html, pdf, 'Bookmarks', true);
            tc.assertTrue(ok, why);
            fid = fopen(pdf, 'r');
            bytes = char(fread(fid, Inf, '*uint8').');
            fclose(fid);
            tc.verifySubstring(bytes, '/Outlines');
            tc.verifyGreaterThan(numel(regexp(bytes, '/Type\s*/Page[^s]')), 2);
            [ok, why] = gbd.report.printPdf(html, pdf);
            tc.verifyTrue(ok, why);
        end

        % ---- the report of a calculator
        function testEveryCalculatorGivesADocument(tc)
            for e = gbd.tools.catalog()
                if isempty(e.calc)
                    continue
                end
                S = e.calc();
                in = gbd.calc.defaults(S);
                out = e.compute(in);
                B = gbd.report.calcDocument(e, S, in, out);
                try
                    gbd.report.doc.validate(B);
                catch err
                    tc.verifyFail(sprintf('%s: %s', e.id, err.message));
                end
                tc.verifyEmpty(B.parts, e.id);
                for s = B.sections(~ismember({B.sections.id}, {'figures', 'actions', 'checks'}))
                    tc.verifyNotEmpty(s.blocks, [e.id ' ' s.id]);
                end
                tc.verifyNumElements(B.sections(5).blocks, numel(out.figures), e.id);
                tc.verifyNumElements(B.sections(6).blocks, numel(out.checks), e.id);
            end
        end

        function testOriginOfEveryInput(tc)
            e = stubcalc.entry();
            S = stubcalc.spec();
            in = gbd.calc.defaults(S);
            in.d_mm = 25;
            out = stubcalc.compute(in);
            % without origins: a value other than the default was entered
            page = gbd.report.doc.html(gbd.report.calcDocument(e, S, in, out), 'tr');
            tc.verifyEqual(numel(strfind(page, ['<td>' gbd.ui.str('calcdoc_origin_user', 'tr') '</td>'])), 1);
            tc.verifyEqual(numel(strfind(page, ['<td>' gbd.ui.str('calcdoc_origin_default', 'tr') '</td>'])), numel(S.inputs) - 1);
            % the origins of the tool page: the step of the design by its title
            o.P_kW = struct('kind', 'design', 'title_tr', 'Millerin denetimi', 'title_en', 'Check of the shafts');
            page = gbd.report.doc.html(gbd.report.calcDocument(e, S, in, out, o, {'Örnek tasarım', 'A sample design'}), 'en');
            tc.verifySubstring(page, sprintf(gbd.ui.str('calcdoc_origin_design', 'en'), 'Check of the shafts'));
            tc.verifySubstring(page, 'A sample design');
        end

        function testFindingComesFirst(tc)
            % a finding: in the lead, in its check and in what to do
            e = stubcalc.entry();
            S = stubcalc.spec();
            in = gbd.calc.defaults(S);
            in.d_mm = 25;
            out = stubcalc.compute(in);
            tc.assertTrue(any(strcmp({out.checks.state}, 'finding')));
            B = gbd.report.calcDocument(e, S, in, out);
            tc.verifyEqual(B.lead{1}.state, 'finding');
            page = gbd.report.doc.html(B, 'tr');
            tc.verifySubstring(page, '<div class="check finding">');
            tc.verifyNotEmpty(B.sections(7).blocks);
            % an input left empty is said to be so, and its value found is in the method
            e = gbd.tools.catalog();
            e = e(strcmp({e.id}, 'calc.bolt'));
            S = e.calc();
            in = gbd.calc.defaults(S);
            page = gbd.report.doc.html(gbd.report.calcDocument(e, S, in, e.compute(in)), 'tr');
            tc.verifyEqual(numel(strfind(page, ['<td>' gbd.ui.str('calcdoc_origin_empty', 'tr') '</td>'])), 1);
        end

        function testStepsLeadToTheResult(tc)
            % every formula of a story, filled with the numbers the report shows, gives its
            % row; validate compares them
            told = 0;
            for e = gbd.tools.catalog()
                if isempty(e.calc)
                    continue
                end
                S = e.calc();
                in = gbd.calc.defaults(S);
                sets = {in};
                if strcmp(e.id, 'calc.bolt')
                    sets = [sets, {setfield(in, 'bolt_mode', 'flange')}, ...
                        {setfield(setfield(in, 'friction_class', 'custom'), 'DKm_mm', 15)}]; %#ok<SFLD,AGROW>
                elseif strcmp(e.id, 'calc.shaft')
                    sets = [sets, {setfield(in, 'shaft_model', 'overhung')}, {setfield(in, 'do_mm', 70)}, ...
                        {setfield(setfield(in, 'x_mm', 60), 'ka', 0.8)}, {setfield(in, 'do_mm', 300)}, ...
                        {setfield(in, 'md_kg', 0)}]; %#ok<SFLD,AGROW>
                elseif strcmp(e.id, 'calc.lube')
                    sets = [sets, {setfield(in, 'Ahouse_m2', 1)}, {setfield(in, 'Tair_C', 70)}]; %#ok<SFLD,AGROW>
                end
                for k = 1:numel(sets)
                    out = e.compute(sets{k});
                    [B, Y] = gbd.report.calcDocument(e, S, sets{k}, out);
                    if isempty(Y)
                        break
                    end
                    told = told + 1;
                    what = sprintf('%s, set %d', e.id, k);
                    tc.verifyWarningFree(@() gbd.report.doc.validate(B), what);
                    rows = {Y.steps.row};
                    tc.verifyTrue(all(ismember(rows(~cellfun(@isempty, rows)), {out.rows.id})), what);
                    % none of the formulas is left out
                    kinds = cellfun(@(b) b.kind, B.sections(3).blocks, 'UniformOutput', false);
                    tc.verifyEqual(nnz(strcmp(kinds, 'formula')), nnz(~cellfun(@isempty, {Y.steps.tpl})), what);
                    % each check of the result is explained, whatever its state
                    tc.verifyTrue(all(isfield(Y.meaning, {out.checks.id})), what);
                    B.sections(5).blocks = {};      % the drawings take their time elsewhere
                    for lang = {'tr', 'en'}
                        page = gbd.report.doc.html(B, lang{1});
                        tc.verifyEmpty(regexp(page, '<p class="error">', 'once'), what);
                    end
                end
            end
            tc.verifyGreaterThanOrEqual(told, 12);
        end

        function testBadInputStillGivesAReport(tc)
            for e = gbd.tools.catalog()
                if ~any(strcmp(e.id, {'calc.bolt', 'calc.lube', 'calc.shaft'}))
                    continue
                end
                S = e.calc();
                for d = S.inputs(strcmp({S.inputs.type}, 'number'))
                    in = gbd.calc.defaults(S);
                    in.(d.id) = NaN;
                    B = gbd.report.calcDocument(e, S, in, e.compute(in));
                    tc.verifyWarningFree(@() gbd.report.doc.validate(B), [e.id ' ' d.id]);
                end
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function B = sample()
B = gbd.report.doc.new('sample', {'Mil', 'Shaft'});
end

function title = curve(ax, lang)
plot(ax, 1:3, [1 4 2]);
title = 'Deflection';
if strcmp(lang, 'tr')
    title = 'Sehim';
end
end

function title = broken(~, ~)
title = '';
error('test:draw', 'no curve');
end
