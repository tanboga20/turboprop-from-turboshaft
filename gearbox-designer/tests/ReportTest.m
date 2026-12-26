classdef ReportTest < matlab.unittest.TestCase
%REPORTTEST The outputs of a run: MATLAB script, HTML report, formula images, figures and
%   the 3-D view of an M1 design.
%   The first four tests cover the script that reproduces the study (its first line
%   naming the architecture and the kind of run), its decimal point, every step in the
%   report and the figures. The report of an automatic run compares the architectures
%   and shows the trace of each candidate it does not show (a failed one too, and the
%   candidates of a run its progress function stopped), and only an automatic run has
%   the figure of the architectures; its footer says the same in both languages. The
%   others cover formulas rendered by
%   MATLAB's LaTeX interpreter without warnings or refusals (split into lines when too
%   wide, too long or refused, never shown as raw LaTeX), a UTF-8 report with escaped
%   text, the entry notes, the English report with its translated source prefixes and
%   notes and no Turkish word or letter (the English trace of the app neither), numbers
%   with a decimal point and a unit and no decimal comma in the tables, the inputs and
%   constraints with their sources (a library value and a value of an example with the
%   English source of its row on the English page), failed runs, the notice of a case that leaves the study (with
%   the sentence of an aeroplane above CS 23), the rows of the safety factor figure (the
%   report's unit rule), outputs of an earlier run removed from a reused folder, a
%   script that sets only the independent parameters (derived values as comments with
%   their units) and passes checkcode, the 3-D view drawn with the
%   dimensions of the design, the formulas with Turkish decimals, every formula within
%   the report's width and the app's (a sum still too wide broken at its + and -), the
%   summary the script prints with a decimal point, and a dash for a value not given. The class setup
%   runs the study once, three failing cases (axis offset, no tooth set, conflict) and
%   writes the study's reports and figures to a temporary folder; every other file goes
%   to a temporary folder of its test.

    properties
        Study       % gbd.run of the study registry
        NoOffset    % the study with offset_min_mm = 2000: stops at the select entry (R = [])
        NoSet       % planet_counts 5, n_prop_rpm 660: stops at teeth.rules
        Conflict    % n_prop_rpm 1750: stops before M1 (no trace)
        Out         % folder with the study's reports (tr, en) and figures (fig)
    end

    methods (TestClassSetup)
        function runCasesAndWriteStudyOutputs(tc)
            % one method, as the outputs need the study run
            tc.Study = gbd.run(studyRegistry());
            reg = studyRegistry(); reg.set('offset_min_mm', 2000);
            tc.NoOffset = gbd.run(reg);
            reg = studyRegistry(); reg.set('planet_counts', 5); reg.set('n_prop_rpm', 660);
            tc.NoSet = gbd.run(reg);
            reg = studyRegistry(); reg.set('n_prop_rpm', 1750);
            tc.Conflict = gbd.run(reg);
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Out = f.Folder;
            gbd.report.writeHtml(tc.Study, fullfile(tc.Out, 'tr'));
            gbd.report.writeHtml(tc.Study, fullfile(tc.Out, 'en'), 'en');
            gbd.report.figures(tc.Study, fullfile(tc.Out, 'fig'));
        end
    end

    methods (Test)
        % ---- script, report steps, figures
        function testScriptReproduces(tc)
            file = fullfile(newFolder(tc), 'study_design.m');
            gbd.report.writeScript(tc.Study, file);
            % its first line names the architecture and the kind of run
            lines = splitlines(readUtf8(file));
            tc.verifySubstring(lines{1}, 'M1');
            tc.verifySubstring(lines{1}, 'elle seçildi');
            [res, printed] = runScript(file);
            tc.verifyTrue(res.ok);
            % the script settles its design for the running temperatures, as the app does before it shows one
            shown = gbd.size.settle(tc.Study);
            tc.verifyEqual(res.R.best.mass.total, shown.R.best.mass.total, 'AbsTol', 1e-12);
            tc.verifyEqual(res.R.best.mass.drawn, shown.R.best.mass.drawn, 'AbsTol', 1e-12);
            % the summary it prints keeps the script's decimal point
            tc.verifySubstring(printed, sprintf('%.2f kg', gbd.arch.massOf(res.R.best)));
            tc.verifyEmpty(regexp(printed, '\d,\d', 'match'));
        end

        function testReportNamesTheProductionPages(tc)
            % every page of the group production with what it shows; none without a design
            G = gbd.tools.catalog();
            G = G(strcmp({G.group}, 'production'));
            tc.assertGreaterThan(numel(G), 7);
            for lang = {'tr', 'en'}
                html = readUtf8(fullfile(tc.Out, lang{1}, 'index.html'));
                s = extractBetween(html, '<section class="card" id="production-pages">', '</section>');
                tc.assertNumElements(s, 1, lang{1});
                tc.verifyEqual(count(s, '<tr>'), numel(G));
                for g = G
                    tc.verifySubstring(s{1}, ['<td>' g.(['title_' lang{1}]) '</td>']);
                end
            end
            html = readUtf8(gbd.report.writeHtml(tc.NoSet, newFolder(tc)));
            tc.verifyFalse(contains(html, 'production-pages'));
        end

        function testScriptNumbersUseDot(tc)               % in any Windows locale
            file = fullfile(newFolder(tc), 'study_design.m');
            gbd.report.writeScript(tc.Study, file);
            txt = readUtf8(file);
            tc.verifyEmpty(regexp(txt, '\d,\d', 'match'));
            tc.verifySubstring(txt, 'S.D_prop_m = 2.67;');
        end

        function testHtmlHasEveryStep(tc)
            % every entry with the reference of its method in the language of the page,
            % as the page writes it (as a reader sees it, HTML-escaped)
            ids = {tc.Study.trace.id};
            for lang = {'tr', 'en'}
                html = readUtf8(fullfile(tc.Out, lang{1}, 'index.html'));
                for e = reshape(tc.Study.trace, 1, [])
                    tc.verifySubstring(html, e.id);
                    tc.verifySubstring(html, shownHtml(e.(['reference_' lang{1}]), lang{1}, ids), ...
                        [e.id ' ' lang{1}]);
                end
            end
            tc.verifyGreaterThanOrEqual(numel(dir(fullfile(tc.Out, 'tr', 'img', '*.png'))), 12);
        end

        function testFiguresExist(tc)
            for f = {'gearbox_3d.png', 'mass_breakdown.png', 'safety_factors.png'}
                d = dir(fullfile(tc.Out, 'fig', f{1}));
                tc.assertNumElements(d, 1, f{1});
                tc.verifyGreaterThan(d.bytes, 10e3, f{1});
            end
        end

        % ---- formula images
        function testFormulasRenderWithoutWarnings(tc)
            % as written (the report) and with Turkish decimals (the app's Turkish trace)
            folder = newFolder(tc);
            for e = reshape(tc.Study.trace, 1, [])
                for lang = {'en', 'tr'}
                    tex = gbd.ui.texLocal(e.formula_tex, lang{1});
                    lastwarn('');
                    [file, info] = gbd.report.texImage(tex, fullfile(folder, [e.id '_' lang{1} '.png']));
                    id = drawingWarning();
                    what = [e.id ' (' lang{1} ')'];
                    tc.verifyEmpty(id, what);
                    tc.verifyFalse(any(strcmp(info.reason, {'limit', 'refused'})), what);
                    tc.verifyEqual(info.refused, 0, what);  % the interpreter drew every text it got
                    tc.verifyEqual(noSpace(joinTex(info.lines, '\quad ')), noSpace(tex), what);
                    % the image holds the whole drawn formula (twice the screen size): not clipped
                    im = imfinfo(file);
                    tc.verifyGreaterThanOrEqual(im.Width, 1.9 * info.width, what);
                    tc.verifyGreaterThanOrEqual(im.Height, 1.9 * info.height, what);
                end
            end
        end

        function testFormulasFitTheirWidth(tc)
            % the last resort breaks a line still too wide at its top-level + and -: at the
            % report's width and at the app's, no study formula is wider than its line,
            % and on a line too narrow for the length of the housing, a sum, this one
            % continues on the next line, which starts with {} and the operator
            folder = newFolder(tc);
            for width = [900, GearboxDesigner.FORMULA_WIDTH]
                for e = reshape(tc.Study.trace, 1, [])
                    file = fullfile(folder, sprintf('%s_%d.png', e.id, width));
                    [~, info] = gbd.report.texImage(e.formula_tex, file, width);
                    what = sprintf('%s at %d px', e.id, width);
                    tc.verifyLessThanOrEqual(info.width, width, what);
                    tc.verifyLessThanOrEqual(imfinfo(file).Width, 2 * (width + 10), what);
                    tc.verifyEqual(noSpace(joinTex(info.lines, '\quad ')), noSpace(e.formula_tex), what);
                end
                m = tc.Study.trace(strcmp({tc.Study.trace.id}, 'mass'));
                part = strsplit(m.formula_tex, '\quad ');
                [~, alone] = gbd.report.texImage(part{end}, fullfile(folder, 'sum.png'), width);
                narrow = alone.width - 10;
                [~, info] = gbd.report.texImage(m.formula_tex, fullfile(folder, 'mass.png'), narrow);
                tc.verifyLessThanOrEqual(info.width, narrow);
                tc.verifyGreaterThan(numel(info.lines), 1, sprintf('mass at %d px', narrow));
                % {} before the operator: TeX spaces it as a binary one
                tc.verifyTrue(any(startsWith(strtrim(info.lines(2:end)), '{}+')), strjoin(info.lines, ' | '));
            end
        end

        function testWideFormulaWrapped(tc)
            % the widest study formulas (stage2, layout.shafts) do not fit one line of the report
            e = tc.Study.trace(strcmp({tc.Study.trace.id}, 'stage2'));
            [file, info] = gbd.report.texImage(e.formula_tex, fullfile(newFolder(tc), 'stage2.png'));
            tc.verifyEqual(info.reason, 'width');
            tc.verifyGreaterThan(numel(info.lines), 1);
            im = imfinfo(file);
            tc.verifyLessThan(im.Width, 2 * 1100);
        end

        function testFormulaWrappedAtAGivenWidth(tc)
            % the app's trace view is narrower than the report: its formulas wrap there
            e = tc.Study.trace(strcmp({tc.Study.trace.id}, 'stage2'));
            folder = newFolder(tc);
            [~, wide] = gbd.report.texImage(e.formula_tex, fullfile(folder, 'wide.png'));
            [file, narrow] = gbd.report.texImage(e.formula_tex, fullfile(folder, 'narrow.png'), 460);
            tc.verifyGreaterThan(numel(narrow.lines), numel(wide.lines));
            tc.verifyLessThan(narrow.width, wide.width);
            tc.verifyEqual(noSpace(joinTex(narrow.lines, '\quad ')), noSpace(e.formula_tex));
            tc.verifyLessThan(imfinfo(file).Width, imfinfo(fullfile(folder, 'wide.png')).Width);
        end

        function testLongFormulaSplitIntoLines(tc)
            tex = joinTex(repmat({'a_{k} = b_{k}'}, 1, 70));        % 1393 characters
            lastwarn('');
            [file, info] = gbd.report.texImage(tex, fullfile(newFolder(tc), 'long.png'));
            id = drawingWarning();
            tc.verifyEmpty(id);
            tc.verifyEqual(info.reason, 'limit');
            tc.verifyEqual(info.refused, 0);
            tc.verifyGreaterThan(numel(info.lines), 1);
            tc.verifyTrue(all(cellfun(@numel, info.lines) + 2 <= 1200));
            tc.verifyEqual(noSpace(joinTex(info.lines, '\quad ')), noSpace(tex));
            tc.verifyTrue(isfile(file));
        end

        function testRefusedFormulaSplitIntoLines(tc)
            % under 1200 characters, yet beyond an internal limit of the interpreter
            tex = joinTex(repmat({['x' repmat('{}', 1, 60)]}, 1, 8));   % 1017 characters
            lastwarn('');
            [file, info] = gbd.report.texImage(tex, fullfile(newFolder(tc), 'refused.png'));
            id = drawingWarning();
            tc.verifyEmpty(id);
            tc.verifyEqual(info.reason, 'refused');
            % refused twice: the whole formula, then the line of all eight narrow parts,
            % which is split in two
            tc.verifyEqual(info.refused, 2);
            tc.verifyGreaterThan(numel(info.lines), 1);
            tc.verifyEqual(noSpace(joinTex(info.lines, '\quad ')), noSpace(tex));
            tc.verifyTrue(isfile(file));
        end

        function testUndrawablePartRaises(tc)
            % never shown as raw LaTeX: a part the interpreter cannot draw is an error
            folder = newFolder(tc);
            tc.verifyError(@() gbd.report.texImage('\frac{a}{b},\quad \notacommand{x}', ...
                fullfile(folder, 'bad.png')), 'gbd:report:tex');
            tc.verifyFalse(isfile(fullfile(folder, 'bad.png')));
            tc.verifyError(@() gbd.report.texImage('', fullfile(folder, 'empty.png')), 'gbd:report:tex');
        end

        % ---- HTML report
        function testHtmlIsUtf8(tc)
            file = fullfile(tc.Out, 'tr', 'index.html');
            html = readUtf8(file);
            tc.verifySubstring(html, '<meta charset="utf-8">');
            tc.verifySubstring(html, '<html lang="tr">');
            for s = {'σ<sub>H</sub>', 'ω<sub>out</sub>', 'N·m', '±', 'İkinci kademe', 'Kütle dökümü', '√MPa'}
                tc.verifySubstring(html, s{1});
            end
            bytes = readBytes(file);
            tc.verifyNotEmpty(strfind(bytes, uint8([207 131])), 'σ as its UTF-8 bytes');
        end

        function testHtmlShowsNotes(tc)
            tr = readUtf8(fullfile(tc.Out, 'tr', 'index.html'));
            en = readUtf8(fullfile(tc.Out, 'en', 'index.html'));
            ids = {tc.Study.trace.id};
            tc.assertNotEmpty([tc.Study.trace.note_tr]);
            for e = reshape(tc.Study.trace, 1, [])           % a step whose guide says all has no note
                if ~isempty(e.note_tr)
                    tc.verifySubstring(tr, shownHtml(e.note_tr, 'tr', ids, true), e.id);
                    tc.verifySubstring(en, shownHtml(e.note_en, 'en', ids, true), e.id);
                end
                tc.verifySubstring(tr, gbd.ui.prose(e.title_tr, 'html'), e.id);
                tc.verifySubstring(en, gbd.ui.prose(e.title_en, 'html'), e.id);
            end
        end

        function testInstalledMassSection(tc)
            % the estimated installed mass in a section of its own, not in the summary
            D = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'mass_split.csv'), ...
                {'detailed_kg', 'app_kg'});
            more = sum(D.detailed_kg - D.app_kg);               % where the difference comes from
            for lang = {'tr', 'en'}
                html = readUtf8(fullfile(tc.Out, lang{1}, 'index.html'));
                sec = regexp(html, '<section class="card" id="mass-estimate">.*?</section>', 'match', 'once');
                tc.assertNotEmpty(sec, lang{1});
                tc.verifySubstring(sec, gbd.ui.str('mass_label_rough', lang{1}));
                tc.verifySubstring(textOf(sec), [gbd.ui.fmt(more, lang{1}, 'Decimals', 1) ' kg']);
                tc.verifyEqual(numel(strfind(sec, '<li>')), ...
                    3 + height(gbd.arch.massEstimate([]).anchors));
                tc.verifyEmpty(notationLeaks(textOf(sec)), lang{1});
                tc.verifyFalse(contains(regexp(html, '<pre class="summary">.*?</pre>', 'match', 'once'), ...
                    gbd.ui.str('mass_label_rough', lang{1})));
            end
        end

        function testHtmlEnglish(tc)
            html = readUtf8(fullfile(tc.Out, 'en', 'index.html'));
            tc.verifySubstring(html, '<html lang="en">');
            E = tc.Study.trace;
            for s = {'Inputs', 'Outputs', 'Checks', ['>' gbd.ui.stateWord('pass', 'en') '<'], ['input: ' esc(gbd.ui.readableText('P_TO_kW', 'en'))], ...
                    '<td class="src">assumption of the app: ', ...
                    sprintf('from the calculation: step %d', find(strcmp({E.id}, 'derived.ratio'))), ...
                    sprintf('selected design (from the calculation: step %d)', find(strcmp({E.id}, 'select')))}
                tc.verifySubstring(html, s{1});
            end
            src = regexp(html, '<td class="src">(.*?)</td>', 'tokens');
            src = [src{:}];
            tc.verifyNotEmpty(src);
            hits = regexp(src, '(^|; )(parametre|girdi|varsayım|iz|hesaptan):', 'match', 'once');
            tc.verifyTrue(all(cellfun(@isempty, hits)), strjoin(src(~cellfun(@isempty, hits)), ' | '));
            tc.verifyFalse(contains(html, 'seçilen tasarım'));
            tc.verifyFalse(contains(html, 'Girdiler'));
            % a parameter not given says so in English; the references are English
            tc.verifySubstring(html, ['input: ' esc(gbd.ui.readableText('T_lim_Nm', 'en')) ' (not given)']);
            tc.verifyEmpty(regexp(textOf(html), '\<(P_TO_kW|T_lim_Nm|gbd\.\w+)', 'match'));
            verifySays(tc, html, {{'rule', 'choice'}, 'app'});
        end

        function testEnglishPagesHoldNoTurkishLetters(tc)
            % the English report as text: the src="data:…" values out first, then the tags (textOf)
            txt = textOf(readUtf8(fullfile(tc.Out, 'en', 'index.html')));
            tc.verifyEmpty(regexp(txt, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'));
            tc.verifyFalse(contains(txt, 'deniz seviyesi'));          % a Turkish cell without a Turkish letter is translated too
            % so are the notes in parentheses without a Turkish letter, the pages of the
            % published sources and the words of the summary
            for w = asciiTurkish()
                tc.verifyFalse(contains(txt, w{1}), w{1});
            end
            for k = 1:numel(tc.Study.trace)                           % the English trace of the app as well
                tc.verifyEmpty(regexp(textOf(gbd.report.entryHtml(tc.Study.trace(k), k, 'en', [], 'lang')), ...
                    '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'), tc.Study.trace(k).id);
            end
        end

        function testEnglishNotesInEveryPartOfASource(tc)
            % a note of a source reads in English as a part of it between '; ' as well as
            % the whole of it, and in parentheses after a prefix of its part; the reader
            % sees no code name: a parameter by its label, the code name of the app in
            % parentheses left out, a field of the sizing inputs as an
            % assumption of the app and a step of the trace by its number
            E = tc.Study.trace;
            k = find(strcmp({E.id}, 'derived.tip'));
            e = E(k);
            e.inputs.source{1} = 'parametre: D_prop_m; ISA, deniz seviyesi (gbd.phys.isa)';
            e.inputs.source{2} = 'varsayım: rgb_inputs.x (statik kontrol); iz: stage1 (giriş mili)';
            txt = textOf(gbd.report.entryHtml(e, k, 'en', [], 'lang', 'Steps', {E.id}));
            tc.verifySubstring(txt, ['input: ' gbd.ui.readableText('D_prop_m', 'en') '; ISA, sea level']);
            tc.verifyFalse(contains(txt, 'gbd.phys.isa') || contains(txt, 'D_prop_m'));
            tc.verifySubstring(txt, sprintf(['assumption of the app (static check); ' ...
                'from the calculation: step %d (input shaft)'], find(strcmp({E.id}, 'stage1'))));
        end

        function testSourcesNameNoFileOfTheSizing(tc)
            % what the sizing functions hold: their inputs are assumptions of the app, what
            % they work out is a result of the step. Neither names a file or a line, as a
            % reader has none of them; a standard, a
            % book and a note stay. The trace keeps its own words, which the fixtures record.
            say = {
                'varsayım: rgb_inputs.s0_min', 'uygulamanın varsayımı', 'assumption of the app'
                'varsayım: rgb_inputs.modules (ISO 54)', 'uygulamanın varsayımı (ISO 54)', 'assumption of the app (ISO 54)'
                'varsayım: rgb_inputs.shaft_d0_stage1, shaft_d0_prop', 'uygulamanın varsayımı', 'assumption of the app'
                'varsayım: rgb_inputs.rim × m; iz: b', 'uygulamanın varsayımı × m; hesaptan: 2. adım', ...
                    'assumption of the app × m; from the calculation: step 2'
                'uygulamanın varsayımı: rgb_inputs.tip_clear_min', 'uygulamanın varsayımı', 'assumption of the app'
                'uygulamanın varsayımı: yüzer güneş mili', 'uygulamanın varsayımı: yüzer güneş mili', ''
                'rgb_mass(''gear2'')', 'hesaptan: bu adım', 'from the calculation: this step'
                'rgb_mass(''pinion'') (rgb_layout.m:47)', 'hesaptan: bu adım', 'from the calculation: this step'
                'arama (rgb_search): geçerli tasarımlar', 'arama: geçerli tasarımlar', 'search: valid designs'
                };
            langs = {'tr', 'en'};
            for k = 1:size(say, 1)
                for j = 1:2
                    if ~isempty(say{k, 1 + j})
                        tc.verifyEqual(gbd.report.sourceText(say{k, 1}, langs{j}, {'a', 'b'}), say{k, 1 + j}, say{k, 1});
                    end
                end
            end
            % a reference keeps its documents without the code files
            tc.verifyEqual(gbd.report.sourceText(['Lynwander, bölüm 9, ve sizing/tooth_set_check.m; ' ...
                'GearboxDesigner sizing/tooth_set_check.m (boşluk; payı); ISO 54'], 'tr'), ...
                'Lynwander, bölüm 9; ISO 54');
            % every source and reference of the study, in the page and in the workbook
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = '\w+\.m(?!\w)|\<rgb_|önceki çalışma|earlier (project|study)';
            for lang = langs
                html = readUtf8(fullfile(tc.Out, lang{1}, 'index.html'));
                cells = regexp(html, '<td class="src">.*?</td>|<p class="ref">.*?</p>', 'match');
                tc.verifyGreaterThan(numel(cells), 100);
                bad = cells(~cellfun(@isempty, regexp(cells, file, 'once')));
                tc.verifyEmpty(bad, strjoin(unique(bad), newline));
                book = gbd.report.writeWorkbook(fullfile(folder, [lang{1} '.xlsx']), tc.Study, [], lang{1});
                texts = {};
                for sheet = reshape(sheetnames(book), 1, [])
                    C = readcell(book, 'Sheet', sheet);
                    texts = [texts; C(cellfun(@ischar, C))]; %#ok<AGROW>
                end
                tc.verifyTrue(any(startsWith(texts, regexprep(gbd.ui.str('prefix_app', lang{1}), ':$', ''))), lang{1});
                bad = texts(~cellfun(@isempty, regexp(texts, '\<rgb_|\w_\w+\.m(?!\w)', 'once')));
                tc.verifyEmpty(bad, strjoin(unique(bad), newline));
            end
        end

        function testEnglishTextsHoldNoTurkishWords(tc)
            % the English report and the English trace of the app (the same rendering in
            % the number format of the language) hold none of these Turkish words of
            % units, names, sources and references
            words = {'modül', 'jant', 'dizisi', 'verilmedi', 'raporu', 'bölüm', 'Proje sahibinin'};
            pages = {readUtf8(fullfile(tc.Out, 'en', 'index.html'))};
            E = tc.Study.trace;
            for k = 1:numel(E)
                pages{end + 1} = gbd.report.entryHtml(E(k), k, 'en', [], 'lang'); %#ok<AGROW>
            end
            for p = 1:numel(pages)
                for w = words
                    tc.verifyFalse(contains(pages{p}, w{1}), sprintf('page %d: %s', p, w{1}));
                end
            end
        end

        function testHtmlEscapesText(tc)
            % every inserted text is escaped; an entry without a note has no note block
            res = tc.NoSet;
            res.trace(1).title_tr = 'a < b & "c"';
            res.trace(1).inputs.source{1} = '<script>alert(1)</script>';
            res.trace(1).reference_tr = 'R&D <ref>';
            res.trace(1).note_tr = '';
            res.trace(2).note_tr = 'Not.';
            html = readUtf8(gbd.report.writeHtml(res, newFolder(tc)));
            tc.verifySubstring(html, 'a &lt; b &amp; &quot;c&quot;');
            tc.verifySubstring(html, '&lt;script&gt;alert(1)&lt;/script&gt;');
            tc.verifySubstring(html, 'R&amp;D &lt;ref&gt;');
            tc.verifyFalse(contains(html, '<script>'));
            tc.verifyFalse(contains(html, '<ref>'));
            entries = regexp(html, '<section class="card entry".*?</section>', 'match');
            tc.assertNumElements(entries, numel(res.trace));
            tc.verifyFalse(contains(entries{1}, 'class="note"'));
            tc.verifySubstring(entries{2}, 'class="note"');           % the next one keeps its note
        end

        function testHtmlNumbersUseDotAndUnits(tc)          % in any Windows locale
            html = readUtf8(fullfile(tc.Out, 'tr', 'index.html'));
            num = regexp(html, '<td class="num">(.*?)</td>', 'tokens');
            num = [num{:}];
            tc.verifyNotEmpty(num);
            % an infinite number is ∞ with its reason, never Inf
            one = '-?\d+(\.\d+)?(×10<sup>−?\d+</sup>)?|—|−?∞ \((sınırsız|yük yok)\)';
            ok = ~cellfun(@isempty, regexp(num, ['^(' one ')$|^\[((' one ')[ ;]*)*\]$'], 'once'));
            tc.verifyTrue(all(ok), strjoin(unique(num(~ok)), ' | '));
            % a value not given (an optional parameter, NaN) reads as a dash
            tc.verifySubstring(html, '<td>T<sub>lim</sub></td><td class="num">—</td><td class="unit">N·m</td>');
            tc.verifyFalse(contains(html, '>NaN<'));
            % every row with a number shows its unit
            rows = regexp(html, '<tr>(.*?)</tr>|<tr class="[a-z]+">(.*?)</tr>', 'match');
            rows = rows(contains(rows, '<td class="num">'));
            unit = regexp(rows, '<td class="unit">([^<]+)</td>', 'tokens', 'once');
            tc.verifyFalse(any(cellfun(@isempty, unit)), 'a row with a number but no unit');
            % the checks take their unit from the entry's tables
            tc.verifyMatches(html, '<td>L<sub>10,mis</sub></td><td class="num">[^<]+</td><td class="op">≥</td><td class="num">[^<]+</td><td class="unit">h</td>');
            tc.verifyMatches(html, '<td>DN<sub>in</sub></td><td class="num">[^<]+</td><td class="op">≤</td><td class="num">[^<]+</td><td class="unit">mm·rpm</td>');
            tc.verifyMatches(html, '<td>m<sub>drawn</sub></td><td class="num">[^<]+</td><td class="op">≤</td><td class="num">[^<]+</td><td class="unit">kg</td>');
        end

        function testHtmlHasNoDecimalComma(tc)              % decimal point in the report
            % The tables and the summary of the study pages write their numbers with a
            % decimal point in both languages (the formulas are images): no digits that
            % start a number, then a comma and a digit. The English page has no decimal
            % comma anywhere outside the guides of its steps; a guide groups the thousands of
            % its English numbers with a comma (22,000), so in a guide every number with a
            % comma is whole groups of three digits after the first (1,240,000.5), and no
            % other. The notes and references of the Turkish page are Turkish text and write
            % their decimals with a comma, as the footer says, and so does the column
            % of the sources (g: "NIST: 9,80665 m/s²"), left out on the Turkish page. The
            % subscripts of a symbol continue its name and are no number: L_10,100 is L10
            % at 100 % torque, and the page typesets them (L<sub>10,100</sub>): they are
            % left out. The validation section is left out: it shows the recorded run
            % messages and published citations, with their grouped thousands and the
            % patent number US 2,936,655 (testValidationSectionInTheReport checks it); so
            % is the section of the design warnings, whose messages are text in the
            % number format of their language, as the notes. The names the sources and
            % values give (an engine of 1,200 shp, a steel of σHlim 1,500) are English
            % text too: on the English page a number with a comma is whole groups of
            % three, the thousands, and never a decimal comma. The name of a choice, "Normal
            % temizlik (eC = 0,5, ...)", is text as well: the value cell of such an input is
            % left out.
            for lang = {'tr', 'en'}
                html = withoutValidation(readUtf8(fullfile(tc.Out, lang{1}, 'index.html')));
                tc.verifySubstring(html, '<td>L<sub>10,100</sub></td>');
                html = regexprep(html, '<sub>.*?</sub>', '');
                html = regexprep(html, '(<tr id="param-[^"]*"><td>[^\n]*?</td>)<td class="txt">[^\n]*?</td>', '$1');
                if strcmp(lang{1}, 'tr')
                    html = regexprep(html, '<td class="src">.*?</td>', '');
                end
                parts = [regexp(html, '<td[^>]*>.*?</td>', 'match'), ...
                    regexp(html, '<pre class="summary">.*?</pre>', 'match')];
                hits = regexp([parts{:}], '(?<![\w.])\d+,\d+', 'match');
                if strcmp(lang{1}, 'en')
                    hits = notThousands(hits);
                end
                tc.verifyEmpty(hits, [lang{1} ': ' strjoin(hits, ' | ')]);
            end
            en = withoutValidation(readUtf8(fullfile(tc.Out, 'en', 'index.html')));
            guides = regexp(en, '<div class="guide">.*?</div>', 'match');
            tc.assertNotEmpty(guides);
            page = regexprep(regexprep(en, '<div class="guide">.*?</div>', ''), '<sub>.*?</sub>', '');
            hits = notThousands(regexp(page, '(?<![\w.,])\d+(,\d+)+', 'match'));
            tc.verifyEmpty(hits, ['en: ' strjoin(hits, ' | ')]);
            words = regexprep([guides{:}], '<sub>.*?</sub>', ' ');           % subscripts name, not number
            numbers = regexp(words, '(?<![\w.,])\d+(,\d+)+(\.\d+)?(?![\d,])', 'match');
            tc.verifyNotEmpty(numbers);                                      % 22,000 rpm and the like
            % thousands groups of three, the first never starting with 0 (0,850 is no number)
            bad = numbers(cellfun(@isempty, regexp(numbers, '^[1-9]\d{0,2}(,\d{3})+(\.\d+)?$', 'once')));
            tc.verifyEmpty(bad, ['en guide: ' strjoin(bad, ' | ')]);
            verifySays(tc, en, {0.5, 'kg', 'lightest', 'design'});       % the select reference
            tr = readUtf8(fullfile(tc.Out, 'tr', 'index.html'));
            verifySays(tc, tr, {0.5, 'kg', 'en hafif', 'tasarım'});
            tc.verifyMatches(tr, '\d,\d+ (kg|kW|mm|m)\>');                 % the notes
            % a flat-rated engine: the CT7-9B (1305 kW, corner 34 °C) at a rating of 1.18 %
            % for 1300 kW on an ISA+20 °C day, where it holds 1289.5 kW only. Its table
            % writes every number with a decimal point and no thousands separator, the
            % texts written from a number too: the hottest day the rating holds
            % (ISA+19.9… °C, not ISA+19,9) and the power the engine gives on the hottest
            % day in the text of an engine that falls short (1289.5…, not 1.289,5 or 1,289.5)
            reg = studyRegistry();
            gbd.lib.applyEngine(reg, 'ct7_9');
            reg.set('P_req_kW', 1300);
            reg.set('dT_hot_C', 20);
            reg.set('flat_pct', 1.18);
            res = gbd.run(reg);                                     % stops at its inputs
            F = gbd.phys.flatRatingOf(res.params);
            tc.assertEqual(F.R.status, 'insufficient');
            tc.assertGreaterThan(F.R.P_avail_hot, 1000);
            for lang = {'tr', 'en'}
                L = lang{1};
                html = readUtf8(gbd.report.writeHtml(res, newFolder(tc), L));
                sec = regexp(html, '<h3 id="flat-rating">.*?</table>', 'match', 'once');
                tc.assertNotEmpty(sec, L);
                cells = regexp(sec, '<td[^>]*>.*?</td>', 'match');
                hits = regexp([cells{:}], '[\d.,]*\d,\d[\d.,]*', 'match');
                tc.verifyEmpty(hits, [L ' flat rating: ' strjoin(hits, ' | ')]);
                label = regexptranslate('escape', gbd.ui.prose(gbd.ui.str('flat_row_corner_new', L), 'html'));
                day = regexp(sec, ['<td>' label '</td><td class="txt">ISA\+(\d+\.\d+) °C</td>'], ...
                    'tokens', 'once');
                tc.assertNotEmpty(day, [L ' the hottest day the rating holds']);
                tc.verifyEqual(str2double(day{1}), F.R.T_corner_new_dT, 'RelTol', 1e-5, L);
                [before, after] = strtok(esc(gbd.ui.str('flat_none_insufficient', L)), '%');
                power = regexp(sec, [regexptranslate('escape', before) '(\d+\.\d+)' ...
                    regexptranslate('escape', after(3:end))], 'tokens', 'once');
                tc.assertNotEmpty(power, [L ' the power on the hottest day']);
                tc.verifyEqual(str2double(power{1}), F.R.P_avail_hot, 'RelTol', 1e-5, L);
            end
        end

        function testFlatRatingTableRoundsBoundsInward(tc)
            % the report's flat rating table rounds a bound inward, as the app does, so that a
            % value typed in as shown is allowed. The CT7-9B for 1300 kW on an ISA+21.5 °C day
            % at a rating of 1.2 %: the power it gives then, 1266.3752… kW, reads 1266.37 in
            % its row and in the text that says to lower the aircraft's power to it (1266.38
            % would still be too much), and the hottest day the rating holds, ISA+20.01359… °C,
            % reads 20.0135. From an airfield at 3500 m that day is ISA−2.36236… °C: down is
            % the lower temperature, −2.36237. The largest rating goes down, the smallest up.
            % Each value going down here would go up when rounded to nearest
            for h = [0 3500]
                reg = studyRegistry();
                gbd.lib.applyEngine(reg, 'ct7_9');
                reg.set('P_req_kW', 1300);
                reg.set('dT_hot_C', 21.5);
                reg.set('h_TO_m', h);
                reg.set('flat_pct', 1.2);
                res = gbd.run(reg);                                 % stops at its inputs
                F = gbd.phys.flatRatingOf(res.params);
                tc.assertEqual(F.R.status, 'insufficient');
                down = {'flat_row_rec', F.R.P_avail_hot                 % the text of none
                    'flat_row_hot_power', F.R.P_avail_hot
                    'flat_row_corner_new', F.R.T_corner_new_dT
                    'flat_row_max', F.pct_hi};
                for lang = {'tr', 'en'}
                    html = readUtf8(gbd.report.writeHtml(res, newFolder(tc), lang{1}));
                    for k = 1:size(down, 1)
                        [id, x] = down{k, :};
                        at = sprintf('%s, h = %d m, %s', id, h, lang{1});
                        tc.assertGreaterThan(round(x, 6, 'significant'), x, at);
                        shown = flatNumber(html, id, lang{1});
                        tc.verifyLessThanOrEqual(shown, x, at);
                        tc.verifyEqual(shown, x, 'RelTol', 1e-5, at);
                    end
                    shown = flatNumber(html, 'flat_row_min', lang{1});
                    tc.verifyGreaterThanOrEqual(shown, F.R.pct_min - 1e-9, lang{1});
                    tc.verifyEqual(shown, F.R.pct_min, 'RelTol', 1e-5, lang{1});
                end
            end
        end

        function testHtmlListsTheInputsWithTheirSources(tc)
            % the section "Girdiler ve kısıtlar" / "Inputs and constraints", before the
            % steps: every parameter by input step with its label (id), value, unit and
            % source, the source in the language of the page; a derived value is marked
            % computed, with its formula; an input not given or not entered says so
            defs = gbd.params.definitions();
            W = struct('tr', struct('user', 'kullanıcı', 'none', 'girilmedi', 'computed', 'hesap: '), ...
                'en', struct('user', 'user', 'none', 'not entered', 'computed', 'calculated: '));
            for lang = {'tr', 'en'}
                L = lang{1};
                html = readUtf8(fullfile(tc.Out, L, 'index.html'));
                sec = inputsSection(html);
                tc.assertNotEmpty(sec, L);
                tc.verifySubstring(sec, ['<h2>' esc(gbd.ui.str('html_params', L)) '</h2>']);
                tc.verifyLessThan(strfind(html, 'id="inputs"'), strfind(html, '<nav class="card">'));
                for d = defs
                    row = rowOf(sec, d.id);
                    tc.assertNotEmpty(row, [L ' ' d.id]);
                    tc.verifySubstring(row, ['<td>' gbd.ui.symbolHtml(d.id, L) '</td>'], d.id);
                    tc.verifyFalse(contains(d.id, '_') && contains(regexprep(row, '<tr id="[^"]*">', ''), d.id), d.id);
                    if strcmp(d.kind, 'derived')
                        tc.verifySubstring(row, ['<td class="src">' esc(W.(L).computed)], d.id);
                    elseif any(strcmp(d.id, {'T_lim_Nm', 'M_tip_static_max', 'offset_min_mm', 'P_req_kW', ...
                            'T_corner_C', 'flat_pct', 'T_transient_Nm', 'S_wing_m2', 'b_wing_m', 'V_climb_kmh', ...
                            'prop_chord_mm', 'prop_cg_mm', 'mission_V_kmh', 'mission_h_m', 'M_shaft_Nm', 'goal_eta_min_pct', ...
                            'goal_life_min_h', 'goal_D_max_mm', 'goal_L_max_mm', 'goal_dry_min', 'goal_dry_pct'})) ...
                            || startsWith(d.id, 'goal_w_')                              % not given
                        tc.verifySubstring(row, ['<td class="src">' W.(L).none '</td>'], d.id);
                        tc.verifySubstring(row, '<td class="num">—</td>', d.id);
                    else
                        tc.verifySubstring(row, ['<td class="src">' W.(L).user '</td>'], d.id);
                    end
                end
                % the gyroscopic moment with its formula, the rates of the manoeuvre as inputs
                tc.verifySubstring(rowOf(sec, 'M_gyro_Nm'), 'Ω<sub>yaw,use</sub>');
                tc.verifySubstring(rowOf(sec, 'gyro_yaw_rads'), '<td class="num">2.5</td><td class="unit">rad/s</td>');
                tc.verifySubstring(rowOf(sec, 'gyro_pitch_rads'), '<td class="num">1</td><td class="unit">rad/s</td>');
                tc.verifySubstring(rowOf(sec, 'gear_steel'), ...
                    ['<td class="txt">' esc(gbd.ui.choiceName('gear_steel', 'carb_1500', L)) '</td>']);
            end
            % the sources of the library, a default and the script, on both pages
            reg = gbd.params.Registry();
            gbd.lib.applyEngine(reg, 'study_t700');
            gbd.lib.applyPropeller(reg, 'study_pc12');
            lib = gbd.run(reg);                                     % stops: step 1 not complete
            S = gbd.lib.studyCase();
            S.n_prop_rpm = 1750;
            script = gbd.run(S);                                    % stops: a conflict
            E = gbd.lib.engines();
            engine = E(E.id == "study_t700", :);
            Pr = gbd.lib.propellers();
            prop = Pr(Pr.id == "study_pc12", :);
            expected = {
                lib,     'P_TO_kW',    ['kütüphane: ' char(engine.name_tr) ' ('],  ['library: ' char(engine.name_en) ' (']
                lib,     'D_prop_m',   ['kütüphane: ' char(prop.name_tr) ' ('],    ['library: ' char(prop.name_en) ' (']
                lib,     'thrust_N',   ['kütüphane: ' char(engine.name_tr) ' ('],  ['library: ' char(engine.name_en) ' (']
                lib,     'aircraft_category', 'varsayılan',        'default'
                lib,     'gyro_nz',    'girilmedi',                'not entered'
                lib,     'engine_id',  'girilmedi',                'not entered'
                script,  'P_TO_kW',    'betik',                    'script'};
            for j = 1:size(expected, 1)
                for k = 1:2
                    L = {'tr', 'en'};
                    html = readUtf8(gbd.report.writeHtml(expected{j, 1}, newFolder(tc), L{k}));
                    row = rowOf(inputsSection(html), expected{j, 2});
                    tc.verifySubstring(row, ['<td class="src">' esc(expected{j, 2 + k})], ...
                        [expected{j, 2} ' ' L{k}]);
                end
            end
            % the English page names the engine or propeller of a library value by its
            % name (no id) and its document in English
            sec = inputsSection(readUtf8(gbd.report.writeHtml(lib, newFolder(tc), 'en')));
            tc.verifySubstring(rowOf(sec, 'P_TO_kW'), ['<td class="src">' ...
                gbd.ui.prose(['library: ' char(engine.name_en) ' (' char(engine.source_en) ')'], 'html') '</td>']);
            tc.verifySubstring(rowOf(sec, 'D_prop_m'), ['<td class="src">' ...
                gbd.ui.prose(['library: ' char(prop.name_en) ' (' char(prop.source_en) ')'], 'html') '</td>']);
        end

        function testExampleSourcesInEnglish(tc)
            % a value of an example reads "örnek: <name> (<source>)" on the Turkish page and
            % "example: <name> (<source_en>)" with the English source of its row on the
            % English page, a library value of it with the English source of its library
            % row; the English page holds no Turkish letter and no Turkish word of the
            % report texts (a stand-in run of the example ct7_9)
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, "ct7_9");
            res = gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'S1')));
            tc.assertTrue(res.ok, res.message);
            X = gbd.lib.examples();
            row = X(X.example == "ct7_9" & X.param == "axis_layout", :);
            E = gbd.lib.engines();
            engine = E(E.id == "ct7_9", :);
            name = @(L) char(X.value(X.example == "ct7_9" & X.param == "name_" + L));
            pages = struct('tr', {{['örnek: ' name('tr') ' (' char(row.source) ')'], ...
                ['kütüphane: ' char(engine.name_tr) ' (' char(engine.source) ')']}}, ...
                'en', {{['example: ' name('en') ' (' char(row.source_en) ')'], ...
                ['library: ' char(engine.name_en) ' (' char(engine.source_en) ')']}});
            for lang = {'tr', 'en'}
                html = readUtf8(gbd.report.writeHtml(res, newFolder(tc), lang{1}));
                sec = inputsSection(html);
                tc.verifySubstring(rowOf(sec, 'axis_layout'), ['<td class="src">' ...
                    gbd.ui.prose(pages.(lang{1}){1}, 'html') '</td>'], lang{1});
                tc.verifySubstring(rowOf(sec, 'P_TO_kW'), ['<td class="src">' ...
                    gbd.ui.prose(pages.(lang{1}){2}, 'html') '</td>'], lang{1});
            end
            txt = textOf(html);                                     % the English page
            tc.verifyEmpty(regexp(txt, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'));
            for w = asciiTurkish()
                tc.verifyFalse(contains(txt, w{1}), w{1});
            end
        end

        function testHtmlFailedRun(tc)
            % stopped before M1: the message and no trace; the footer says that the
            % message keeps the number format of its language
            folder = newFolder(tc);
            html = readUtf8(gbd.report.writeHtml(tc.Conflict, folder));
            tc.verifySubstring(html, gbd.ui.prose(tc.Conflict.message, 'html'));
            tc.verifySubstring(html, esc(gbd.ui.str('html_no_trace', 'tr')));
            tc.verifyEmpty(dir(fullfile(folder, 'img', '*.png')));
            tc.verifySubstring(html, ['<footer>' esc(gbd.ui.str('html_footer', 'tr')) '</footer>']);
            verifySays(tc, {gbd.ui.str('html_footer', 'tr'), gbd.ui.str('html_footer', 'en')}, {struct('tr', 'mesaj', 'en', 'message')});
            % stopped by the axis offset limit: the entries it reached, the failed check;
            % the mass entry, which has no check, says so
            folder = newFolder(tc);
            html = readUtf8(gbd.report.writeHtml(tc.NoOffset, folder, 'en'));
            tc.verifySubstring(html, gbd.ui.prose(tc.NoOffset.message_en, 'html'));
            for e = reshape(tc.NoOffset.trace, 1, [])
                tc.verifySubstring(html, ['id="' e.id '"']);
            end
            tc.verifyEqual(tc.NoOffset.trace(end).id, 'select');
            tc.verifySubstring(html, esc(gbd.ui.str('html_no_checks', 'en')));
            tc.verifySubstring(html, ['>' gbd.ui.stateWord('fail', 'en') '<']);
            verifySays(tc, html, {'lightest', 'design', 'pitch line speed', 'limit', 'offset', 'step', ...
                numel(tc.NoOffset.trace)});
            tc.verifyEqual(numel(dir(fullfile(folder, 'img', '*.png'))), numel(tc.NoOffset.trace));
        end

        function testHtmlNoticeOnTheDataOfTheDesign(tc)
            % a case that leaves the study with its values gets the notice that they stay the
            % study's above the summary (gbd.lib.dataNotice), with the
            % sentence on CS 23 when its MTOW is above 8,618 kg; the study gets none, and
            % the study with only a larger MTOW gets that sentence alone
            res = tc.Study;
            res.params.prop_blades = 4;                % another propeller: the case leaves the study
            res.params.MTOW_kg = 20000;
            for lang = {'tr', 'en'}
                L = lang{1};
                head = extractBefore(readUtf8(gbd.report.writeHtml(res, newFolder(tc), L)), '<section class="card">');
                tc.verifySubstring(head, ['<p class="notice">' esc(gbd.lib.dataNotice(res, L)) '</p>'], L);
                tc.verifySubstring(head, esc(gbd.ui.str('owndata_study_moved', L)), L);
                tc.verifySubstring(head, esc(sprintf(gbd.ui.str('note_study_mtow', L), gbd.ui.fmt(20000, L))), L);
                tc.verifyFalse(contains(readUtf8(fullfile(tc.Out, L, 'index.html')), 'class="notice"'), L);
            end
            % the study with only its MTOW above that of CS 23: the sentence on CS 23 alone
            res = tc.Study;
            res.params.MTOW_kg = 56000;
            for lang = {'tr', 'en'}
                L = lang{1};
                head = extractBefore(readUtf8(gbd.report.writeHtml(res, newFolder(tc), L)), '<section class="card">');
                tc.verifySubstring(head, ['<p class="notice">' ...
                    esc(sprintf(gbd.ui.str('note_study_mtow', L), gbd.ui.fmt(56000, L))) '</p>'], L);
                tc.verifyFalse(contains(head, esc(gbd.ui.str('owndata_study_moved', L))), L);
            end
        end

        function testHtmlComparesTheArchitectures(tc)
            % an automatic run of two ranked stand-ins, S1 of 52 kg and S2 of 50 kg, shows
            % S2: the page compares the candidates (arch-compare: each code with its
            % name, rank, mass, the mass above the lightest and its label), gives S1 a
            % section of its own trace (cand-S1, the ids of its entries prefixed, its
            % formula images named after it) and has the notice on the study's
            % assumptions, as S2 is not M1; every id of the page stands once and every
            % image it shows is written. The English page holds no Turkish letter or word
            res = autoRun(stubCatalog(struct('code', {'S1', 'S2'}, 'mass', {52, 50})));
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(res.arch, 'S2');
            for lang = {'tr', 'en'}
                L = lang{1};
                folder = newFolder(tc);
                html = readUtf8(gbd.report.writeHtml(res, folder, L));
                cmp = regexp(html, '<section class="card" id="arch-compare">.*?</section>', 'match', 'once');
                tc.assertNotEmpty(cmp, L);
                cells = {'S1', '2', '52', '2'; 'S2', '1', '50', '0'};     % code, rank, mass, Δm
                for j = 1:2
                    code = cells{j, 1};
                    row = regexp(cmp, ['<tr[^>]*><td>(<a [^>]*>)?' code '(</a>)?</td>.*?</tr>'], 'match', 'once');
                    tc.assertNotEmpty(row, [L ' ' code]);
                    tc.verifySubstring(row, ['<td>' esc(res.catalog(j).describe(res.candidates(j).R.best, L).name) ...
                        '</td>'], [L ' ' code]);
                    tc.verifySubstring(row, sprintf(['<td class="num">%s</td><td class="num">%s</td>' ...
                        '<td class="num">%s</td><td class="unit">kg</td><td class="num">–</td>'], cells{j, 2:4}), [L ' ' code]);
                    tc.verifySubstring(row, ['<td>' gbd.ui.str('arch_label_experimental', L) '</td>'], [L ' ' code]);
                end
                tc.verifySubstring(cmp, '<a href="#cand-S1">S1</a>');
                tc.verifySubstring(html, 'id="cand-S1"');
                % its state as the summary writes it, the mass with a decimal point
                tc.verifySubstring(html, sprintf('<p class="muted">%s</p>', ...
                    esc(sprintf(gbd.ui.str('sum_rank_value', L), '2', '52.00'))), L);
                tc.verifyFalse(contains(html, 'id="cand-S2"'));
                for id = {'teeth.rules', 'select'}
                    tc.verifySubstring(html, ['id="cand-S1-' id{1} '"']);
                    tc.verifySubstring(html, ['id="' id{1} '"']);      % the shown candidate's entry
                end
                tc.verifySubstring(html, esc(gbd.ui.str('owndata_study_moved', L)));
                ids = regexp(html, '\sid="([^"]*)"', 'tokens');
                ids = [ids{:}];
                tc.verifyEqual(numel(unique(ids)), numel(ids), L);
                src = regexp(html, '<img src="([^"]*)"', 'tokens');
                src = [src{:}];
                tc.verifyTrue(any(strcmp(src, 'img/s1_01_teeth_rules.png')), strjoin(src, ' | '));
                tc.verifyTrue(all(isfile(fullfile(folder, src))), [L ': ' strjoin(src, ' | ')]);
            end
            txt = textOf(html);                                         % the English page
            tc.verifyEmpty(regexp(txt, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'));
            for w = asciiTurkish()
                tc.verifyFalse(contains(txt, w{1}), w{1});
            end
        end

        function testValidationSectionInTheReport(tc)
            % the report of a run that shows M1 (the study) has its validation: the word of the label data/labels.csv records for M1,
            % its basis and the rows of M1 in data/validation.csv, one table row each
            % with its published value and its source (source_en on the English page),
            % and no row of another architecture. The English section holds no Turkish
            % letter or word
            res = tc.Study;
            tc.assertEqual(res.arch, 'M1');
            L = gbd.arch.label('M1');
            root = fileparts(fileparts(mfilename('fullpath')));
            R = gbd.lib.readLibrary(fullfile(root, 'data', 'validation.csv'), ...
                {'stage', 'published', 'app', 'deviation_pct', 'pass'});
            mine = R(R.arch == "M1", :);
            tc.assertNotEmpty(mine);
            for lang = {'tr', 'en'}
                g = lang{1};
                html = readUtf8(gbd.report.writeHtml(res, newFolder(tc), g));
                sec = regexp(html, '<section class="card" id="validation">.*?</section>', 'match', 'once');
                tc.assertNotEmpty(sec, g);
                tc.verifySubstring(sec, esc(gbd.arch.labelWord('M1', g)), g);
                tc.verifySubstring(sec, gbd.ui.prose(L.(['basis_' g]), 'html'), g);
                body = regexp(sec, '<tbody>.*</tbody>', 'match', 'once');
                tc.verifyNumElements(strfind(body, '<tr>'), height(mine), g);
                src = mine.source;
                if strcmp(g, 'en')
                    src = mine.source_en;
                end
                for k = 1:height(mine)
                    tc.verifySubstring(sec, ['<td class="src">' gbd.ui.prose(char(src(k)), 'html') '</td>'], ...
                        sprintf('%s %d', g, k));
                end
                tc.verifySubstring(sec, '<td class="num">3.125</td>', g);       % the published first stage of the T56
                for other = {'PT6A', 'CT7', 'pt6_ts1'}                    % the examples of M2, M3 and M4
                    tc.verifyFalse(contains(sec, other{1}), [g ' ' other{1}]);
                end
            end
            txt = textOf(sec);                                          % the English section
            tc.verifyEmpty(regexp(txt, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'));
            for w = asciiTurkish()
                tc.verifyFalse(contains(txt, w{1}), w{1});
            end
            % M1 is validated, as the published data of the T56-A-1 were expected to
            % validate it: its basis says nothing of an expectation
            tc.verifyFalse(contains(sec, {'expected to be validated', 'design document'}));
            % a run that shows M4 (the design case of M4: a stand-in named after a real
            % architecture would give the design warnings of the report no design of it
            % to read) names its stage-level case by its dictionary name, in the table
            % and the basis, and shows no raw identifier
            res = designCase('M4');
            tc.assertEqual(res.arch, 'M4');
            for lang = {'tr', 'en'}
                g = lang{1};
                html = readUtf8(gbd.report.writeHtml(res, newFolder(tc), g));
                sec = regexp(html, '<section class="card" id="validation">.*?</section>', 'match', 'once');
                tc.assertNotEmpty(sec, g);
                name = esc(gbd.ui.str('val_case_pt6_ts1', g));
                tc.verifySubstring(sec, ['<tr><td>' name '</td>'], g);
                tc.verifySubstring(sec, gbd.ui.prose(gbd.arch.label('M4').(['basis_' g]), 'html'), g);
                tc.verifySubstring(gbd.arch.label('M4').(['basis_' g]), gbd.ui.str('val_case_pt6_ts1', g), g);
                tc.verifyEmpty(regexp(textOf(sec), '[a-z]_[a-z0-9]', 'match', 'once'), g);
            end
        end

        function testHtmlShowsTheStepsOfAFailedCandidate(tc)
            % an automatic run whose one candidate fails (M1 finds no tooth set for i =
            % 33.3 with five planets) shows no architecture and its trace ends at the
            % selection: the comparison names the failure, and the candidate, which gave
            % no design to describe, by its code and short name as the architecture
            % choice reads (no tooth type); the candidate's own steps stand in its
            % section, its images named after it; a report written over it into the same
            % folder removes them
            C = gbd.arch.catalog();
            C = C(strcmp({C.code}, 'M1'));          % any other architecture would be searched too
            reg = studyRegistry();
            reg.set('architecture', 'auto');
            reg.set('planet_counts', 5);
            reg.set('n_prop_rpm', 660);
            res = gbd.run(reg, 'Catalog', C);
            tc.assertFalse(res.ok);
            tc.assertEqual(res.arch, '');
            tc.assertEqual(res.trace(end).id, 'arch.select');
            tc.assertEqual({res.candidates.status}, {'failed'});
            folder = newFolder(tc);
            html = readUtf8(gbd.report.writeHtml(res, folder));
            cmp = regexp(html, '<section class="card" id="arch-compare">.*?</section>', 'match', 'once');
            tc.verifySubstring(cmp, gbd.ui.prose(gbd.arch.reasonText(res.candidates, 'tr'), 'html'));
            tc.verifySubstring(cmp, gbd.ui.str('arch_status_failed', 'tr'));
            tc.verifySubstring(cmp, '<td>M1 · kaçık birinci kademe + planet</td>');
            tc.verifyFalse(contains(cmp, 'helisel'));
            tc.verifySubstring(html, 'id="cand-M1"');
            tc.verifySubstring(html, sprintf('<p class="muted">%s. %s</p>', ...
                esc(gbd.ui.str('arch_status_failed', 'tr')), gbd.ui.prose(gbd.arch.reasonText(res.candidates, 'tr'), 'html')));
            for e = reshape(res.candidates.trace, 1, [])
                tc.verifySubstring(html, ['id="cand-M1-' e.id '"']);
            end
            tc.verifyTrue(isfile(fullfile(folder, 'img', 'm1_01_teeth_rules.png')));
            gbd.report.writeHtml(tc.NoSet, folder);
            tc.verifyFalse(isfile(fullfile(folder, 'img', 'm1_01_teeth_rules.png')));
        end

        function testHtmlOfARunStoppedByItsProgress(tc)
            % a progress function that raises stops an automatic run with an unexpected
            % error: the page is written in both languages with the message, and the
            % comparison names the candidates that did not run by their state and reason
            % beside the one the screening removed
            C = stubCatalog(struct('code', {'S1', 'S2', 'S3'}, 'axis', {'offset', 'offset', 'coaxial'}));
            S = gbd.lib.studyCase();
            S.architecture = 'auto';
            res = gbd.run(S, 'Catalog', C, 'Progress', @(code, k, K) error('test:progress', 'progress failed'));
            tc.assertFalse(res.ok);
            tc.assertEqual({res.candidates.status}, {'not_run', 'not_run', 'screened'});
            fields = struct('tr', 'message', 'en', 'message_en');
            for lang = {'tr', 'en'}
                L = lang{1};
                html = readUtf8(gbd.report.writeHtml(res, newFolder(tc), L));
                tc.verifySubstring(html, esc(res.(fields.(L))), L);
                cmp = regexp(html, '<section class="card" id="arch-compare">.*?</section>', 'match', 'once');
                tc.assertNotEmpty(cmp, L);
                for c = reshape(res.candidates, 1, [])
                    row = regexp(cmp, ['<tr[^>]*><td>' c.code '</td>.*?</tr>'], 'match', 'once');
                    tc.assertNotEmpty(row, [L ' ' c.code]);
                    tc.verifySubstring(row, ['<td>' esc(gbd.ui.str(['arch_status_' c.status], L)) '</td>'], ...
                        [L ' ' c.code]);
                    tc.verifySubstring(row, ['<td>' esc(c.(['reason_' L])) '</td>'], [L ' ' c.code]);
                end
            end
        end

        function testFooterSaysTheSameInBothLanguages(tc)
            % the footer of the page says in both languages which numbers have a decimal
            % point and which follow the usage of the page's language: the notes, the
            % sources, the reasons for the arrangements and the message of a run without a
            % design
            tr = gbd.ui.str('html_footer', 'tr');
            en = gbd.ui.str('html_footer', 'en');
            for w = {'değiştirilemez', 'ondalık işareti noktadır', 'Notlar', 'kaynaklar', ...
                    'düzenlerin nedenleri', 'Tasarım bulunamadığında çıkan mesaj', ...
                    'Türkçe yazımı kullanır (2,5 ve 1.703,5 gibi)'}
                tc.verifySubstring(tr, w{1});
            end
            for w = {'cannot be changed', 'use a decimal point', 'The notes', 'the sources', ...
                    'the reasons for the arrangements', 'the message of a calculation without a design', ...
                    'English usage (as in 2.5 and 1,703.5)'}
                tc.verifySubstring(en, w{1});
            end
            html = readUtf8(fullfile(tc.Out, 'en', 'index.html'));
            tc.verifySubstring(html, ['<footer>' esc(en) '</footer>']);
        end

        function testInvalidLanguage(tc)
            tc.verifyError(@() gbd.report.writeHtml(tc.Conflict, newFolder(tc), 'de'), 'gbd:report:lang');
            tc.verifyError(@() gbd.report.figures(tc.Conflict, newFolder(tc), 'de'), 'gbd:report:lang');
        end

        % ---- figures
        function testFiguresFailedRun(tc)
            % the run stopped by the axis offset has the mass and safety entries but no
            % selected design
            folder = newFolder(tc);
            files = gbd.report.figures(tc.NoOffset, folder, 'en');
            [~, names, ext] = cellfun(@fileparts, files, 'UniformOutput', false);
            tc.verifyEqual(sort(strcat(names, ext)), {'mass_breakdown.png', 'safety_factors.png'});
            tc.verifyFalse(isfile(fullfile(folder, 'gearbox_3d.png')));
            % stopped before M1: nothing to draw, and no error
            folder = newFolder(tc);
            tc.verifyEmpty(gbd.report.figures(tc.Conflict, folder));
            tc.verifyEmpty(dir(fullfile(folder, '*.png')));
            % without a folder: the names of the figures the result has the data for,
            % nothing written (what the app's Figures button offers)
            tc.verifyEqual(gbd.report.figures(tc.Study), ...
                {'gearbox_3d.png', 'mass_breakdown.png', 'safety_factors.png'});
            tc.verifyEqual(gbd.report.figures(tc.NoOffset), {'mass_breakdown.png', 'safety_factors.png'});
            tc.verifyEmpty(gbd.report.figures(tc.NoSet));
            tc.verifyEmpty(gbd.report.figures(tc.Conflict));
        end

        function testArchitectureFigureOnlyForAutoRuns(tc)
            % the figure of the architectures belongs to an automatic run: stand-ins run
            % automatically (S3 screened out by its axis, S4 without a tooth set) have it,
            % besides the 3-D view of the shown one (their traces hold no mass or stage
            % entry); a forced stand-in and the forced study have none. Its bars are the
            % ranked candidates in their order
            C = stubCatalog(struct('code', {'S1', 'S2', 'S3', 'S4'}, 'mass', {52, 50, [], []}, ...
                'axis', {'', '', 'coaxial', ''}, 'fail', {'', '', '', 'noset'}));
            auto = autoRun(C);
            tc.assertTrue(auto.ok, auto.message_en);
            forced = gbd.run(gbd.lib.studyCase(), 'Catalog', stubCatalog(struct('code', 'M1')));
            tc.assertTrue(forced.ok, forced.message_en);
            tc.verifyEqual(gbd.report.figures(auto), {'gearbox_3d.png', 'architectures.png'});
            tc.verifyEqual(gbd.report.figures(forced), {'gearbox_3d.png'});
            tc.verifyFalse(any(strcmp(gbd.report.figures(tc.Study), 'architectures.png')));
            folder = newFolder(tc);
            for lang = {'en', 'tr'}
                [files, shown] = gbd.report.figures(auto, folder, lang{1});
                tc.verifyEqual(files, fullfile(folder, {'gearbox_3d.png', 'architectures.png'}), lang{1});
                d = dir(fullfile(folder, 'architectures.png'));
                tc.verifyGreaterThan(d.bytes, 10e3, lang{1});
                tc.verifyEqual({shown.architectures.code}, {'S2', 'S1'}, lang{1});
                tc.verifyEqual([shown.architectures.mass], [50 52], lang{1});
            end
            % the figures of a forced run written into the folder leave no comparison
            gbd.report.figures(forced, folder);
            tc.verifyFalse(isfile(fullfile(folder, 'architectures.png')));
            tc.verifyTrue(isfile(fullfile(folder, 'gearbox_3d.png')));
        end

        function testSafetyFactorsAreTheDimensionlessMinimumChecks(tc)
            [~, shown] = gbd.report.figures(tc.Study, newFolder(tc));
            rows = shown.safety_factors;
            groups = {'stage1', 'stage2', 'layout.shafts', 'layout.bearings'};
            tc.verifyEqual(cellfun(@(g) nnz(strcmp({rows.group}, g)), groups), [6 12 9 1]);
            % not the post gap (mm), the planet bearing life (h), the DN limits (<=)
            tc.verifyFalse(any(ismember({rows.quantity}, {'g_post', 'L_10,mis', 'DN_in', 'DN_mid', 'DN_prop'})));
            tc.verifyEqual({rows(end).group, rows(end).quantity}, {'layout.bearings', 's_0'});
            % every row is its check of the trace, as it stands there
            for r = rows
                e = tc.Study.trace(strcmp({tc.Study.trace.id}, r.group));
                c = e.checks(strcmp({e.checks.quantity}, r.quantity));
                tc.verifyEqual([r.value, r.limit, r.pass], [c.value, c.limit, c.pass], r.quantity);
                tc.verifyEqual(c.op, '>=', r.quantity);
            end
            % each stage is headed as its trace entry is titled, the shafts and bearings
            % by their dictionary rows
            T = gbd.ui.str('tr');
            for r = rows
                e = tc.Study.trace(strcmp({tc.Study.trace.id}, r.group));
                if startsWith(r.group, 'stage')
                    tc.verifyEqual(r.heading, extractBefore(e.title_tr, ':'), r.group);
                else
                    tc.verifyEqual(r.heading, T.(['group_' strrep(r.group, '.', '_')]), r.group);
                end
            end
            tc.verifyEqual(unique({rows.heading}, 'stable'), {'Birinci kademe (kaçık helisel)', ...
                'İkinci kademe (planet)', T.group_layout_shafts, T.group_layout_bearings});
            % and in English, from the English titles
            [~, shown] = gbd.report.figures(tc.Study, newFolder(tc), 'en');
            E = gbd.ui.str('en');
            for r = shown.safety_factors
                if startsWith(r.group, 'stage')
                    e = tc.Study.trace(strcmp({tc.Study.trace.id}, r.group));
                    tc.verifyEqual(r.heading, extractBefore(e.title_en, ':'), r.group);
                end
            end
            tc.verifyEqual(unique({shown.safety_factors.heading}, 'stable'), {'First stage (offset helical)', ...
                'Second stage (planetary)', E.group_layout_shafts, E.group_layout_bearings});
            % the mass figure draws the parts of the mass entry, which add up to the total
            parts = shown.mass_breakdown;
            tc.verifyEqual(sum([parts.mass]), tc.Study.R.best.mass.total, 'AbsTol', 1e-9);
            % one unit rule for the figure and the report: with a unit, S_H of stage1 leaves
            % the safety factors and its check is labelled with that unit
            res = tc.Study;
            res.ok = false;
            res.R = [];
            res.trace = res.trace(strcmp({res.trace.id}, 'stage1'));
            res.trace.outputs.unit{strcmp(res.trace.outputs.name, 'S_H')} = 'MPa';
            folder = newFolder(tc);
            [~, shown] = gbd.report.figures(res, folder);
            tc.verifyEqual({shown.safety_factors.quantity}, {'S_F,1', 'S_F,2', 'S_H,st', 'S_F,1,st', 'S_F,2,st'});
            html = readUtf8(gbd.report.writeHtml(res, folder));
            tc.verifyMatches(html, '<td>S<sub>H</sub></td><td class="num">[^<]+</td><td class="op">≥</td><td class="num">[^<]+</td><td class="unit">MPa</td>');
        end

        function testStaleOutputsRemoved(tc)                % outputs of an earlier run
            % the study's report and figures in one folder, with files of the user's, a
            % picture in img/ among them
            folder = newFolder(tc);
            copyfile(fullfile(tc.Out, 'tr', '*'), folder);
            copyfile(fullfile(tc.Out, 'fig', '*.png'), folder);
            fid = fopen(fullfile(folder, 'notes.txt'), 'w');
            fclose(fid);
            own = {'photo.png', 'Plan_1.png', '1_view.png'};
            for f = own
                copyfile(fullfile(tc.Out, 'fig', 'gearbox_3d.png'), fullfile(folder, 'img', f{1}));
            end
            tc.assertTrue(isfile(fullfile(folder, 'gearbox_3d.png')));
            select = dir(fullfile(folder, 'img', '*_select.png'));      % its number is that of the step
            tc.assertNumElements(select, 1);
            % a failed run written over them leaves none of the study's outputs, and
            % removes nothing but its own images from img/: an M3 run whose designs all
            % exceed the pitch line speed limit, stopped at stage1, so that it has the
            % safety factors of that stage and no mass figure
            res = gbd.run(archCase('M3', 34000, 1384, 'P_TO_kW', 4000, 'P_MC_kW', 4000));
            tc.assertFalse(res.ok);
            tc.assertEqual(res.trace(end).id, 'stage1');
            gbd.report.writeHtml(res, folder);
            files = gbd.report.figures(res, folder);
            tc.verifyFalse(any(isfile(fullfile(folder, {'gearbox_3d.png', 'mass_breakdown.png'}))));
            tc.verifyEqual(files, {fullfile(folder, 'safety_factors.png')});
            tc.verifyTrue(all(isfile(files)));
            pngs = dir(fullfile(folder, 'img', '*.png'));
            left = setdiff({pngs.name}, own);
            tc.verifyNumElements(left, numel(res.trace));
            tc.verifyFalse(isfile(fullfile(folder, 'img', select.name)));
            tc.verifySubstring(readUtf8(fullfile(folder, 'index.html')), gbd.ui.prose(res.message, 'html'));
            tc.verifyTrue(isfile(fullfile(folder, 'notes.txt')));
            tc.verifyTrue(all(isfile(fullfile(folder, 'img', own))), 'a picture of the user''s was removed');
        end

        function testDrawM1UsesDesignDimensions(tc)
            L = tc.Study.R.best;
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            ax = axes(fig);
            p = gbd.viz.drawM1(ax, L);
            % what the views read: the parts in legend order, one object of each with
            % its part as the Tag, the planet count, the label points with their margins
            % (the input one above the input shaft by its radius and 8 mm, the output one
            % 15 mm below the bottom of the propeller flange rim)
            tc.verifyEqual(p.parts, {'pinion', 'gear', 'sun', 'planet', 'ring', 'carrier', 'shaft'});
            tc.verifyEqual(arrayfun(@(h) h.Tag, p.h, 'UniformOutput', false), p.parts);
            tc.verifyEqual(p.counts.planet, sprintf('%d', L.t.N));
            tc.verifyEqual(p.input, [-60, 0, L.s1.g.a + L.inp.sh.d_o / 2 + 8]);
            tc.verifyEqual(p.output, [L.env.L_g + 40, 0, -L.prop.sh.d_o - 15]);
            % the offset pinion above the propeller axis (x), at the first-stage centre distance
            [~, y, z] = partData(ax, 'pinion');
            tc.verifyEqual((max(z) + min(z)) / 2, L.s1.g.a, 'AbsTol', 0.05 * L.s1.mn);
            tc.verifyEqual((max(y) + min(y)) / 2, 0, 'AbsTol', 0.05 * L.s1.mn);
            tc.verifyEqual((max(z) - min(z)) / 2, L.s1.g.d1 / 2 + L.s1.mn, 'AbsTol', 0.05 * L.s1.mn);
            [x, y, z] = partData(ax, 'gear');
            tc.verifyEqual(max(hypot(y, z)), L.s1.g.d2 / 2 + L.s1.mn, 'AbsTol', 0.05 * L.s1.mn);
            tc.verifyEqual(max(x) - min(x), L.s1.b, 'AbsTol', 1e-9);
            % N planets on the planet centre circle, the transparent ring with its outer diameter
            planets = findobj(ax, 'Tag', 'planet', 'Type', 'surface');
            tc.verifyNumElements(planets, L.t.N);
            for p = reshape(planets, 1, [])
                c = [(max(p.YData(:)) + min(p.YData(:))) / 2, (max(p.ZData(:)) + min(p.ZData(:))) / 2];
                tc.verifyEqual(norm(c), (L.s2.ds + L.s2.dp) / 2, 'AbsTol', 0.05 * L.s2.m);
            end
            tc.verifyTrue(all(column(get(findobj(ax, 'Tag', 'ring'), 'FaceAlpha')) < 1));
            [x, y, z] = partData(ax, 'ring');
            tc.verifyEqual(max(hypot(y, z)), L.env.D_h / 2, 'AbsTol', 1e-6);
            tc.verifyEqual(max(x) - min(x), L.s2.b, 'AbsTol', 1e-9);
            [~, y, z] = partData(ax, 'sun');
            tc.verifyEqual(max(hypot(y, z)), L.s2.ds / 2 + L.s2.m, 'AbsTol', 0.05 * L.s2.m);
        end

        % ---- MATLAB script
        function testScriptSetsOnlyIndependentParameters(tc)
            file = fullfile(newFolder(tc), 'study_design.m');
            gbd.report.writeScript(tc.Study, file);
            lines = splitlines(readUtf8(file));
            defs = gbd.params.definitions();
            for d = defs
                assigned = startsWith(lines, ['S.' d.id ' = ']);
                if strcmp(d.kind, 'derived')
                    % a comment with its unit, [–] for a pure number
                    tc.verifyFalse(any(assigned), d.id);
                    comment = lines(startsWith(lines, ['%   ' d.id ' = ']));
                    tc.assertNumElements(comment, 1, d.id);
                    tc.verifySubstring(comment{1}, ['[' d.unit ']'], d.id);
                else
                    tc.verifyEqual(nnz(assigned), 1, d.id);
                end
            end
            % each input with its Turkish name, unit and source
            p = lines{startsWith(lines, 'S.P_TO_kW = ')};
            for s = {'S.P_TO_kW = 895;', 'Kalkış gücü', '[kW]', 'kaynak: kullanıcı'}
                tc.verifySubstring(p, s{1});
            end
            tc.verifySubstring(lines{startsWith(lines, 'S.planet_counts = ')}, '[3 4 5];');
            tc.verifySubstring(lines{startsWith(lines, 'S.T_lim_Nm = ')}, 'S.T_lim_Nm = NaN;');
            tc.verifySubstring(lines{startsWith(lines, 'S.gear_steel = ')}, 'S.gear_steel = ''carb_1500'';');
            txt = strjoin(lines, newline);
            tc.verifySubstring(txt, 'gbd_setup');
            tc.verifySubstring(txt, 'res = gbd.run(S);');
            tc.verifySubstring(txt, 'disp(gbd.ui.prose(gbd.report.summaryText(res, ''tr'', ''point''), ''plain''));');
            tc.verifyFalse(contains(txt, 'iz:'));
        end

        function testScriptPassesCheckcode(tc)
            folder = newFolder(tc);
            for res = {tc.Study, tc.Conflict}
                file = fullfile(folder, 'design_script.m');
                gbd.report.writeScript(res{1}, file);
                msgs = checkcode(file);
                tc.verifyEmpty(msgs, strjoin({msgs.message}, newline));
            end
        end

        function testScriptReproducesFailure(tc)
            folder = newFolder(tc);
            for res = {tc.Conflict, tc.NoSet}
                file = fullfile(folder, 'failed_design.m');
                gbd.report.writeScript(res{1}, file);
                again = runScript(file);
                tc.verifyFalse(again.ok);
                tc.verifyEqual(again.message, res{1}.message);
                tc.verifyEqual({again.trace.id}, {res{1}.trace.id});
            end
        end

        function testScriptNameMustBeRunnable(tc)
            folder = newFolder(tc);
            tc.verifyError(@() gbd.report.writeScript(tc.Conflict, fullfile(folder, 'my design.m')), 'gbd:report:file');
            tc.verifyError(@() gbd.report.writeScript(tc.Conflict, fullfile(folder, 'design.txt')), 'gbd:report:file');
        end
    end
end

function hits = notThousands(hits)
% The numbers with a comma that are no English thousands (whole groups of three).
hits = hits(cellfun(@isempty, regexp(hits, '^[1-9]\d{0,2}(,\d{3})+$', 'once')));
end

function s = shownHtml(text, lang, ids, prose)
% A note, reference or source of the trace of ids as the report shows it in lang: named
% for a reader (gbd.report.sourceText), its symbols typeset (gbd.ui.prose); a note
% (prose true), no source place, with a file of the T700 example in words
% (gbd.report.citationWords).
s = gbd.report.sourceText(text, lang, ids);
if nargin > 3 && prose
    s = gbd.report.citationWords(s, lang);
end
s = gbd.ui.prose(s, 'html');
end

function html = withoutValidation(html)
% A report page without its validation section (the recorded rows of the label) and its
% design warnings (messages in the number format of the language).
html = regexprep(html, '<section class="card" id="(validation|design-warnings)">.*?</section>', '');
end

function w = asciiTurkish()
% Turkish words of the report texts written without a Turkish letter: none may stand on
% an English page (the letters themselves are checked apart).
w = {'her biri', 'statik', 'Tablo', 'seviye', 'kademede', 'ara mil', 'pervane', 'PDF s.', 'dipnot', ...
    'deneysel', 'Mimari', 'Gruplara', 'elendi', 'Aday', 'otomatik', 'Taslak', 'Durum', 'Etiket'};
end

function res = autoRun(C)
% The study as an automatic run over the catalog C (stand-ins): every architecture of C
% that passes the screening is searched.
S = gbd.lib.studyCase();
S.architecture = 'auto';
res = gbd.run(S, 'Catalog', C);
end

function s = inputsSection(html)
% The section of the inputs and constraints of a report page; '' when it has none.
s = regexp(html, '<section class="card" id="inputs">.*?</section>', 'match', 'once');
end

function row = rowOf(section, id)
% The table row of parameter id in the inputs section (its anchor param-<id>); '' when
% it has none.
row = regexp(section, ['<tr id="param-' id '">.*?</tr>'], 'match', 'once');
end

function folder = newFolder(tc)
% A temporary folder of the running test, removed after it.
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end

function [res, printed] = runScript(file) %#ok<INUSD,STOUT> both used through the evalc expression
% Runs a generated script in this function's own, clean workspace and returns its res,
% which the script assigns, and what it printed (gbd_setup and the summary), which is
% kept out of the test log.
printed = evalc('run(file)');
end

function x = flatNumber(html, id, lang)
% The number the row id (flat_row_*) shows in the flat rating table of a report: that of
% its cell, or in a text the one before °C or kW (ISA−2.4 °C is -2.4); NaN for none.
table = regexp(html, '<h3 id="flat-rating">.*?</table>', 'match', 'once');
label = regexptranslate('escape', gbd.ui.prose(gbd.ui.str(id, lang), 'html'));
value = regexp(table, ['<td>' label '</td><td class="\w+">(.*?)</td>'], 'tokens', 'once');
number = regexp(char(value), '(−?\d+(?:\.\d+)?)(?: °C| kW|$)', 'tokens', 'once');
x = str2double(strrep(char(number), '−', '-'));
end

function txt = readUtf8(file)
txt = native2unicode(readBytes(file), 'UTF-8');
end

function b = readBytes(file)
fid = fopen(file, 'r');
c = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8').';
end

function s = esc(s)
% HTML escaping as the report does it.
s = strrep(s, '&', '&amp;');
s = strrep(s, '<', '&lt;');
s = strrep(s, '>', '&gt;');
s = strrep(s, '"', '&quot;');
s = strrep(s, '''', '&#39;');
end

function tex = joinTex(parts, sep)
% parts joined with sep, by default ',\quad ' (strjoin would read the backslash as an
% escape); the lines of texImage join with '\quad ', as each keeps its comma.
if nargin < 2
    sep = ',\quad ';
end
tex = parts{1};
for k = 2:numel(parts)
    tex = [tex sep parts{k}]; %#ok<AGROW>
end
end

function s = noSpace(s)
% The formula without spaces, \quad separators and the {} before the operator of a
% continuation line: equal for a formula and its lines.
s = regexprep(s, '\s|\\quad|\{\}(?=[+-])', '');
end

function [x, y, z] = partData(ax, tag)
% Coordinates of every surface and patch of one part of a drawM1 view.
h = findobj(ax, 'Tag', tag);           % surfaces and patches: read with get
x = column(get(h, 'XData'));
y = column(get(h, 'YData'));
z = column(get(h, 'ZData'));
end

function v = column(c)
if ~iscell(c)
    c = {c};
end
v = cell2mat(cellfun(@(a) a(:), c(:), 'UniformOutput', false));
end
