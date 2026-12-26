classdef ExportTest < matlab.unittest.TestCase
%EXPORTTEST Files written whole or not at all, and the exports of a calculator's page.
%   gbd.io.writeAtomic: a writer that fails leaves the earlier file as it was and no
%   temporary file, the writer writes in the folder of the file and with its extension,
%   a folder that takes no file, a writer that writes nothing and a file held open are
%   gbd:io:write, a read-only file is replaced, a text is written as UTF-8, a script
%   written again runs its new content; the report writers (HTML report, MATLAB script
%   and figures of the study, run once in the class setup) leave no temporary file. A
%   symbol as plain text (gbd.ui.symbolText). The calculation sheet of the stand-in
%   calculator (stubcalc): its HTML page holds every section in order, typeset and
%   without a date, its cells keep numbers as numbers and vectors in the number format
%   of the language, its CSV writes them in the format of the interface language. The
%   exports of the standard tool page (gbd.tools.CalcPage with StubContext): refused
%   without a result or with a stale one, the message saying why and to compute;
%   written once computed; the file asked for with the extension with its dot and the
%   title of the tool as its name; a failing clipboard, save question or export said as
%   such; the copied result on the clipboard.

    properties
        Study       % gbd.run of the study case
    end

    methods (TestClassSetup)
        function runStudy(tc)
            tc.Study = designCase('M1');
        end
    end

    methods (Test)
        % ---- the atomic writer
        function testWriterErrorLeavesTheOldFile(tc)
            folder = newFolder(tc);
            file = fullfile(folder, 'notes.txt');
            writeText(file, 'eski');
            caught = [];
            try
                gbd.io.writeAtomic(file, @halfThenFail);
            catch caught
            end
            % the writer's own error, as it raised it
            tc.assertNotEmpty(caught);
            tc.verifyEqual(caught.identifier, 'test:half');
            tc.verifyEqual(caught.message, 'The writer stopped half way.');
            % the old file as it was, no temporary file
            tc.verifyEqual(fileread(file), 'eski');
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            % a writer that finishes replaces it
            gbd.io.writeAtomic(file, @(tmp) writeText(tmp, 'yeni'));
            tc.verifyEqual(fileread(file), 'yeni');
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
        end

        function testWriteAtomicKeepsTheExtension(tc)
            folder = newFolder(tc);
            % the writer is given <name>.tmp-<6 hex><ext> in the file's folder (it writes
            % its own path into it)
            for name = {'figure.png', 'book.xlsx'}
                file = fullfile(folder, name{1});
                gbd.io.writeAtomic(file, @(tmp) writeText(tmp, tmp));
                [where, base, ext] = fileparts(fileread(file));
                [~, stem, own] = fileparts(file);
                tc.verifyEqual(where, folder, name{1});
                tc.verifyEqual(ext, own, name{1});
                tc.verifyMatches(base, ['^' stem '\.tmp-[0-9a-f]{6}$'], name{1});
            end
            % so the writers that choose their format by the extension write that of the
            % file
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            plot(axes(fig), 1:3);
            png = fullfile(folder, 'figure.png');
            gbd.io.writeAtomic(png, @(tmp) exportgraphics(fig, tmp));
            tc.verifyEqual(imfinfo(png).Format, 'png');
            xlsx = fullfile(folder, 'book.xlsx');
            gbd.io.writeAtomic(xlsx, @(tmp) writecell({'a', 1}, tmp, 'Sheet', 'Sayfa', 'UseExcel', false));
            tc.verifyEqual(cellstr(sheetnames(xlsx)), {'Sayfa'});
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
        end

        function testMissingFolderIsAWriteError(tc)
            folder = newFolder(tc);
            file = fullfile(folder, 'none', 'notes.txt');
            tc.verifyError(@() gbd.io.writeAtomic(file, @(tmp) writeText(tmp, 'x')), 'gbd:io:write');
            tc.verifyFalse(isfolder(fullfile(folder, 'none')));
        end

        function testWriterThatWritesNothingIsAWriteError(tc)
            folder = newFolder(tc);
            file = fullfile(folder, 'notes.txt');
            writeText(file, 'eski');
            tc.verifyError(@() gbd.io.writeAtomic(file, @(tmp) []), 'gbd:io:write');
            tc.verifyEqual(fileread(file), 'eski');
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
        end

        function testFileHeldOpenIsAWriteError(tc)
            % another program holding the file: five tries 0.2 s apart, then gbd:io:write
            folder = newFolder(tc);
            file = fullfile(folder, 'notes.txt');
            writeText(file, 'eski');
            fid = fopen(file, 'r');
            closer = onCleanup(@() fclose(fid));
            clock = tic;
            tc.verifyError(@() gbd.io.writeAtomic(file, @(tmp) writeText(tmp, 'yeni')), 'gbd:io:write');
            tc.verifyGreaterThanOrEqual(toc(clock), 0.8);
            clear closer
            tc.verifyEqual(fileread(file), 'eski');
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
        end

        function testReadOnlyFileIsReplaced(tc)
            % the user chose to write it: replaced, and the new file is writable
            folder = newFolder(tc);
            file = fullfile(folder, 'notes.txt');
            writeText(file, 'eski');
            fileattrib(file, '-w');
            gbd.io.writeAtomic(file, @(tmp) writeText(tmp, 'yeni'));
            tc.verifyEqual(fileread(file), 'yeni');
            [~, a] = fileattrib(file);
            tc.verifyTrue(logical(a.UserWrite));
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
        end

        function testWriteAtomicWritesText(tc)
            % a text as UTF-8 without a byte order mark, exactly as given
            file = fullfile(newFolder(tc), 'sayfa.html');
            text = sprintf('<p>Dişli çifti: ğüşıöç İĞÜŞÖÇ τ ≥ 1</p>\n');
            gbd.io.writeAtomic(file, text);
            tc.verifyEqual(readBytes(file), unicode2native(text, 'UTF-8'));
            gbd.io.writeAtomic(file, "yeni");
            tc.verifyEqual(readBytes(file), uint8('yeni'));
        end

        function testRewrittenScriptRunsItsNewContent(tc)
            % MATLAB does not see a script replaced by a rename as changed: the writer
            % makes it run the new content
            file = fullfile(newFolder(tc), 'rewritten_script.m');
            for x = 1:2
                gbd.io.writeAtomic(file, @(tmp) writeText(tmp, sprintf('x = %d;', x)));
                tc.verifyEqual(scriptValue(file), x);
            end
        end

        function testReportWritersLeaveNoTempFiles(tc)
            folder = newFolder(tc);
            report = gbd.report.writeHtml(tc.Study, fullfile(folder, 'report'));
            gbd.report.writeHtml(tc.Study, fullfile(folder, 'report'), 'en');     % over the first
            script = fullfile(folder, 'gearbox_design.m');
            gbd.report.writeScript(tc.Study, script);
            files = gbd.report.figures(tc.Study, fullfile(folder, 'figures'));
            tc.verifyEmpty(dir(fullfile(folder, '**', '*.tmp-*')));
            tc.verifyTrue(isfile(report));
            tc.verifySubstring(fileread(report, 'Encoding', 'UTF-8'), '<html lang="en">');
            tc.verifyNumElements(dir(fullfile(folder, 'report', 'img', '*.png')), ...
                nnz(~cellfun(@(f) isempty(strtrim(f)), {tc.Study.trace.formula_tex})));
            tc.verifyTrue(isfile(script));
            tc.verifyNotEmpty(files);
            tc.verifyTrue(all(isfile(files)));
        end

        % ---- the calculation sheet
        function testCalcHtmlHoldsEverySection(tc)
            [entry, S, in, out] = stubCase();
            html = gbd.report.calcHtml(entry, S, in, out, 'tr');
            text = textOf(html);
            tc.verifySubstring(html, '<meta charset="utf-8">');
            % every input, result row, state of a check and coverage item
            for d = S.inputs
                tc.verifySubstring(text, d.label_tr);
                tc.verifySubstring(text, d.source_tr);
            end
            for r = out.rows
                tc.verifySubstring(text, r.label_tr);
                tc.verifySubstring(text, gbd.ui.fmt(r.value, 'tr'));
            end
            for c = out.checks
                tc.verifySubstring(text, c.label_tr);
                tc.verifySubstring(text, gbd.ui.str(['page_state_' c.state], 'tr'));
            end
            for k = S.coverage
                tc.verifySubstring(text, k.item_tr);
            end
            tc.verifySubstring(text, gbd.ui.str('choice_gear_steel_carb_1500', 'tr'));
            % the sections in their order
            heads = [{entry.title_tr, out.summary_tr}, cellfun(@(k) gbd.ui.str(k, 'tr'), ...
                {'page_inputs', 'export_headline', 'page_results', 'page_checks', 'page_warnings', ...
                'page_coverage', 'export_figures', 'page_panel_formulas', 'page_panel_sources', ...
                'page_panel_scope'}, 'UniformOutput', false)];
            body = textOf(extractAfter(html, '</head>'));
            at = cellfun(@(h) firstAt(body, h), heads);
            tc.verifyTrue(all(at > 0), strjoin(heads(at == 0), ', '));
            tc.verifyTrue(issorted(at), num2str(at));
            % the symbols typeset, the drawings and formulas as images in the page itself
            tc.verifySubstring(html, 'τ<sub>eq</sub>');
            images = regexp(html, '<img src="data:image/png;base64,([^"]+)"', 'tokens');
            tc.verifyNumElements(images, numel(out.figures) + numel(S.panels.formulas_tr));
            tc.verifyFalse(contains(html, 'file:'));
            % no date in the images either: no time or text chunk
            for k = 1:numel(images)
                types = chunkTypes(matlab.net.base64decode(images{k}{1}));
                tc.verifyEqual(types([1 end]), {'IHDR', 'IEND'});
                tc.verifyEmpty(intersect(types, {'tIME', 'tEXt', 'zTXt', 'iTXt'}));
            end
            % no date, no underscore in the text a reader sees
            tc.verifyEmpty(regexp(text, '\d{4}-\d{2}-\d{2}|\d{1,2}[./]\d{1,2}[./]\d{4}', 'match'));
            tc.verifyFalse(contains(text, '_'), text);
            % a check not evaluated says so, with its reason, and the warning names its field
            in.d_mm = [];
            bad = stubcalc.compute(in);
            text = textOf(gbd.report.calcHtml(entry, S, in, bad, 'tr'));
            tc.verifySubstring(text, gbd.ui.str('page_state_not_evaluated', 'tr'));
            tc.verifySubstring(text, bad.checks(1).reason_tr);
            w = bad.warnings(strcmp({bad.warnings.field}, 'd_mm'));
            tc.verifySubstring(text, w.msg_tr);
            tc.verifySubstring(text, w.action_tr);
            % the English page holds no Turkish letter and no underscore either
            html = gbd.report.calcHtml(entry, S, gbd.calc.defaults(S), out, 'en');
            text = textOf(html);
            tc.verifySubstring(html, '<html lang="en">');
            tc.verifySubstring(text, entry.title_en);
            tc.verifySubstring(text, gbd.ui.str('page_panel_sources', 'en'));
            tc.verifySubstring(text, gbd.ui.fmt(out.rows(1).value, 'en'));
            tc.verifyEmpty(regexp(text, '[çğıöşüÇĞİÖŞÜ]', 'match'), text);
            tc.verifyFalse(contains(text, '_'), text);
        end

        function testSymbolTextIsPlainText(tc)
            % one rule for the symbols of the page and of its files
            tc.verifyEqual(gbd.ui.symbolText('\tau_{eq}'), 'τeq');
            tc.verifyEqual(gbd.ui.symbolText('d_2'), 'd2');           % the ISO 6336 plain form
            tc.verifyEqual(gbd.ui.symbolText('x^2'), 'x²');
            tc.verifyEqual(gbd.ui.symbolText('M_{tip,max}'), 'Mtip,max');
            tc.verifyEmpty(gbd.ui.symbolText(''));
        end

        function testCalcSheetNumbersAreNumbers(tc)
            [entry, S, in, out] = stubCase();
            C = gbd.report.calcSheet(entry, S, in, out, 'tr');
            file = fullfile(newFolder(tc), 'sheet.xlsx');
            writecell(C, file, 'UseExcel', false);
            R = readcell(file);
            % the title and the summary first, then the main result
            tc.verifyEqual(R{1, 1}, entry.title_tr);
            tc.verifyEqual(R{2, 1}, out.summary_tr);
            tc.verifyEqual(R(3, 1:5), {gbd.ui.str('export_headline', 'tr'), out.headline.label_tr, ...
                out.headline.value, out.headline.unit, gbd.ui.str('page_state_pass', 'tr')});
            % each block under its heading and its column headings, an empty row before it
            blocks = {
                'page_inputs', {'export_col_input', 'export_col_symbol', 'page_col_value', 'page_col_unit', 'page_col_source'}
                'page_results', {'page_col_quantity', 'export_col_symbol', 'page_col_value', 'page_col_unit', ...
                    'page_col_method', 'page_col_source'}
                'page_checks', {'page_col_check', 'page_col_state', 'page_col_value', 'page_col_limit', ...
                    'page_col_unit', 'page_col_reason'}
                'page_warnings', {'page_col_severity', 'page_col_message', 'page_col_action', 'page_col_field'}
                'page_coverage', {'page_col_item', 'page_col_state', 'page_col_why'}};
            at = zeros(1, size(blocks, 1));
            for b = 1:size(blocks, 1)
                at(b) = rowOf(R, gbd.ui.str(blocks{b, 1}, 'tr'));
                tc.assertGreaterThan(at(b), 0, blocks{b, 1});
                heads = cellfun(@(k) gbd.ui.str(k, 'tr'), blocks{b, 2}, 'UniformOutput', false);
                tc.verifyEqual(R(at(b) + 1, 1:numel(heads)), heads, blocks{b, 1});
                k = rowOf(C, gbd.ui.str(blocks{b, 1}, 'tr'));
                tc.verifyTrue(all(cellfun(@isempty, C(k - 1, :))), blocks{b, 1});
            end
            tc.verifyTrue(issorted(at));
            % the inputs: a number a number cell, a choice by its label
            k = rowOf(R, S.inputs(1).label_tr);
            tc.verifyEqual(R(k, 1:5), {S.inputs(1).label_tr, 'P', 1000, 'kW', S.inputs(1).source_tr});
            k = rowOf(R, S.inputs(4).label_tr);
            tc.verifyEqual(R{k, 3}, gbd.ui.str('choice_gear_steel_carb_1500', 'tr'));
            % the rows of the result: number cells equal to their values
            first = at(2) + 1;
            for j = 1:numel(out.rows)
                r = out.rows(j);
                tc.verifyTrue(startsWith(R{first + j, 1}, r.label_tr), R{first + j, 1});
                tc.verifyClass(R{first + j, 3}, 'double');
                tc.verifyEqual(R{first + j, 3}, r.value, 'RelTol', 1e-15);
                tc.verifyEqual(R(first + j, [4 5 6]), {r.unit, r.method_tr, r.source});
            end
            tc.verifyEqual(R{first + 3, 2}, 'τeq');
            % the checks: value and limit number cells
            for j = 1:numel(out.checks)
                tc.verifyEqual(R{at(3) + 1 + j, 3}, out.checks(j).value, 'RelTol', 1e-15);
                tc.verifyEqual(R{at(3) + 1 + j, 4}, out.checks(j).limit);
            end
            % the table input under its row: its column headings and its numbers
            k = rowOf(R, S.inputs(5).label_tr);
            tc.verifyEqual(R(k + 1, 3:4), {'Süre payı (%)', 'Güç oranı (%)'});
            tc.verifyEqual(R(k + 2, 3:4), {60, 100});
            tc.verifyEqual(R(k + 3, 3:4), {40, 70});
            % a vector, which no cell holds as a number: text in the number format of the
            % language, like the scalars of the CSV
            out.rows(1).value = [1.5 2.25];
            for lang = {'tr', 'en'}
                [C, name] = gbd.report.calcSheet(entry, S, in, out, lang{1});
                k = rowOf(C, gbd.ui.str('page_results', lang{1})) + 2;     % the first result
                tc.verifyTrue(startsWith(C{k, 1}, out.rows(1).(['label_' lang{1}])), lang{1});
                tc.verifyEqual(C{k, 3}, gbd.ui.fmt([1.5 2.25], lang{1}), lang{1});
                tc.verifyEqual(name, entry.(['title_' lang{1}]), lang{1});
            end
            tc.verifyEqual(gbd.ui.fmt([1.5 2.25], 'tr'), '[1,5 2,25]');
        end

        function testInfiniteValuesReadAsThePageShowsThem(tc)
            % a gear pair without torque: its safeties are unbounded; the calculation
            % sheet and its HTML page show them as ∞ with the reason, never Inf, in both
            % languages, and a limit or a value without a zero load reads unbounded
            T = gbd.tools.catalog();
            entry = T(strcmp({T.id}, 'calc.gearpair'));
            S = entry.calc();
            in = gbd.calc.defaults(S);
            in.T1_Nm = 0;
            out = entry.compute(in);
            tc.assertTrue(out.zero_load);
            tc.assertTrue(any(arrayfun(@(r) any(isinf(r.value(:))), out.rows)));
            for lang = {'tr', 'en'}
                mark = ['∞ (' gbd.ui.str('value_cause_zero_load', lang{1}) ')'];
                C = gbd.report.calcSheet(entry, S, in, out, lang{1});
                tc.verifyFalse(any(cellfun(@(c) isnumeric(c) && any(isinf(c(:))), C(:))), lang{1});
                cells = C(cellfun(@ischar, C));
                tc.verifyTrue(any(contains(cells, mark)), lang{1});
                text = textOf(gbd.report.calcHtml(entry, S, in, out, lang{1}));
                tc.verifySubstring(text, mark, lang{1});
                for t = [cells(:).', {text}]
                    found = notationLeaks(t{1});
                    found = found(~contains(found, '_'));     % here only Inf and ∞, not the symbols
                    tc.verifyEmpty(found, sprintf('%s: %s', lang{1}, t{1}));
                end
            end
            % without a zero load an infinite value reads unbounded
            out.zero_load = false;
            mark = ['∞ (' gbd.ui.str('value_cause_unbounded', 'en') ')'];
            C = gbd.report.calcSheet(entry, S, in, out, 'en');
            tc.verifyTrue(any(contains(C(cellfun(@ischar, C)), mark)));
            tc.verifySubstring(textOf(gbd.report.calcHtml(entry, S, in, out, 'en')), mark);
            % a vector with ∞ keeps the ten significant digits of the other vectors
            [entry, S, in, out] = stubCase();
            out.rows(1).value = [1.23456789 Inf];
            C = gbd.report.calcSheet(entry, S, in, out, 'tr');
            k = rowOf(C, gbd.ui.str('page_results', 'tr')) + 2;
            tc.verifyEqual(C{k, 3}, '[1,23456789 ∞] (sınırsız)');
        end

        function testReportNumbersNeverWriteInf(tc)
            % a trace entry's check with an infinite value: ∞ with its reason in the
            % report's number format and in the language's, never the text Inf
            E = tc.Study.trace;
            k = find(arrayfun(@(e) ~isempty(e.checks), E), 1);
            tc.assertNotEmpty(k);
            e = E(k);
            e.checks(1).value = Inf;
            e.checks(1).limit = -Inf;
            for numbers = {'point', 'lang'}
                html = gbd.report.entryHtml(e, k, 'en', [], numbers{1});
                tc.verifyFalse(contains(textOf(html), 'Inf'), numbers{1});
                why = [' (' gbd.ui.str('value_cause_unbounded', 'en') ')'];
                tc.verifySubstring(html, ['<td class="num">∞' why '</td>']);
                tc.verifySubstring(html, ['<td class="num">−∞' why '</td>']);      % a minus sign, no hyphen
            end
        end

        function testCsvInTheLanguageOfTheInterface(tc)
            [entry, S, in, out] = stubCase();
            folder = newFolder(tc);
            for lang = {'tr', 'en'}
                file = fullfile(folder, ['sheet ' lang{1} '.csv']);
                gbd.report.writeCalcCsv(file, entry, S, in, out, lang{1});
                bytes = readBytes(file);
                tc.verifyEqual(bytes(1:3), uint8([239 187 191]), 'UTF-8 byte order mark');
                text = native2unicode(bytes(4:end), 'UTF-8');
                C = gbd.report.calcSheet(entry, S, in, out, lang{1});
                lines = regexp(text, '\r\n', 'split');
                tc.verifyEqual(numel(lines), size(C, 1) + 1);           % each row ends its line
                tc.verifyEqual(lines{1}, [entry.(['title_' lang{1}]) repmat(';', 1, size(C, 2) - 1)]);
                R = readcell(file, 'Delimiter', ';', 'Encoding', 'UTF-8');
                for r = out.rows
                    k = rowOf(R, r.(['label_' lang{1}]));
                    tc.assertGreaterThan(k, 0, r.id);
                    plain = sprintf('%.10g', r.value);
                    if strcmp(lang{1}, 'tr')
                        tc.verifyEqual(R{k, 3}, strrep(plain, '.', ','), r.id);   % the decimal comma
                    else
                        tc.verifyEqual(R{k, 3}, str2double(plain), r.id);
                    end
                    tc.verifySubstring(text, [';' strrep(plain, '.', mark(lang{1})) ';']);
                end
                tc.verifyEqual(R{1, 1}, entry.(['title_' lang{1}]));
                tc.verifyEqual(R{rowOf(R, S.inputs(4).(['label_' lang{1}])), 3}, ...
                    gbd.ui.str('choice_gear_steel_carb_1500', lang{1}));
            end
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
        end

        % ---- the exports of the tool page
        function testPageExportsRefusedWhileStale(tc)
            ctx = StubContext();
            folder = newFolder(tc);
            ctx.SaveFile = fullfile(folder, 'asked');
            P = openPage(tc, ctx);
            for state = {'export_need_compute', 'export_need_fresh'}
                why = gbd.ui.str(state{1}, 'tr');
                if strcmp(state{1}, 'export_need_fresh')
                    compute(P);
                    setInput(P, 'd_mm', '70');
                    tc.assertTrue(P.Stale);
                end
                % the button off, its tooltip saying why
                tc.verifyEqual(char(P.Buttons.copy.Enable), 'off');
                tc.verifyEqual(P.Buttons.copy.Tooltip, why);
                tc.verifyEqual(exportWhy(P), state{1});
                % each export refused: nothing written, the message says why and to compute
                tc.verifyEqual(copyResult(P), '');
                tc.verifyEqual(ctx.Clipboard, '');
                tc.verifyEqual(P.Message.Text, why);
                tc.verifySubstring(P.Message.Text, 'Hesapla');
                tc.verifyEqual(P.Message.FontColor, P.RED);
                P.Message.Text = '';
                tc.verifyEqual(exportCsv(P, fullfile(folder, 'a.csv')), '');
                tc.verifyEqual(P.Message.Text, why);
                P.Message.Text = '';
                tc.verifyEqual(exportExcel(P), '');
                tc.verifyEqual(P.Message.Text, why);
                P.Message.Text = '';
                [file, ok] = exportPdf(P, fullfile(folder, 'a.pdf'));
                tc.verifyEqual(file, '');
                tc.verifyFalse(ok);
                tc.verifyEqual(P.Message.Text, why);
                files = dir(folder);
                tc.verifyEmpty(files(~[files.isdir]));
            end
            % in English too
            ctx.Lang = 'en';
            relabel(P);
            exportCsv(P, fullfile(folder, 'a.csv'));
            tc.verifyEqual(P.Message.Text, gbd.ui.str('export_need_fresh', 'en'));
            tc.verifySubstring(P.Message.Text, 'Calculate');
        end

        function testPageExportsWriteTheirFiles(tc)
            ctx = StubContext();
            folder = newFolder(tc);
            P = openPage(tc, ctx);
            compute(P);
            tc.verifyEqual(char(P.Buttons.copy.Enable), 'on');
            tc.verifyEqual(P.Buttons.copy.Tooltip, gbd.ui.str('export_tip_copy', 'tr'));
            % CSV: a file per table in a folder named after the tool; asked for without one,
            % nothing when given up
            D = datasets(P);
            csv = fullfile(folder, 'Taslak mil', 'CSV');
            tc.verifyEqual(exportCsv(P, folder), csv);
            tc.verifyNumElements(dir(fullfile(csv, '*.csv')), numel(D) + 1);
            [~, differ] = gbd.report.readData(csv, 'tr', D);
            tc.verifyEmpty(differ);
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('export_written', 'tr'), csv));
            tc.verifyEqual(P.Message.FontColor, P.GREEN);
            ctx.OutputFolder = fullfile(folder, 'asked');
            tc.verifyEqual(exportCsv(P), fullfile(ctx.OutputFolder, 'Taslak mil', 'CSV'));
            ctx.OutputFolder = '';
            P.Message.Text = '';
            tc.verifyEqual(exportCsv(P), '');
            tc.verifyEqual(P.Message.Text, '');
            % Excel: the same tables, a sheet each after the contents
            xlsx = fullfile(folder, 'mil.xlsx');
            tc.verifyEqual(exportExcel(P), '');              % asks, and is given up
            tc.verifyFalse(isfile(xlsx));
            tc.verifyEqual(exportExcel(P, xlsx), xlsx);
            tc.verifyNumElements(sheetnames(xlsx), numel(D) + 1);
            [~, differ] = gbd.report.readData(xlsx, 'tr', D);
            tc.verifyEmpty(differ);
            % PDF: what the printer of the context gets is the full report
            ctx.PdfFcn = @fakePdf;
            pdf = fullfile(folder, 'mil.pdf');
            [file, ok] = exportPdf(P, pdf);
            tc.verifyTrue(ok);
            tc.verifyEqual(file, pdf);
            printed = native2unicode(readBytes(pdf), 'UTF-8');
            tc.verifySubstring(printed, '<title>Taslak mil</title>');
            tc.verifySubstring(printed, gbd.ui.esc(gbd.ui.str('doc_sec_purpose', 'tr')));
            tc.verifyFalse(isfile(fullfile(folder, 'mil.html')));
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('export_written', 'tr'), pdf));
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            % a print that fails after leaving a file: whether an earlier PDF was there
            % is read before the print, so the message does not call it an earlier one
            ctx.PdfFcn = @failingPdf;
            fresh = fullfile(folder, 'yeni.pdf');
            [~, ok] = exportPdf(P, fresh);
            tc.verifyFalse(ok);
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('export_pdf_failed', 'tr'), ...
                fullfile(folder, 'yeni.html')));
            % a folder that takes no file: a red message naming the file, no error
            bad = fullfile(folder, 'none', 'mil.xlsx');
            tc.verifyEqual(exportExcel(P, bad), '');
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('export_write_failed', 'tr'), bad));
            tc.verifyEqual(P.Message.FontColor, P.RED);
            tc.verifyEmpty(ctx.Errors);
        end

        function testCopyResultGoesToTheClipboard(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            compute(P);
            out = P.Out;
            text = copyResult(P);
            tc.verifyEqual(ctx.Clipboard, text);
            lines = splitlines(text);
            tab = char(9);
            h = out.headline;
            tc.verifyEqual(lines{1}, strjoin({h.label_tr, gbd.ui.fmt(h.value, 'tr'), h.unit, ...
                gbd.ui.str('page_state_pass', 'tr')}, tab));
            tc.verifyEqual(lines{2}, out.summary_tr);
            tc.verifyNumElements(lines, 2 + numel(out.rows));
            for k = 1:numel(out.rows)
                r = out.rows(k);
                cells = strsplit(lines{2 + k}, tab);
                tc.verifyTrue(startsWith(cells{1}, r.label_tr), cells{1});
                tc.verifyEqual(cells(2:end), {gbd.ui.fmt(r.value, 'tr'), r.unit, r.method_tr, r.source});
            end
            tc.verifyEqual(P.Message.Text, gbd.ui.str('export_copied', 'tr'));
            tc.verifyEqual(P.Message.FontColor, P.GREEN);
            % in English: its labels and its number format
            ctx.Lang = 'en';
            relabel(P);
            text = copyResult(P);
            tc.verifySubstring(text, [h.label_en tab gbd.ui.fmt(h.value, 'en')]);
            tc.verifySubstring(text, out.summary_en);
            tc.verifySubstring(text, [out.rows(1).label_en ' (T)' tab gbd.ui.fmt(out.rows(1).value, 'en')]);
            % the button does the same
            ctx.Clipboard = '';
            pushButton(P.Buttons.copy);
            tc.verifyEqual(ctx.Clipboard, text);
        end

        function testSaveQuestionNamesTheTool(tc)
            % the context is asked with the extension with its dot and, as the name, the
            % title of the tool in the language of the interface made a file name
            ctx = StubContext();
            P = openPage(tc, ctx);
            compute(P);
            exportExcel(P);
            tc.verifyEqual(ctx.SaveAsked, struct('ext', '.xlsx', 'name', 'Taslak mil.xlsx'));
            exportPdf(P);
            tc.verifyEqual(ctx.SaveAsked, struct('ext', '.pdf', 'name', 'Taslak mil.pdf'));
            ctx.Lang = 'en';
            relabel(P);
            exportExcel(P);
            tc.verifyEqual(ctx.SaveAsked.name, 'Stand-in shaft.xlsx');
            % the characters a file name cannot hold left out; nothing left: a word
            titles = {'Mil: ön/arka? "iç" <dış> | yük* .', 'Mil önarka iç dış yük'
                '<?>', gbd.ui.str('export_default_name', 'tr'); 'con', gbd.ui.str('export_default_name', 'tr')};
            for k = 1:size(titles, 1)
                tc.verifyEqual(gbd.tools.fileName(titles{k, 1}, 'tr'), titles{k, 2}, titles{k, 1});
            end
        end

        function testExportErrorsAreSaidAsExportErrors(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            compute(P);
            % the clipboard held by another program: said, and copyResult gives ''
            ctx.Failing = {'copyText'};
            pushButton(P.Buttons.copy);
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('export_copy_failed', 'tr'), ...
                'The shell could not do copyText.'));
            tc.verifyEqual(P.Message.FontColor, P.RED);
            tc.verifyEqual(copyResult(P), '');
            tc.verifyEmpty(ctx.Errors);
            % the save question failing: said, and reported
            ctx.Failing = {'askSaveFile'};
            exportPdf(P);
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('export_ask_failed', 'tr'), ...
                'The shell could not do askSaveFile.'));
            tc.verifyEqual(P.Message.FontColor, P.RED);
            tc.verifyNumElements(ctx.Errors, 1);
            % any other error of an export: an error of the export, never one of
            % the calculation
            ctx.Failing = {};
            ctx.SaveFile = struct();                % no file name
            exportExcel(P);
            tc.verifyTrue(startsWith(P.Message.Text, extractBefore(gbd.ui.str('export_error', 'tr'), '%s')), ...
                P.Message.Text);
            tc.verifyEqual(P.Message.FontColor, P.RED);
            tc.verifyNumElements(ctx.Errors, 2);
        end
    end
