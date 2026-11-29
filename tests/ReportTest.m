classdef ReportTest < matlab.unittest.TestCase
%REPORTTEST The outputs of a run: MATLAB script, HTML report, formula images, figures and
%   the 3-D view of an M1 design.
%   The first four tests cover the script that reproduces the study, its decimal point,
%   every step in the report and the figures. The others cover formulas rendered by
%   MATLAB's LaTeX interpreter without warnings or refusals (split into lines when too
%   wide, too long or refused, never shown as raw LaTeX), a UTF-8 report with escaped
%   text, the entry notes, the English report with its translated source prefixes and
%   notes and no Turkish word or letter (the English trace of the app neither), numbers
%   with a decimal point and a unit and no decimal comma in the tables, the inputs and
%   constraints with their sources (a library value with the English source of its row
%   on the English page), failed runs, the rows of the safety factor figure (the
%   report's unit rule), outputs of an earlier run removed from a reused folder, a
%   script that sets only the independent parameters (derived values as comments with
%   their units) and passes checkcode, the 3-D view drawn with the
%   dimensions of the design, the formulas with Turkish decimals, every formula within
%   the report's width and the app's (a sum still too wide broken at its + and -), the
%   summary the script prints with a decimal point, and a dash for a value not given. The class setup
%   runs the study once, three failing cases (mass limit, no tooth set, conflict) and
%   writes the study's reports and figures to a temporary folder; every other file goes
%   to a temporary folder of its test.

    properties
        Study       % gbd.run of the study registry
        MassLimit   % the study with m_max_kg = 60: stops at the mass entry (R = [])
        NoSet       % planet_counts 5, n_prop_rpm 660: stops at teeth.rules
        Conflict    % n_prop_rpm 1750: stops before M1 (no trace)
        Out         % folder with the study's reports (tr, en) and figures (fig)
    end

    methods (TestClassSetup)
        function runCasesAndWriteStudyOutputs(tc)
            % one method, as the outputs need the study run
            tc.Study = gbd.run(studyRegistry());
            reg = studyRegistry(); reg.set('m_max_kg', 60);
            tc.MassLimit = gbd.run(reg);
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
            [res, printed] = runScript(file);
            tc.verifyTrue(res.ok);
            tc.verifyEqual(res.R.best.mass.total, tc.Study.R.best.mass.total, 'AbsTol', 1e-12);
            % the summary it prints keeps the script's decimal point
            tc.verifySubstring(printed, sprintf('%.2f kg', res.R.best.mass.total));
            tc.verifyEmpty(regexp(printed, '\d,\d', 'match'));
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
            % as the page writes it (HTML-escaped)
            for lang = {'tr', 'en'}
                html = readUtf8(fullfile(tc.Out, lang{1}, 'index.html'));
                for e = reshape(tc.Study.trace, 1, [])
                    tc.verifySubstring(html, e.id);
                    tc.verifySubstring(html, esc(e.(['reference_' lang{1}])), [e.id ' ' lang{1}]);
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
                    [~, id] = lastwarn;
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
            % and the mass sum continues on more lines, a continuation starting with {}
            % and its operator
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
                [~, info] = gbd.report.texImage(m.formula_tex, fullfile(folder, 'mass.png'), width);
                tc.verifyGreaterThan(numel(info.lines), 1, sprintf('mass at %d px', width));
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
            [~, id] = lastwarn;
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
            [~, id] = lastwarn;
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
            for s = {'σ_H', 'ω_out', 'N·m', '±', 'İkinci kademe', 'Kütle dökümü', '√MPa'}
                tc.verifySubstring(html, s{1});
            end
            bytes = readBytes(file);
            tc.verifyNotEmpty(strfind(bytes, uint8([207 131])), 'σ as its UTF-8 bytes');
        end

        function testHtmlShowsNotes(tc)
            tr = readUtf8(fullfile(tc.Out, 'tr', 'index.html'));
            en = readUtf8(fullfile(tc.Out, 'en', 'index.html'));
            for e = reshape(tc.Study.trace, 1, [])
                tc.assertNotEmpty(e.note_tr, e.id);
                tc.verifySubstring(tr, esc(e.note_tr), e.id);
                tc.verifySubstring(en, esc(e.note_en), e.id);
                tc.verifySubstring(tr, esc(e.title_tr), e.id);
                tc.verifySubstring(en, esc(e.title_en), e.id);
            end
        end

        function testHtmlEnglish(tc)
            html = readUtf8(fullfile(tc.Out, 'en', 'index.html'));
            tc.verifySubstring(html, '<html lang="en">');
            for s = {'Inputs', 'Outputs', 'Checks', '>pass<', 'parameter: P_TO_kW', ...
                    'assumption: rgb_inputs.i_tol', 'trace: derived.ratio', ...
                    'selected design (trace: select)'}
                tc.verifySubstring(html, s{1});
            end
            src = regexp(html, '<td class="src">(.*?)</td>', 'tokens');
            src = [src{:}];
            tc.verifyNotEmpty(src);
            hits = regexp(src, '(^|; )(parametre|varsayım|iz):', 'match', 'once');
            tc.verifyTrue(all(cellfun(@isempty, hits)), strjoin(src(~cellfun(@isempty, hits)), ' | '));
            tc.verifyFalse(contains(html, 'seçilen tasarım'));
            tc.verifyFalse(contains(html, 'Girdiler'));
            % a parameter not given says so in English; the references are English
            tc.verifySubstring(html, 'parameter: T_lim_Nm (not given)');
            tc.verifySubstring(html, 'Design rule of this app');
        end

        function testEnglishPagesHoldNoTurkishLetters(tc)
            % the English report as text: the src="data:…" values out first, then the tags (textOf)
            txt = textOf(readUtf8(fullfile(tc.Out, 'en', 'index.html')));
            tc.verifyEmpty(regexp(txt, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'));
            tc.verifyFalse(contains(txt, 'deniz seviyesi'));          % a Turkish cell without a Turkish letter is translated too
            % so are the notes in parentheses without a Turkish letter, and the pages of
            % the published sources
            for w = {'her biri', 'statik', 'Tablo', 'seviye', 'kademede', 'ara mil', 'pervane', 'PDF s.'}
                tc.verifyFalse(contains(txt, w{1}), w{1});
            end
            for k = 1:numel(tc.Study.trace)                           % the English trace of the app as well
                tc.verifyEmpty(regexp(textOf(gbd.report.entryHtml(tc.Study.trace(k), k, 'en', [], 'lang')), ...
                    '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'), tc.Study.trace(k).id);
            end
        end

        function testEnglishNotesInEveryPartOfASource(tc)
            % a note of a source reads in English as a part of it between '; ' as well as
            % the whole of it, and in parentheses after a prefix of its part
            k = find(strcmp({tc.Study.trace.id}, 'derived.tip'));
            e = tc.Study.trace(k);
            e.inputs.source{1} = 'parametre: D_prop_m; ISA, deniz seviyesi (gbd.phys.isa)';
            e.inputs.source{2} = 'varsayım: rgb_inputs.x (statik kontrol); iz: stage1 (giriş mili)';
            txt = textOf(gbd.report.entryHtml(e, k, 'en', [], 'lang'));
            tc.verifySubstring(txt, 'parameter: D_prop_m; ISA, sea level (gbd.phys.isa)');
            tc.verifySubstring(txt, 'assumption: rgb_inputs.x (static check); trace: stage1 (input shaft)');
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
            one = '-?\d+(\.\d+)?(×10<sup>−?\d+</sup>)?|—|-?Inf';
            ok = ~cellfun(@isempty, regexp(num, ['^(' one ')$|^\[((' one ')[ ;]*)*\]$'], 'once'));
            tc.verifyTrue(all(ok), strjoin(unique(num(~ok)), ' | '));
            % a value not given (an optional parameter, NaN) reads as a dash
            tc.verifySubstring(html, '<td>T_lim</td><td class="num">—</td><td class="unit">N·m</td>');
            tc.verifyFalse(contains(html, '>NaN<'));
            % every row with a number shows its unit
            rows = regexp(html, '<tr>(.*?)</tr>|<tr class="[a-z]+">(.*?)</tr>', 'match');
            rows = rows(contains(rows, '<td class="num">'));
            unit = regexp(rows, '<td class="unit">([^<]+)</td>', 'tokens', 'once');
            tc.verifyFalse(any(cellfun(@isempty, unit)), 'a row with a number but no unit');
            % the checks take their unit from the entry's tables
            tc.verifyMatches(html, '<td>L_10,mis</td><td class="num">[^<]+</td><td class="op">≥</td><td class="num">[^<]+</td><td class="unit">h</td>');
            tc.verifyMatches(html, '<td>DN_in</td><td class="num">[^<]+</td><td class="op">≤</td><td class="num">[^<]+</td><td class="unit">mm·rpm</td>');
            tc.verifyMatches(html, '<td>m_total</td><td class="num">[^<]+</td><td class="op">≤</td><td class="num">[^<]+</td><td class="unit">kg</td>');
        end

        function testHtmlHasNoDecimalComma(tc)              % decimal point in the report
            % The tables and the summary of the study pages write their numbers with a
            % decimal point in both languages (the formulas are images): no digits that
            % start a number, then a comma and a digit. The English page has no decimal
            % comma anywhere; the notes and references of the Turkish page are Turkish
            % text and write their decimals with a comma, as the footer says. The
            % subscripts of a symbol continue its name and are no number: L_10,100 is L10
            % at 100 % torque.
            for lang = {'tr', 'en'}
                html = readUtf8(fullfile(tc.Out, lang{1}, 'index.html'));
                parts = [regexp(html, '<td[^>]*>.*?</td>', 'match'), ...
                    regexp(html, '<pre class="summary">.*?</pre>', 'match')];
                hits = regexp([parts{:}], '(?<![\w.])\d+,\d+', 'match');
                tc.verifyEmpty(hits, [lang{1} ': ' strjoin(hits, ' | ')]);
                tc.verifySubstring(html, '<td>L_10,100</td>');
            end
            en = readUtf8(fullfile(tc.Out, 'en', 'index.html'));
            hits = regexp(en, '(?<![\w.])\d+,\d+', 'match');
            tc.verifyEmpty(hits, ['en: ' strjoin(hits, ' | ')]);
            tc.verifySubstring(en, 'within 0.5 kg of the lightest design');       % the select reference
            tr = readUtf8(fullfile(tc.Out, 'tr', 'index.html'));
            tc.verifySubstring(tr, 'en hafif tasarımın 0,5 kg yakınında');
            tc.verifySubstring(tr, '2,5 m');                                      % a note
        end

        function testHtmlListsTheInputsWithTheirSources(tc)
            % the section "Girdiler ve kısıtlar" / "Inputs and constraints", before the
            % steps: every parameter by input step with its label (id), value, unit and
            % source, the source in the language of the page; a derived value is marked
            % computed, with its formula; an input not given or not entered says so
            defs = gbd.params.definitions();
            W = struct('tr', struct('user', 'kullanıcı', 'none', 'girilmedi', 'computed', 'hesap: '), ...
                'en', struct('user', 'user', 'none', 'not entered', 'computed', 'computed: '));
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
                    tc.verifySubstring(row, ['<td>' esc(d.(['label_' L])) ' (' d.id ')</td>'], d.id);
                    if strcmp(d.kind, 'derived')
                        tc.verifySubstring(row, ['<td class="src">' esc(W.(L).computed)], d.id);
                    elseif any(strcmp(d.id, {'T_lim_Nm', 'M_tip_static_max'}))   % not given
                        tc.verifySubstring(row, ['<td class="src">' W.(L).none '</td>'], d.id);
                        tc.verifySubstring(row, '<td class="num">—</td>', d.id);
                    else
                        tc.verifySubstring(row, ['<td class="src">' W.(L).user '</td>'], d.id);
                    end
                end
                % the gyroscopic moment with its formula and its assumed rates
                tc.verifySubstring(rowOf(sec, 'M_gyro_Nm'), 'Ω_yaw = 2.5, Ω_pitch = 1.0 rad/s');
                tc.verifySubstring(rowOf(sec, 'gear_steel'), '<td class="txt">carb_1500</td>');
            end
            % the sources of the library, a default and the script, on both pages
            reg = gbd.params.Registry();
            gbd.lib.applyEngine(reg, 'study_t700');
            gbd.lib.applyPropeller(reg, 'study_pc12');
            lib = gbd.run(reg);                                     % stops: step 1 not complete
            S = gbd.lib.studyCase();
            S.n_prop_rpm = 1750;
            script = gbd.run(S);                                    % stops: a conflict
            expected = {
                lib,     'P_TO_kW',    'kütüphane: study_t700 (',  'library: study_t700 ('
                lib,     'D_prop_m',   'kütüphane: study_pc12 (',  'library: study_pc12 ('
                lib,     'thrust_N',   'varsayılan',               'default'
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
            % the English page names the document of a library value in English
            sec = inputsSection(readUtf8(gbd.report.writeHtml(lib, newFolder(tc), 'en')));
            tc.verifySubstring(rowOf(sec, 'P_TO_kW'), ['<td class="src">library: study_t700 ' ...
                '(turboprop-from-turboshaft requirements v1, SYS-01, SYS-02 and LD-01)</td>']);
            tc.verifySubstring(rowOf(sec, 'D_prop_m'), ['<td class="src">library: study_pc12 ' ...
                '(turboprop-from-turboshaft assumption A-04 (Hartzell Pilatus catalogue; Ip estimated))</td>']);
        end

        function testHtmlFailedRun(tc)
            % stopped before M1: the message and no trace; the footer says that the
            % message keeps the number format of its language
            folder = newFolder(tc);
            html = readUtf8(gbd.report.writeHtml(tc.Conflict, folder));
            tc.verifySubstring(html, esc(tc.Conflict.message));
            tc.verifySubstring(html, 'Hesap izi yok');
            tc.verifyEmpty(dir(fullfile(folder, 'img', '*.png')));
            tc.verifySubstring(html, ['<footer>' esc(gbd.ui.str('html_footer', 'tr')) '</footer>']);
            tc.verifySubstring(gbd.ui.str('html_footer', 'tr'), 'başarısız bir hesabın mesajı');
            tc.verifySubstring(gbd.ui.str('html_footer', 'en'), 'the message of a failed run');
            % stopped by the mass limit: the entries it reached, the failed check
            folder = newFolder(tc);
            html = readUtf8(gbd.report.writeHtml(tc.MassLimit, folder, 'en'));
            tc.verifySubstring(html, esc(tc.MassLimit.message_en));
            for e = reshape(tc.MassLimit.trace, 1, [])
                tc.verifySubstring(html, ['id="' e.id '"']);
            end
            tc.verifyFalse(contains(html, 'id="select"'));
            tc.verifySubstring(html, '>fail<');
            tc.verifySubstring(html, 'lightest valid design (above the m_max_kg limit; trace: mass)');
            tc.verifyEqual(numel(dir(fullfile(folder, 'img', '*.png'))), numel(tc.MassLimit.trace));
        end

        function testInvalidLanguage(tc)
            tc.verifyError(@() gbd.report.writeHtml(tc.Conflict, newFolder(tc), 'de'), 'gbd:report:lang');
            tc.verifyError(@() gbd.report.figures(tc.Conflict, newFolder(tc), 'de'), 'gbd:report:lang');
        end

        % ---- figures
        function testFiguresFailedRun(tc)
            % the mass limit run has the mass and safety entries but no selected design
            folder = newFolder(tc);
            files = gbd.report.figures(tc.MassLimit, folder, 'en');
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
            tc.verifyEqual(gbd.report.figures(tc.MassLimit), {'mass_breakdown.png', 'safety_factors.png'});
            tc.verifyEmpty(gbd.report.figures(tc.NoSet));
            tc.verifyEmpty(gbd.report.figures(tc.Conflict));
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
            % the mass figure draws the parts of the mass entry, which add up to the total
            parts = shown.mass_breakdown;
            tc.verifyEqual(sum([parts.mass]), tc.Study.R.best.mass.total, 'AbsTol', 1e-9);
            tc.verifyEqual({parts([parts.rough]).name}, {'m_housing', 'm_accessory', 'm_misc'});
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
            tc.verifyMatches(html, '<td>S_H</td><td class="num">[^<]+</td><td class="op">≥</td><td class="num">[^<]+</td><td class="unit">MPa</td>');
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
            tc.assertTrue(isfile(fullfile(folder, 'img', '12_select.png')));
            % a failed run written over them leaves none of the study's outputs, and
            % removes nothing but its own images from img/
            gbd.report.writeHtml(tc.MassLimit, folder);
            files = gbd.report.figures(tc.MassLimit, folder);
            tc.verifyFalse(isfile(fullfile(folder, 'gearbox_3d.png')));
            tc.verifyNumElements(files, 2);
            tc.verifyTrue(all(isfile(files)));
            pngs = dir(fullfile(folder, 'img', '*.png'));
            left = setdiff({pngs.name}, own);
            tc.verifyNumElements(left, numel(tc.MassLimit.trace));
            tc.verifyFalse(isfile(fullfile(folder, 'img', '12_select.png')));
            tc.verifySubstring(readUtf8(fullfile(folder, 'index.html')), esc(tc.MassLimit.message));
            tc.verifyTrue(isfile(fullfile(folder, 'notes.txt')));
            tc.verifyTrue(all(isfile(fullfile(folder, 'img', own))), 'a picture of the user''s was removed');
        end

        function testDrawM1UsesDesignDimensions(tc)
            L = tc.Study.R.best;
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            ax = axes(fig);
            gbd.viz.drawM1(ax, L);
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
            tc.verifySubstring(txt, 'disp(gbd.report.summaryText(res, ''tr'', ''point''));');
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

function s = inputsSection(html)
% The section of the inputs and constraints of a report page; '' when it has none.
s = regexp(html, '<section class="card" id="inputs">.*?</section>', 'match', 'once');
end

function row = rowOf(section, id)
% The table row of parameter id in the inputs section; '' when it has none.
row = regexp(section, ['<tr><td>[^<]*\(' id '\)</td>.*?</tr>'], 'match', 'once');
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
