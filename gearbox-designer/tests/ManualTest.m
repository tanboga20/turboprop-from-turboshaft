classdef ManualTest < matlab.unittest.TestCase
%MANUALTEST The user manual against the app: what the app has and the text does not say, what the
%   text says and the app does not have, and the two languages against each other.
%   Each rule is tried on the short manual of tests/fixtures/manual (a chapter with no tool, one
%   of a calculator, one of a page of its own), whole and with a fault put in, then asked of the
%   real one (manual/), as far as its chapters are written: gbman.check asks for the chapter of a
%   tool once its group has one, and for every chapter once every part has one. The numbers
%   of the design runs other than the study have a test of their own. Nothing is printed
%   but the small document of testContentsPagesMatch.

    properties
        Root            % a copy of the fixture, changed freely
        Real            % what gbman.check finds in the real manual
        App             % a hidden window, for the controls of the pages
    end

    methods (TestClassSetup)
        function useTheGenerator(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'manual')));
            tc.Real = gbman.check('', {}, 'Runs', false);
            tc.App = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@() delete(tc.App));
        end
    end

    methods (TestMethodSetup)
        function copyFixture(tc)
            tc.Root = fullfile(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture()).Folder, 'manual');
            copyfile(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'manual'), tc.Root);
            setLanguage(tc.App, 'tr');
        end
    end

    methods (Test)
        function testTheShortManualIsSound(tc)
            tc.verifyEmpty(lines(gbman.check(tc.Root, {'start_window', 'calc_bolt', 'reports_excel'})));
        end

        function testEveryToolHasItsChapter(tc)
            % the real list of chapters over the fixture: its groups ask for their chapters
            root = fileparts(fileparts(mfilename('fullpath')));
            copyfile(fullfile(root, 'manual', 'chapters.csv'), fullfile(tc.Root, 'chapters.csv'));
            P = gbman.check(tc.Root);
            missing = lines(P(strcmp({P.kind}, 'missing')));
            T = gbd.tools.catalog();
            asked = setdiff({T(ismember({T.group}, {'calc', 'reports'})).id}, {'calc.bolt', 'reports.excel'});
            tc.verifyEqual(sort(strtok(missing, ':')), sort(strrep(asked, '.', '_')), ...
                'the other calculators and reports; no chapter of the design tools is written yet');
            tc.verifyEmpty(lines(P(~strcmp({P.kind}, 'missing'))));
            % a tool without a row, a text without a row, a chapter in one language
            put(tc, 'chapters.csv', sprintf('chapter;part;tool\nstart_window;1;\ncalc_bolt;3;calc.bolt\n'));
            delete(fullfile(tc.Root, 'en', 'calc_bolt.md'));
            P = gbman.check(tc.Root);
            list = lines(P(strcmp({P.kind}, 'list')));
            tc.verifyTrue(any(contains(list, 'design.engine')));
            tc.verifyTrue(any(contains(list, 'tr/reports_excel.md')));
            tc.verifyTrue(any(startsWith(lines(P(strcmp({P.kind}, 'missing'))), 'calc_bolt:')));
            % the seven headings, in their order
            replace(tc, 'tr', 'reports_excel', '## Örnek', '## Bir örnek');
            put(tc, 'chapters.csv', sprintf('chapter;part;tool\nreports_excel;3;reports.excel\n'));
            tc.verifyEqual(kinds(gbman.check(tc.Root, {'reports_excel'})), {'headings'});
            tc.verifyEmpty(lines(ofKind(tc.Real, {'list', 'missing', 'headings'})));
        end

        function testEveryInputIsDescribed(tc)
            % the table of every calculator holds each input with its choices and its source;
            % what its inputs have in common stands once below it
            T = gbd.tools.catalog();
            for e = T(~cellfun(@isempty, {T.calc}))
                name = strrep(e.id, '.', '_');
                put(tc, 'chapters.csv', sprintf('chapter;part;tool\n%s;3;%s\n', name, e.id));
                S = e.calc();
                putBoth(tc, name, sprintf('# x\n\n{{inputs %s}}\n', e.id));
                for lang = {'tr', 'en'}
                    html = gbman.render(name, lang{1}, 'Root', tc.Root, 'Draw', false);
                    text = readable(html);
                    % one table wider than the page makes the whole manual print smaller
                    heads = regexp(html, '<thead>.*?</thead>', 'match');
                    tc.verifyLessThanOrEqual(cellfun(@(h) numel(strfind(h, '</th>')), heads), 8, ...
                        [e.id ': a table wider than the page']);
                    tc.verifyFalse(contains(text, 'NaN'), [e.id ': a blank cell of a table input']);
                    [own, said] = withoutRange(S.inputs, lang{1});
                    if ~isempty(said)
                        tc.verifyEqual(count(text, said), 1, [e.id ': the sentence on the ranges']);
                    end
                    for t = unique(own(~cellfun(@isempty, own)))
                        n = nnz(strcmp(own, t{1}));
                        note = regexp(html, ['<p><sup>(.)</sup> ' regexptranslate('escape', gbd.ui.prose(t{1}, 'html')) '</p>'], 'tokens');
                        tc.verifyNumElements(note, double(n >= 3), [e.id ': ' t{1}]);
                        if n >= 3 && isscalar(note)
                            tc.verifyEqual(count(html, ['<sup>' note{1}{1} '</sup></td>']), n, [e.id ': ' t{1}]);
                        end
                    end
                    for k = 1:numel(S.inputs)
                        d = S.inputs(k);
                        wanted = [{d.(['label_' lang{1}]), d.(['section_' lang{1}]), ...
                            readable(gbd.ui.prose(own{k}, 'html'))}, ...
                            cellfun(@(v) gbd.ui.str(['choice_' d.id '_' v], lang{1}), reshape(d.choices, 1, []), ...
                            'UniformOutput', false)];
                        if strcmp(d.type, 'table')
                            wanted = [wanted, reshape(d.default.Properties.CustomProperties.(['label_' lang{1}]), 1, [])]; %#ok<AGROW>
                        end
                        for w = wanted(~cellfun(@isempty, wanted))
                            tc.verifySubstring(text, strtrim(regexprep(w{1}, '\s+', ' ')), [e.id ' ' d.id ' ' lang{1}]);
                        end
                    end
                end
            end
            % the inputs of a design, and their help texts once their chapter is written
            put(tc, 'chapters.csv', sprintf('chapter;part;tool\ndesign_engine;3;design.engine\n'));
            defs = gbd.params.definitions();
            defs = defs(~strcmp({defs.kind}, 'derived'));
            C = gbman.chapters();
            written = C(strcmp({C.name}, 'design_engine')).written;
            for lang = {'tr', 'en'}
                put(tc, fullfile(lang{1}, 'design_engine.md'), sprintf('# x\n\n{{inputs design.engine}}\n'));
                text = readable(gbman.render('design_engine', lang{1}, 'Root', tc.Root, 'Draw', false));
                W = gbd.ui.str(lang{1});
                for d = defs
                    tc.verifySubstring(text, readable(gbd.ui.symbolHtml(d.id, lang{1}), true), d.id);
                    if written
                        tc.verifyTrue(isfield(W, ['help_' d.id]), sprintf('%s: no help text (%s)', d.id, lang{1}));
                    end
                end
            end
            % a chapter without its table
            copyFixture(tc);
            replace(tc, 'tr', 'calc_bolt', '{{inputs calc.bolt}}', '');
            replace(tc, 'en', 'calc_bolt', '{{inputs calc.bolt}}', '');
            put(tc, 'chapters.csv', sprintf('chapter;part;tool\ncalc_bolt;3;calc.bolt\n'));
            tc.verifyEqual(kinds(gbman.check(tc.Root, {'calc_bolt'})), {'inputs', 'inputs'});
            tc.verifyEmpty(lines(ofKind(tc.Real, {'inputs'})));
        end

        function testEveryControlIsNamed(tc)
            for lang = {'tr', 'en'}
                setLanguage(tc.App, lang{1});
                tc.verifyEmpty(gbman.unnamed(tc.App, 'reports.excel', tc.Root), lang{1});
            end
            replace(tc, 'en', 'reports_excel', '{{ui export_wb_write}}', 'the button');
            left = gbman.unnamed(tc.App, 'reports.excel', tc.Root);
            tc.verifyNumElements(left, 1);
            tc.verifySubstring(left{1}, gbd.ui.str('export_wb_write', 'en'));
            tc.verifySubstring(left{1}, 'export_wb_write');
            % left out on purpose: with a reason only
            put(tc, 'exceptions.csv', sprintf('tool;control;reason\nreports.excel;export_wb_write;\n'));
            tc.verifyNumElements(gbman.unnamed(tc.App, 'reports.excel', tc.Root), 1);
            put(tc, 'exceptions.csv', sprintf('tool;control;reason\nreports.excel;export_wb_write;named in another chapter\n'));
            tc.verifyEmpty(gbman.unnamed(tc.App, 'reports.excel', tc.Root));
            % the real chapters of the pages of their own
            T = gbd.tools.catalog();
            C = gbman.chapters();
            pages = intersect({T(cellfun(@isempty, {T.calc})).id}, {C([C.written]).tool}, 'stable');
            for lang = {'tr', 'en'}         % the language is switched once: a switch writes every page of the window again
                setLanguage(tc.App, lang{1});
                for id = pages
                    tc.verifyEmpty(gbman.unnamed(tc.App, id{1}), [id{1} ' ' lang{1}]);
                end
            end
        end

        function testGivenInputsOfAnExample(tc)
            % a table input with the names of its columns, a cell left blank as a dash
            put(tc, 'chapters.csv', sprintf('chapter;part;tool\ncalc_bearing;3;calc.bearing\n'));
            put(tc, fullfile('examples', 'calc_bearing.csv'), sprintf(['example;input;value\nduty;n_rpm;6250\n' ...
                'duty;load_spectrum;60 2000 500 / 40 3000 NaN / NaN NaN NaN\n']));
            S = gbd.calc.bearing.spec();
            t = S.inputs(strcmp({S.inputs.id}, 'load_spectrum')).default;
            putBoth(tc, 'calc_bearing', sprintf('# x\n\n{{given duty}}\n'));
            for lang = {'tr', 'en'}
                html = gbman.render('calc_bearing', lang{1}, 'Root', tc.Root, 'Draw', false);
                text = readable(html);
                for name = reshape(t.Properties.CustomProperties.(['label_' lang{1}]), 1, [])
                    tc.verifySubstring(text, name{1});
                end
                tc.verifySubstring(text, [gbd.ui.fmt(6250, lang{1}) ' rpm']);
                tc.verifySubstring(html, ['<td class="num">' gbd.ui.fmt(3000, lang{1}) '</td><td class="num">–</td>']);
                tc.verifyFalse(contains(text, 'NaN'));
            end
        end

        function testControlsOfAPage(tc)
            setLanguage(tc.App, 'en');
            C = gbman.controls(tc.App, 'reports.excel');
            tc.verifyEqual(fieldnames(C)', {'kind', 'text', 'keys', 'tip'});
            field = C(strcmp({C.kind}, 'field'));
            tc.verifyEqual({field.text}, {gbd.ui.str('ui_out_folder', 'en')});       % its label
            button = C(strcmp({C.text}, gbd.ui.str('export_wb_write', 'en')));
            tc.verifyEqual({button.kind, button.tip}, {'button', gbd.ui.str('export_wb_tip_write', 'en')});
            tc.verifyTrue(any(strcmp(button.keys, 'export_wb_write')));
            C = gbman.controls(tc.App, 'design.history');
            tc.verifyTrue(any(strcmp({C.kind}, 'column')), 'the columns of a table');
        end

        function testBothLanguagesHaveTheSameSkeleton(tc)
            % the order of the placeholders inside a sentence is free, the blocks are not
            faults = {
                sprintf('4. Press {{ui page_compute}} (1).'), sprintf('- Press {{ui page_compute}} (1).')
                '### Formulas', '#### Formulas'
                '{{panel calc.bolt formulas}}', sprintf('More.\n\n{{panel calc.bolt formulas}}')
                '{{value m16.headline}}', '{{value m12.headline}}'
                '$F_{M}$', 'FM'
                sprintf('| {{ui bolt_check_separation}} | Decrease the working load or increase the preload. |\n'), ''
                };
            for k = 1:size(faults, 1)
                copyfile(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'manual', 'en', 'calc_bolt.md'), ...
                    fullfile(tc.Root, 'en', 'calc_bolt.md'), 'f');
                replace(tc, 'en', 'calc_bolt', faults{k, :});
                tc.verifyNotEmpty(intersect(kinds(gbman.check(tc.Root, {'calc_bolt'})), {'languages', 'render'}), faults{k, 1});
            end
            tc.verifyEmpty(lines(ofKind(tc.Real, {'languages', 'shots', 'examples'})));
        end

        function testUnknownPlaceholderFails(tc)
            faults = {
                '{{button page_compute}}',              'gbman:placeholder'
                '{{ui no_such_text}}',                  'gbman:placeholder'
                '{{param no_such_input}}',              'gbman:placeholder'
                '{{tool calc.nothing}}',                'gbman:placeholder'
                '{{ref calc_nothing}}',                 'gbman:placeholder'
                '{{value m99.headline}}',               'gbman:placeholder'
                '{{value m16.Fxyz}}',                   'gbman:placeholder'
                '{{value study.nothing}}',              'gbman:placeholder'
                'Metin {{inputs calc.bolt}} metin',     'gbman:placeholder'
                '{{inputs design.view}}',               'gbman:placeholder'
                '{{panel calc.bolt nothing}}',          'gbman:placeholder'
                '{{results calc.bolt m99}}',            'gbman:placeholder'
                '{{drawing calc.bolt 99}}',             'gbman:placeholder'
                '{{formula study.nothing}}',            'gbman:placeholder'
                '{{formula study.stage1 99}}',          'gbman:placeholder'
                '{{formula study.stage1 1-99}}',        'gbman:placeholder'
                '{{formula study.stage1 3-2}}',         'gbman:placeholder'
                '{{formula study.stage1 0}}',           'gbman:placeholder'
                '{{formula study.stage1 b}}',           'gbman:placeholder'
                '{{messages nothing}}',                 'gbman:placeholder'
                '{{shot calc_bolt_nothing}}',           'gbman:placeholder'
                'Metin {{ui page_compute} metin',       'gbman:format'
                'Metin $\frac{a}{b}$ metin',            'gbman:format'
                '#### Dördüncü düzey',                  'gbman:format'
                sprintf('| a | b |\n| --- | --- |\n| c |'), 'gbman:format'
                '> Kutu',                               'gbman:format'
                };
            for k = 1:size(faults, 1)
                put(tc, fullfile('tr', 'calc_bolt.md'), sprintf('# {{tool calc.bolt}}\n\nMetin.\n\n%s\n', faults{k, 1}));
                try
                    gbman.render('calc_bolt', 'tr', 'Root', tc.Root, 'Draw', false);
                    tc.verifyFail(faults{k, 1});
                catch err
                    tc.verifyEqual(err.identifier, faults{k, 2}, faults{k, 1});
                    tc.verifyTrue(~isempty(regexp(err.message, 'tr/calc_bolt\.md:[567]:', 'once')), err.message);
                end
            end
            tc.verifyEmpty(lines(ofKind(tc.Real, {'render'})));
        end

        function testComparisonWithAnsys(tc)
            % every table has its words, and the front page shows the numbers of the same file
            root = fileparts(fileparts(mfilename('fullpath')));
            for lang = {'tr', 'en'; 'README.tr.md', 'README.md'; ',', '.'}
                for name = {'same', 'stress', 'tilt'}
                    [heads, rows] = gbman.ansys(name{1}, lang{1});
                    tc.verifySize(rows, [size(rows, 1), 5]);
                    tc.verifyFalse(any(cellfun(@isempty, [heads(:); rows(:)])), name{1});
                end
                [heads, rows] = gbman.ansys('stress', lang{1});
                text = strrep(fileread(fullfile(root, lang{2}), 'Encoding', 'UTF-8'), sprintf('\r'), '');
                text = regexp(text, '<!-- sayi:ansys_table -->\s*(.*?)\s*<!-- /sayi -->', 'tokens', 'once');
                line = @(c) ['| ' strjoin(c, ' | ') ' |'];
                rows = cellfun(line, num2cell(rows, 2).', 'UniformOutput', false);
                tc.verifyEqual(text{1}, strjoin([{line(heads), line(repmat({'---'}, 1, 5))}, rows], newline), 'run update_readme');
                [~, rows] = gbman.ansys('same', lang{1});
                tc.verifyTrue(any(strcmp(rows(:, 3), ['0' lang{3} '1601 mm'])));
                tc.verifyTrue(any(contains(rows(:, 5), ['4' lang{3} '8'])));
            end
            tc.verifyEqual(sum(contains(rows(:, 3), '14,724 N')), 1);
            tc.verifyError(@() gbman.ansys('nothing', 'tr'), 'gbman:placeholder');
        end

        function testNoTypedResultNumbers(tc)
            for typed = {'5.400 N', '%12', '35 kN', '84,3 N·m', '16 mm'}
                put(tc, fullfile('tr', 'reports_excel.md'), strrep(fileread(fixture('tr', 'reports_excel'), 'Encoding', 'UTF-8'), ...
                    'Kitapta o hesabın', [typed{1} ' çıkar. Kitapta o hesabın']));
                P = gbman.check(tc.Root, {'reports_excel'});
                tc.verifyEqual(kinds(P), {'numbers'}, typed{1});
                tc.verifySubstring(P(1).text, typed{1});
            end
            put(tc, fullfile('tr', 'reports_excel.md'), strrep(fileread(fixture('tr', 'reports_excel'), 'Encoding', 'UTF-8'), ...
                'Kitapta o hesabın', 'Kitapta 2 sayfa ve o hesabın'));      % a count is no result
            tc.verifyEmpty(lines(gbman.check(tc.Root, {'reports_excel'})));
            tc.verifyEmpty(lines(ofKind(tc.Real, {'numbers'})));
        end

        function testNoRawIds(tc)
            for lang = {'tr', 'en'}
                for name = {'start_window', 'calc_bolt', 'reports_excel'}
                    text = readable(gbman.render(name{1}, lang{1}, 'Root', tc.Root, 'Draw', false));
                    tc.verifyEmpty(rawIds(text, lang{1}), name{1});
                    tc.verifyFalse(contains(text, '{{'), name{1});
                end
            end
            replace(tc, 'tr', 'start_window', 'Bu örnekte', 'Bu örnekte n_prop_rpm');
            tc.verifyEqual(kinds(gbman.check(tc.Root, {'start_window'})), {'ids'});
            tc.verifyEmpty(lines(ofKind(tc.Real, {'ids'})));
        end

        function testMarksInALine(tc)
            % symbols set as text, the marks of the format, and what only looks like one
            put(tc, 'chapters.csv', sprintf('chapter;part;tool\napp_test;5;\n'));
            marks = {
                '$\Delta m$, $K_{H\beta}$, $x^{2} \le 1.5$, $a - b$', 'Δm, KHβ, x2 ≤ 1,5, a − b'
                '**kalın {{ui page_compute}}** ve *eğik*',      ['<strong>kalın <b class="ui">' gbd.ui.str('page_compute', 'tr') '</b></strong> ve <em>eğik</em>']
                '2 * 3 * 4 ve `a_b*c*`',                        '2 * 3 * 4 ve <code>a_b*c*</code>'
                'a < b & [sayfa](https://example.org/a?b=1&c=2)', 'a &lt; b &amp; <a href="https://example.org/a?b=1&amp;c=2">sayfa</a>'
                '**{{ui goalpage_head_steps}}.** Satırlar',     ['<strong><b class="ui">' gbd.ui.str('goalpage_head_steps', 'tr') '</b></strong> Satırlar']
                'Üç girdi vardır:',                             '<p class="lead">Üç girdi vardır:</p>'
                };
            putBoth(tc, 'app_test', sprintf('# x\n\n%s\n', strjoin(marks(:, 1), sprintf('\n\n'))));
            html = gbman.render('app_test', 'tr', 'Root', tc.Root, 'Draw', false);
            tc.verifySubstring(readable(html), marks{1, 2});
            for k = 2:size(marks, 1)
                tc.verifySubstring(html, marks{k, 2});
            end
            put(tc, fullfile('tr', 'app_test.md'), sprintf('# x\n\n1. bir\n2. iki\n   devamı\n  - iç\n\n{{changelog}}\n\n3. üç\n'));
            html = gbman.render('app_test', 'tr', 'Root', tc.Root, 'Draw', false);
            tc.verifySubstring(html, sprintf('<li>iki devamı\n<ul>\n<li>iç</li>\n</ul>\n</li>'));
            tc.verifySubstring(html, sprintf('<ol start="3">\n<li>üç</li>'));
        end

        function testPartsOfAFormula(tc)
            % one part, several, all: each one asked for is there, as text and drawn
            put(tc, 'chapters.csv', sprintf('chapter;part;tool\napp_test;5;\n'));
            tex = gbman.design('study').trace;
            tex = tex(strcmp({tex.id}, 'derived.ratio')).formula_tex;
            n = numel(regexp(tex, '\\quad')) + 1;
            tc.assertGreaterThan(n, 2);
            one = arrayfun(@(k) formulaText(tc, sprintf(' %d', k)), 1:n, 'UniformOutput', false);
            tc.verifyNumElements(unique(one), n);
            tc.verifyEqual(formulaText(tc, ' 2-3'), [one{2} ', ' one{3}]);
            tc.verifyEqual(formulaText(tc, sprintf(' 1-%d', n)), strjoin(one, ', '));
            tc.verifyEqual(formulaText(tc, ''), strjoin(one, ', '));
            px = cellfun(@(which) widthOf(tc, which), {' 2', ' 3', ' 2-3'});
            tc.verifyGreaterThan(px(3), px(1) + px(2), 'both parts drawn on one line');
        end

        function testNumbersOfTheFreeRuns(tc)
            % the chapters that name a design run other than the study, with these runs
            % computed: about half a minute each, so in a test of its own
            C = gbman.chapters();
            root = fileparts(fileparts(mfilename('fullpath')));
            runs = setdiff(gbman.design(), {'study', 'fixed'});
            named = cellfun(@(c) contains(fileread(fullfile(root, 'manual', 'tr', [c '.md']), 'Encoding', 'UTF-8'), ...
                strcat({' '}, runs, {'.'})), {C([C.written]).name});
            written = {C([C.written]).name};
            if any(named)
                tc.verifyEmpty(lines(gbman.check('', written(named))));
            end
        end

        function testValuesAreTheApps(tc)
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            in.thread = 'M16';
            in.FA_N = 35000;
            out = gbd.calc.bolt.compute(in);
            value = @(name, lang) gbman.values(name, lang, 'calc_bolt', tc.Root);
            tc.verifyEqual(value('m16.headline', 'tr'), [gbd.ui.fmt(out.headline.value, 'tr') ' N·m']);
            row = out.rows(strcmp({out.rows.id}, 'F_KR'));
            [text, x, unit] = value('m16.FKR', 'en');
            tc.verifyEqual({text, x, unit}, {[gbd.ui.fmt(row.value, 'en') ' N'], row.value, 'N'});
            tc.verifyEqual(value('m16.row.F_KR', 'en'), text);
            c = out.checks(strcmp({out.checks.id}, 'bolt_load'));
            [~, x] = value('m16.limit.bolt_load', 'tr');
            tc.verifyEqual(x, c.limit);
            tc.verifyEqual(value('m16.in.thread', 'tr'), gbd.ui.str('choice_thread_M16', 'tr'));
            tc.verifyEqual(value('default.in.FA_N', 'tr'), '10.000 N');
            % the T700 example with the width ratio 0.8, and as it is
            for id = {'fixed', 'study'}
                R = gbman.design(id{1}).R;
                m = gbd.arch.massOf(R.best);
                tc.verifyEqual(value([id{1} '.mass'], 'tr'), [gbd.ui.fmt(m, 'tr') ' kg']);
                tc.verifyEqual(value([id{1} '.mass'], 'en'), [gbd.ui.fmt(m, 'en') ' kg']);
                tc.verifyEqual(value([id{1} '.designs'], 'tr'), gbd.ui.fmt(sum(R.n_designs), 'tr'));
            end
            tc.verifyEqual(value('study.in.n_prop_rpm', 'tr'), '1.700 rpm');
            res = gbman.design('study');
            [~, x] = value('study.layout.shafts.d_o,in', 'tr');
            tc.verifyEqual(x, traceValue(res, 'layout.shafts', 'd_o,in'));
            tc.verifyEqual(value('app.version', 'en'), gbd.version());
        end

        function testIndexesAndMessages(tc)
            % the blocks of the appendices, each with something of the app in it
            words = {'{{symbols}}', 'εα'; '{{sources}}', 'www.skf.com'; '{{changelog}}', '0.1.0'; ...
                '{{coverage design}}', 'ISO 6336'; '{{messages bolt}}', '…'; '{{messages design}}', '…'};
            put(tc, 'chapters.csv', sprintf('chapter;part;tool\napp_test;5;\n'));
            for lang = {'tr', 'en'}
                for k = 1:size(words, 1)
                    put(tc, fullfile(lang{1}, 'app_test.md'), sprintf('# x\n\n%s\n', words{k, 1}));
                    text = readable(gbman.render('app_test', lang{1}, 'Root', tc.Root, 'Draw', false));
                    tc.verifySubstring(text, words{k, 2}, words{k, 1});
                    text = regexprep(text, 'https?://\S+', '');        % an address may hold any sign
                    tc.verifyEmpty(regexp(text, '%[sd]\>|\w_\w', 'match'), words{k, 1});
                end
            end
        end

        function testContentsPagesMatch(tc)
            tc.assumeNotEmpty(gbd.report.edgePath(), 'Microsoft Edge is not installed on this computer.');
            out = fullfile(tc.Root, 'çıktı klasörü');
            files = gbman.build('tr', out, 'Root', tc.Root);
            tc.verifyEqual(files.missing, {'calc_bolt_page'});
            [~, name] = fileparts(files.pdf);
            tc.verifyEqual(name, ['Kullanim_Kilavuzu-' gbd.version()]);
            P = gbman.contents(files.pdf);
            tc.verifyGreaterThan(P.pages, 6);
            % the bookmark of each chapter, the number in the table of contents, the page file
            html = fileread(files.html, 'Encoding', 'UTF-8');
            chapters = {'start_window', 'Pencere ve menü'; 'calc_bolt', gbd.ui.str('tool_calc_bolt_title', 'tr'); ...
                'reports_excel', gbd.ui.str('tool_reports_excel_title', 'tr')};
            at = zeros(1, 3);
            for k = 1:3
                b = P.outline(strcmp({P.outline.title}, sprintf('%d %s', k, chapters{k, 2})));
                tc.assertNumElements(b, 1, chapters{k, 2});
                tc.verifyEqual(b.level, 2);
                at(k) = b.page;
                shown = regexp(html, ['<a href="#' chapters{k, 1} '"><span class="what">.*?<span class="at">(\d+)</span>'], ...
                    'tokens', 'once');
                tc.verifyEqual(str2double(shown{1}), at(k), chapters{k, 1});
            end
            tc.verifyTrue(all(diff(at) > 0));
            tc.verifyEqual(fileread(files.pages), sprintf('tool;page\ncalc.bolt;%d\nreports.excel;%d\n', at(2:3)));
            tc.verifyEqual(sum([P.outline.level] == 1), 3, 'the table of contents and the two parts');
        end
    end

    methods (Access = private)
        function s = formulaText(tc, which)
            % The parts which of the formula of the ratio, as text.
            put(tc, fullfile('tr', 'app_test.md'), sprintf('# x\n\n{{formula study.derived.ratio%s}}\n', which));
            html = gbman.render('app_test', 'tr', 'Root', tc.Root, 'Draw', false);
            s = regexp(html, '<div class="formula">(.*?)</div>', 'tokens', 'once');
            s = readable(s{1});
        end

        function w = widthOf(tc, which)
            % The width of the drawn parts, pixels.
            formulaText(tc, which);
            put(tc, fullfile('en', 'app_test.md'), sprintf('# x\n\n{{formula study.derived.ratio%s}}\n', which));
            html = gbman.render('app_test', 'en', 'Root', tc.Root);
            w = str2double(regexp(html, '(?<=width=")\d+', 'match', 'once'));
        end

        function put(tc, name, text)
            % The file name of the copy with this text.
            fid = fopen(fullfile(tc.Root, name), 'w', 'n', 'UTF-8');
            closer = onCleanup(@() fclose(fid));
            fwrite(fid, unicode2native(text, 'UTF-8'), 'uint8');
        end

        function putBoth(tc, chapter, text)
            % A chapter of the copy with this text in both languages.
            put(tc, fullfile('tr', [chapter '.md']), text);
            put(tc, fullfile('en', [chapter '.md']), text);
        end

        function replace(tc, lang, chapter, from, to)
            % A text of a chapter of the copy exchanged; it must be there.
            file = fullfile(lang, [chapter '.md']);
            text = strrep(fileread(fullfile(tc.Root, file), 'Encoding', 'UTF-8'), char(13), '');
            tc.assertTrue(contains(text, from), from);
            put(tc, file, strrep(text, from, to));
        end
    end
end

function file = fixture(lang, chapter)
file = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'manual', lang, [chapter '.md']);
end