end

% ---------------------------------------------------------------- helpers

function [entry, S, in, out] = stubCase()
% The stand-in calculator with its default inputs and their result.
entry = stubcalc.entry();
S = stubcalc.spec();
in = gbd.calc.defaults(S);
out = stubcalc.compute(in);
end

function P = openPage(tc, ctx, entry)
% The page of entry (the stand-in calculator by default) in a hidden window, closed
% after the test.
if nargin < 3
    entry = stubcalc.entry();
end
fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
tc.addTeardown(@() delete(fig));
g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
panel = uipanel(g, 'BorderType', 'none');
P = gbd.tools.CalcPage(panel, ctx, entry);
end

function halfThenFail(tmp)
% A writer that writes part of its file, then stops with an error.
writeText(tmp, 'ya');
error('test:half', 'The writer stopped half way.');
end

function [ok, why] = fakePdf(htmlFile, pdfFile)
% A printer that writes the page it is given between the marks of a PDF.
bytes = readBytes(htmlFile);
fid = fopen(pdfFile, 'w');
fwrite(fid, [uint8('%PDF-1.4') 10 bytes 10 uint8('%%EOF')]);
fclose(fid);
ok = true;
why = '';
end

function [ok, why] = failingPdf(~, pdfFile)
% A printer that leaves a file in the place of the PDF and says it failed.
fid = fopen(pdfFile, 'w');
fwrite(fid, uint8('%PDF-1.4'));
fclose(fid);
ok = false;
why = 'failed';
end

