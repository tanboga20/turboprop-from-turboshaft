classdef ReportTest < matlab.unittest.TestCase
%REPORTTEST The outputs of a run: MATLAB script, HTML report, formula images, figures and
%   the 3-D view of an M1 design.
%   The first four tests are those of the plan. The others cover the rulings of Task 9:
%   formulas rendered by MATLAB's LaTeX interpreter without warnings (split into lines
%   when too wide, too long or refused, never shown as raw LaTeX), a UTF-8 report with
%   escaped text, the entry notes, the English report with its translated source
%   prefixes, numbers with a decimal point and a unit, failed runs, a script that sets
%   only the independent parameters and passes checkcode, and the 3-D view drawn with the
%   dimensions of the design. The class setup runs the study once, three failing cases
%   (mass limit, no tooth set, conflict) and writes the study's reports and figures to a
%   temporary folder; every other file goes to a temporary folder of its test.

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
        % ---- the plan's tests
        function testScriptReproduces(tc)
            file = fullfile(newFolder(tc), 'study_design.m');
            gbd.report.writeScript(tc.Study, file);
            res = runScript(file);
            tc.verifyTrue(res.ok);
            tc.verifyEqual(res.R.best.mass.total, tc.Study.R.best.mass.total, 'AbsTol', 1e-12);
        end

        function testScriptNumbersUseDot(tc)               % Review Focus 4
            file = fullfile(newFolder(tc), 'study_design.m');
            gbd.report.writeScript(tc.Study, file);
            txt = readUtf8(file);
            tc.verifyEmpty(regexp(txt, '\d,\d', 'match'));
            tc.verifySubstring(txt, 'S.D_prop_m = 2.67;');
        end

        function testHtmlHasEveryStep(tc)
            html = readUtf8(fullfile(tc.Out, 'tr', 'index.html'));
            for e = reshape(tc.Study.trace, 1, [])
                tc.verifySubstring(html, e.id);
                tc.verifySubstring(html, e.reference);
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
            folder = newFolder(tc);
            for e = reshape(tc.Study.trace, 1, [])
                lastwarn('');
                [file, info] = gbd.report.texImage(e.formula_tex, fullfile(folder, [e.id '.png']));
                [~, id] = lastwarn;
                tc.verifyEmpty(id, e.id);
                tc.verifyFalse(any(strcmp(info.reason, {'limit', 'refused'})), e.id);
                tc.verifyEqual(noSpace(joinTex(info.lines, '\quad ')), noSpace(e.formula_tex), e.id);
                % the image holds the whole drawn formula (twice the screen size): not clipped
                im = imfinfo(file);
                tc.verifyGreaterThanOrEqual(im.Width, 1.9 * info.width, e.id);
                tc.verifyGreaterThanOrEqual(im.Height, 1.9 * info.height, e.id);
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

        function testLongFormulaSplitIntoLines(tc)
            tex = joinTex(repmat({'a_{k} = b_{k}'}, 1, 70));        % 1393 characters
            lastwarn('');
            [file, info] = gbd.report.texImage(tex, fullfile(newFolder(tc), 'long.png'));
            [~, id] = lastwarn;
            tc.verifyEmpty(id);
            tc.verifyEqual(info.reason, 'limit');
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
        end

        function testHtmlEscapesText(tc)
            res = tc.NoSet;
            res.trace(1).title_tr = 'a < b & "c"';
            res.trace(1).inputs.source{1} = '<script>alert(1)</script>';
            res.trace(1).reference = 'R&D <ref>';
            html = readUtf8(gbd.report.writeHtml(res, newFolder(tc)));
            tc.verifySubstring(html, 'a &lt; b &amp; &quot;c&quot;');
            tc.verifySubstring(html, '&lt;script&gt;alert(1)&lt;/script&gt;');
            tc.verifySubstring(html, 'R&amp;D &lt;ref&gt;');
            tc.verifyFalse(contains(html, '<script>'));
            tc.verifyFalse(contains(html, '<ref>'));
        end

        function testHtmlNumbersUseDotAndUnits(tc)          % Review Focus 4
            html = readUtf8(fullfile(tc.Out, 'tr', 'index.html'));
            num = regexp(html, '<td class="num">(.*?)</td>', 'tokens');
            num = [num{:}];
            tc.verifyNotEmpty(num);
            one = '-?\d+(\.\d+)?(×10<sup>−?\d+</sup>)?|NaN|-?Inf';
            ok = ~cellfun(@isempty, regexp(num, ['^(' one ')$|^\[((' one ')[ ;]*)*\]$'], 'once'));
            tc.verifyTrue(all(ok), strjoin(unique(num(~ok)), ' | '));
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

        function testHtmlFailedRun(tc)
            % stopped before M1: the message and no trace
            folder = newFolder(tc);
            html = readUtf8(gbd.report.writeHtml(tc.Conflict, folder));
            tc.verifySubstring(html, esc(tc.Conflict.message));
            tc.verifySubstring(html, 'Hesap izi yok');
            tc.verifyEmpty(dir(fullfile(folder, 'img', '*.png')));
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
                    tc.verifyFalse(any(assigned), d.id);
                    tc.verifyTrue(any(startsWith(lines, ['%   ' d.id ' = '])), d.id);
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
            tc.verifySubstring(txt, 'disp(gbd.report.summaryText(res, ''tr''));');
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

function folder = newFolder(tc)
% A temporary folder of the running test, removed after it.
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end

function res = runScript(file) %#ok<INUSD,STOUT> both used through the evalc expression
% Runs a generated script in this function's own, clean workspace and returns its res,
% which the script assigns (its printed output, gbd_setup and the summary, is kept out
% of the test log).
evalc('run(file)');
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
% The formula without spaces and \quad separators: equal for a formula and its lines.
s = regexprep(s, '\s|\\quad', '');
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