function P = ofKind(P, names)
P = P(ismember({P.kind}, names));
end

function t = lines(P)
t = reshape({P.text}, 1, []);
end

function k = kinds(P)
k = reshape({P.kind}, 1, []);
end

function [own, said] = withoutRange(inputs, lang)
% The source texts of the inputs of a calculator without the sentence on the ranges
% (<calculator>_src_range of the dictionary), and that sentence as the manual prints it.
W = gbd.ui.str(lang);
f = fieldnames(W);
own = strtrim({inputs.(['source_' lang])});
said = '';
for k = reshape(find(endsWith(f, '_src_range')), 1, [])
    has = endsWith(own, W.(f{k}));
    if any(has)
        own(has) = strtrim(erase(own(has), W.(f{k})));
        said = readable(gbd.ui.prose(W.(f{k}), 'html'));
    end
end
end

function s = readable(html, bare)
% The text of a part of the manual with single spaces; bare leaves out a symbol in
% parentheses at its end.
if nargin > 1 && bare
    html = regexprep(html, ' \([^()]*\)$', '');
end
s = regexprep(html, 'src="data:[^"]*"', '');
s = regexprep(s, '</?(p|li|tr|td|th|h\d|div|br|table)[^>]*>', ' ');
s = strrep(textOf(s), char(160), ' ');
s = strtrim(regexprep(s, '\s+', ' '));
end