function k = rowOf(C, text)
% The first row of the cells C whose first cell is text; 0 when there is none.
k = find(cellfun(@(c) (ischar(c) || isstring(c)) && strcmp(c, text), C(:, 1)), 1);
if isempty(k)
    k = 0;
end
end

function k = firstAt(text, part)
% Where part first stands in text; 0 when it does not.
k = strfind(text, part);
if isempty(k)
    k = 0;
else
    k = k(1);
end
end

function types = chunkTypes(bytes)
% The types of the chunks of a PNG, in order.
types = {};
k = 9;                                              % after the signature
while k + 7 <= numel(bytes)
    n = double(bytes(k:k + 3)) * [2^24; 2^16; 2^8; 1];
    types{end + 1} = char(bytes(k + 4:k + 7)); %#ok<AGROW>
    k = k + 12 + n;
end
end

function m = mark(lang)
% The decimal mark of lang.
if strcmp(lang, 'tr')
    m = ',';
else
    m = '.';
end
end

function pushButton(b)
% A press of button b, through its callback.
b.ButtonPushedFcn(b, []);
end

function x = scriptValue(file) %#ok<STOUT> the script assigns x
% The x a script assigns, run in this function's own workspace.
run(file);
end

function writeText(file, text)
fid = fopen(file, 'w');
fwrite(fid, text);
fclose(fid);
end

function b = readBytes(file)
fid = fopen(file, 'r');
c = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8').';
end

function folder = newFolder(tc)
% A temporary folder of the running test, removed after it.
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end
