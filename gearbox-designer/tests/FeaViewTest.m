classdef FeaViewTest < matlab.unittest.TestCase
%FEAVIEWTEST The FEA (T700) view: the audited finite-element results of the earlier
%   project's T700 example (data/fea_t700, read by gbd.fea.load), their cards, the list
%   of the results not shown, the two figures drawn from the set's data files, the
%   number format of the values (gbd.ui.fmtNumbers) and the last design tool of the app.
%   The set is checked against the MD5 table of its KAYNAK.md; the error paths run on
%   broken copies of it in a temporary folder. Expected numbers are written by hand.
%   Each app test opens its own hidden window and closes it.

    methods (Test)
        % ---- the data set
        function testPayloadIntact(tc)
            folder = setFolder();
            rows = payloadTable(folder);
            tc.assertSize(rows, [17 2]);
            for j = 1:size(rows, 1)
                file = fullfile(folder, rows{j, 1});
                tc.verifyTrue(isfile(file), rows{j, 1});
                if ~isempty(rows{j, 2})
                    tc.verifyEqual(md5Of(file), rows{j, 2}, rows{j, 1});
                end
            end
            tc.verifyEqual(rows(cellfun(@isempty, rows(:, 2)), 1), {'KAYNAK.md'});   % its row has no MD5
            tc.verifyEqual(sort(filesUnder(folder)), sort(rows(:, 1)));   % no file the table does not list
        end

        function testPayloadHygiene(tc)
            % no path of a machine and no dump file named in the set; a PNG is read
            % without its pixel data (IDAT), whose compressed bytes match by chance
            folder = setFolder();
            pattern = '[A-Za-z]:[\\/]|/users/|\\users\\|_dump\.txt';
            for name = filesUnder(folder)'
                file = fullfile(folder, name{1});
                if endsWith(name{1}, '.png')
                    text = char(pngChunksButPixels(file));
                else
                    text = readUtf8(file);
                end
                tc.verifyEmpty(regexpi(text, pattern, 'match'), name{1});
            end
        end

        function testLoad(tc)
            D = gbd.fea.load();
            tc.verifyEqual(D.items.id', ["FE-01" "FE-02" "FE-03" "FE-04" "FE-11" "FE-12" "FE-06" "FE-08" ...
                "FE-09" "FE-10"]);
            tc.verifyEqual(D.items.order', 1:10);
            tc.verifyEqual(D.excluded.id', compose("X-%02d", [1 5:9 11:18 20:23]));   % 18 rows
            tc.verifyEmpty(intersect(D.items.id, D.excluded.id));
            tc.verifyFalse(any(ismissing(D.items), 'all'));
            tc.verifyFalse(any(ismissing(D.excluded), 'all'));
            tc.verifyEqual(D.items.analytic_value(ismember(D.items.id, ["FE-04" "FE-06" "FE-10"]))', ["" "" ""]);
            tc.verifySubstring(D.excluded.item_tr(D.excluded.id == "X-18"), '"son konik burun"');
            % the figures: four items with a PNG of the set, two drawn by the app, four none
            png = ismember(D.items.id, ["FE-01" "FE-04" "FE-11" "FE-09"]);
            tc.verifyTrue(all(endsWith(D.items.png_tr(png), '_tr.png') & isfile(D.items.png_tr(png))));
            tc.verifyTrue(all(endsWith(D.items.png_en(png), '_en.png') & isfile(D.items.png_en(png))));
            tc.verifyEqual([D.items.png_tr(~png); D.items.png_en(~png)]', repmat("", 1, 12));
            tc.verifyEqual(D.items.id(D.items.figure == "app-drawn")', ["FE-06" "FE-10"]);
            tc.verifyEqual(D.items.id(D.items.figure == "none")', ["FE-02" "FE-03" "FE-12" "FE-08"]);
            tc.verifyNotEmpty(regexp(D.folder, '^([A-Za-z]:[\\/]|[\\/])', 'once'), D.folder);   % absolute
            tc.verifyTrue(endsWith(D.folder, fullfile('data', 'fea_t700')), D.folder);
        end

        function testLoadRejectsBadData(tc)
            broken = {
                'items.csv', 'FE-02;2;', 'FE-01;2;', 'FE-01'                    % an id used twice
                'excluded.csv', 'X-01;', 'FE-10;', 'FE-10'                      % an item id in the list too
                'items.csv', ';Hz | Hz | Hz;', ';Hz | Hz;', 'FE-03'             % three groups, two units
                'items.csv', ';none;No figure (one', ';app-drawn;No figure (one', 'FE-02'};   % not drawn
            for j = 1:size(broken, 1)
                folder = brokenCopy(tc, broken{j, 1:3});
                verifyDataError(tc, @() gbd.fea.load(folder), broken{j, 4});
            end
            folder = setCopy(tc);                                           % a PNG of FE-04 missing
            delete(fullfile(folder, 'figures', 'p2_case_defl_tr.png'));
            verifyDataError(tc, @() gbd.fea.load(folder), 'FE-04');
        end

        % ---- numbers, cards and the list
        function testFmtNumbers(tc)
            written = {
                '1363.13', '1.363,13', '1,363.13'
                '1368.40', '1.368,40', '1,368.40'
                '913.0', '913,0', '913.0'
                '0.0371', '0,0371', '0.0371'
                '3309', '3.309', '3,309'
                '9.47e7', '9,47×10⁷', '9.47×10⁷'
                '2.5e-3', '2,5×10⁻³', '2.5×10⁻³'
                '1.5e+05', '1,5×10⁵', '1.5×10⁵'
                '3.14 –', '3,14 –', '3.14 –'
                '252.13 / 1363.13 | 913.0', '252,13 / 1.363,13 | 913,0', '252.13 / 1,363.13 | 913.0'};
            for j = 1:size(written, 1)
                tc.verifyEqual(gbd.ui.fmtNumbers(written{j, 1}, 'tr'), written{j, 2}, written{j, 1});
                tc.verifyEqual(gbd.ui.fmtNumbers(written{j, 1}, 'en'), written{j, 3}, written{j, 1});
            end
            for s = {'T700', 'LD-08', 'FE-06', '4d723c5', '0c5336e', '≤1 / ≤3', '—', 'kavrama bandı', ...
                    '', '1.2.3', 'v2.10.4'}            % no number next to a point and a digit
                tc.verifyEqual(gbd.ui.fmtNumbers(s{1}, 'tr'), s{1}, s{1});
                tc.verifyEqual(gbd.ui.fmtNumbers(s{1}, 'en'), s{1}, s{1});
            end
            tc.verifyEqual(gbd.ui.fmtNumbers("3309", 'tr'), '3.309');          % text in, char out
            tc.verifyError(@() gbd.ui.fmtNumbers('1', 'de'), 'gbd:ui:lang');
        end

        function testFigureImage(tc)
            D = gbd.fea.load();
            % the PNG of the language, by its _tr / _en ending (items.csv lists _en first)
            for c = {1, 'p2_benchmark'; 4, 'p2_case_defl'; 5, 'step35_case'; 9, 'step35_carrier'}'
                for lang = {'tr', 'en'}                                     % FE-01, FE-04, FE-11, FE-09
                    file = fullfile(D.folder, 'figures', sprintf('%s_%s.png', c{2}, lang{1}));
                    img = gbd.fea.figureImage(D, c{1}, lang{1});
                    tc.verifyEqual(img.src, ['data:image/png;base64,' matlab.net.base64encode(bytesOf(file))]);
                    info = imfinfo(file);
                    tc.verifyEqual(img.width, info.Width);
                end
            end
            tc.verifyEmpty(gbd.fea.figureImage(D, 2, 'tr'));                % FE-02 has no figure
            for k = [7 10]                                                  % FE-06 and FE-10 are drawn
                img = gbd.fea.figureImage(D, k, 'tr');
                id = char(D.items.id(k));
                tc.verifyTrue(startsWith(img.src, 'data:image/png;base64,iVBORw0KGgo'), id);   % a PNG
                tc.verifyGreaterThan(img.width, 500, id);
            end
        end

        function testItemHtmlBothLanguages(tc)
            D = gbd.fea.load();
            W = struct('tr', {{'Ne kadar güvenilir?', 'Kaynak notları (İngilizce)'}}, ...
                'en', {{'How reliable is it?', 'Source notes'}});
            E = cardBlocks();
            tc.assertEqual(E(:, 1)', cellstr(D.items.id'));                 % a row for each item, in order
            for k = 1:height(D.items)
                item = D.items(k, :);
                id = char(item.id);
                e = E(k, :);
                for lang = {'tr', 'en'}
                    L = lang{1};
                    img = gbd.fea.figureImage(D, k, L);
                    html = gbd.fea.itemHtml(item, L, img);
                    what = [id ' ' L];
                    txt = textOf(html);
                    tc.verifySubstring(txt, [id ' · ' char(item.(['title_' L]))], what);
                    for f = {'value_names', 'caption', 'analytic_method', 'design_state', 'caveat'}
                        for p = strsplit(char(item.([f{1} '_' L])), '  ')       % each paragraph of it
                            tc.verifySubstring(txt, gbd.fea.prose(p{1}, 'plain', L), [what ' ' f{1}]);
                        end
                    end
                    tc.verifySubstring(txt, W.(L){1}, what);
                    tc.verifySubstring(html, '<details>', what);
                    tc.verifySubstring(txt, W.(L){2}, what);
                    tc.verifySubstring(txt, char(item.value_source), what);       % as written
                    tc.verifyFalse(contains(html, 'Drawing spec') || contains(html, 'Check before drawing'), what);
                    for bad = {'NaN', '<missing>', '\frac', 'file:', D.folder}
                        tc.verifyFalse(contains(txt, bad{1}), [what ': ' bad{1}]);
                    end
                    tc.verifyEmpty(regexp(txt, '[A-Za-z]:[\\/]', 'match'), what);
                    % the value and analytic blocks, in the format of the language
                    column = 2 + strcmp(L, 'en');
                    tc.verifySubstring(textOf(blockOf(html, 'p', 'fea-value')), e{column}, what);
                    analytic = textOf(blockOf(html, 'div', 'fea-analytic'));
                    tc.verifyEqual(isempty(e{column + 2}), strlength(item.analytic_value) == 0, what);
                    if strlength(item.analytic_value) == 0                  % the method alone
                        tc.verifyEqual(analytic, [gbd.ui.str('ui_fea_analytic', L) ' ' ...
                            gbd.fea.prose(item.(['analytic_method_' L]), 'plain', L)], what);
                    else
                        tc.verifySubstring(analytic, e{column + 2}, what);
                    end
                    % under the value block the sentence that says what its numbers are, and
                    % right under it the figure, the PNG of the language
                    after = strtrim(extractAfter(extractAfter(html, '<p id="fea-value">'), '</p>'));
                    names = ['<p class="muted">' gbd.fea.prose(char(item.(['value_names_' L])), 'html', L) '</p>'];
                    tc.verifyTrue(startsWith(after, names), what);
                    if isempty(img)
                        tc.verifyFalse(contains(html, '<img'), what);
                    else
                        after = strtrim(extractAfter(after, names));
                        tc.verifyTrue(startsWith(after, ['<img src="' img.src '"']), what);
                    end
                    if any(strcmp(id, {'FE-01', 'FE-04', 'FE-11', 'FE-09'}))
                        tc.verifySubstring(html, ['src="data:image/png;base64,' ...
                            matlab.net.base64encode(bytesOf(char(item.(['png_' L])))) '"'], what);
                    end
                end
            end
        end

        function testExcludedHtml(tc)
            D = gbd.fea.load();
            W = struct('tr', {{'Gösterilmeyen sonuçlar', 'Rapor: EN s. 33, 49 · TR s. 35, 51'}}, ...
                'en', {{'Results not shown', 'Report: EN p. 33, 49 · TR p. 35, 51'}});
            for lang = {'tr', 'en'}
                L = lang{1};
                txt = textOf(gbd.fea.excludedHtml(D, L));
                tc.verifySubstring(txt, W.(L){1});
                tc.verifySubstring(txt, gbd.ui.str('ui_fea_estimate', L));
                for j = 1:height(D.excluded)
                    id = char(D.excluded.id(j));
                    tc.verifyEqual(count(txt, [id ' · ']), 1, id);          % ids are cited in the texts too
                    tc.verifySubstring(txt, [id ' · ' gbd.fea.prose(D.excluded.(['item_' L])(j), 'plain', L)], id);
                    tc.verifySubstring(txt, gbd.fea.prose(D.excluded.(['reason_' L])(j), 'plain', L), id);
                end
                tc.verifySubstring(char(extractBetween(txt, 'X-05 · ', 'X-06 · ')), W.(L){2});
            end
            txt = textOf(gbd.fea.excludedHtml(D, 'tr'));
            tc.verifySubstring(char(extractBetween(txt, 'X-12 · ', 'X-13 · ')), ...
                'Rapor: EN s. 1, 21, 32, 49–50 · TR s. 1, 21, 34, 51–52');
        end

        % ---- the drawn figures
        function testDrawFigures(tc)
            D = gbd.fea.load();
            open = numel(findall(groot, 'Type', 'figure'));
            folder = newFolder(tc);
            expected = struct('id', {'FE-06', 'FE-10'}, 'key', {'fea_fe06_', 'fea_fe10_'}, 'n', {7, 5}, ...
                'check', {struct('bands', [9 25 46], 'steady', [3 11 16]), ...
                          struct('inband', 13, 'oop', 8, 'n_oop', 0:7)}, ...
                'marks', {struct('grey', 147, 'orange', 9, 'ytop', 12933.35), ...
                          struct('circles', 30, 'red', 13, 'crosses', 8)});
            tick = struct('tr', '12.000', 'en', '12,000');
            for e = expected
                src = char(D.items.figure_source(D.items.id == e.id));
                for lang = {'tr', 'en'}
                    L = lang{1};
                    file = fullfile(folder, sprintf('%s_%s.png', e.id, L));
                    [out, info] = gbd.fea.drawFigure(e.id, D, L, file);
                    what = [e.id ' ' L];
                    tc.verifyEqual(out, file, what);
                    png = imfinfo(file);
                    tc.verifyEqual(png.Format, 'png', what);
                    tc.verifyEqual(info.xlabel, gbd.ui.str([e.key 'xlabel'], L), what);
                    tc.verifyEqual(info.ylabel, gbd.ui.str([e.key 'ylabel'], L), what);
                    tc.verifyEqual(info.legend, arrayfun(@(j) gbd.ui.str(sprintf('%slegend%d', e.key, j), L), ...
                        1:e.n, 'UniformOutput', false), what);
                    for t = [{info.xlabel, info.ylabel}, info.legend]          % the texts of figure_source
                        tc.verifyTrue(contains(src, "'" + t{1} + "'"), [what ': ' t{1}]);
                    end
                    tc.verifyTrue(any(strcmp(info.yticklabels, tick.(L))), what);
                    tc.verifyEqual(info.check, e.check, what);
                    tc.verifyEqual(info.marks, e.marks, 'AbsTol', 0.01, what);
                end
            end
            tc.verifyError(@() gbd.fea.drawFigure('FE-01', D, 'tr', fullfile(folder, 'x.png')), 'gbd:fea:data');
            % data that fail the checks before drawing: a row of the 1x band removed from
            % the case modes, an h = 1 row from the gear web's in-band families
            copy = withoutRow(tc, 'case_modes.csv', @(v) v(1) >= 2733 && v(1) <= 3749);
            verifyDataError(tc, @() gbd.fea.drawFigure('FE-06', gbd.fea.load(copy), 'tr', ...
                fullfile(folder, 'x.png')), 'FE-06');
            copy = withoutRow(tc, 'web_bare_inband.csv', @(v) v(3) == 1);
            verifyDataError(tc, @() gbd.fea.drawFigure('FE-10', gbd.fea.load(copy), 'en', ...
                fullfile(folder, 'x.png')), 'FE-10');
            tc.verifyEqual(numel(findall(groot, 'Type', 'figure')), open);        % none left open
            % the texts come from the dictionary, not from the code
            src = readUtf8(fullfile(repoRoot(), '+gbd', '+fea', 'drawFigure.m'));
            tc.verifyFalse(contains(src, 'Tehlikeli aralıklar'));
            tc.verifyFalse(contains(src, 'Düzlem dışı titreşim'));
        end

        % ---- the tool of the app
        function testAppTabForStudy(tc)
            D = gbd.fea.load();
            N = height(D.items);
            app = openApp(tc);
            applyLibrary(app, 'study_t700');                                % no run needed
            T = gbd.tools.catalog();
            ids = toolIds(app, 'design');
            tc.verifyEqual(ids, {T(strcmp({T.group}, 'design')).id});      % the menu as the catalog
            hosted = {'design.engine', 'design.arch', 'design.result', 'design.view', ...
                'design.trace', 'design.history', 'design.fea'};            % today's design pages
            tc.verifyEqual(numel(intersect(ids, hosted)), 7);
            tc.verifyEqual(intersect(hosted, builtTools(app)), {'design.engine'});    % the others at first use
            tc.verifyEqual(ids(end - 1:end), {'design.compare', 'design.fea'});    % last, after the comparison
            tc.verifyEqual(toolTitle(app, 'design.fea'), gbd.ui.str('tool_design_fea_title', 'tr'));
            verifyIntro(tc, app, 'tr');
            g = app.FeaTree.Parent;
            tc.verifyEqual(g.RowHeight{1}, 'fit');
            tc.verifyGreaterThan(g.ColumnWidth{1}, 0);
            tc.verifyEqual(feaNodeCount(app), 11);                          % N + 1: the ten items, the list
            nodes = app.FeaTree.Children;
            tc.verifyEqual([nodes.NodeData], [1:N 0]);
            tc.verifyEqual({nodes.Text}, gbd.fea.nodeTexts(D, 'tr'));
            tc.verifyEqual(nodes(7).Text, '7. FE-06 · Planet kademesi');
            tc.verifyEqual(nodes(end).Text, 'Gösterilmeyen sonuçlar (18)');
            tc.verifyEqual(app.FeaTree.SelectedNodes, nodes(1));
            tc.verifySubstring(textOf(feaDetailHtml(app)), ['FE-01 · ' char(D.items.title_tr(1))]);
            showFeaItem(app, 7);
            html = feaDetailHtml(app);
            tc.verifySubstring(textOf(html), ['FE-06 · ' char(D.items.title_tr(7))]);
            tc.verifySubstring(html, 'src="data:image/png;base64,');      % its drawn figure
            setValue(app, 'h_cruise_m', 7620);                              % another entry: the view stays
            tc.verifyEqual(app.FeaTree.SelectedNodes.NodeData, 7);
            tc.verifyEqual(feaDetailHtml(app), html);
            showFeaItem(app, 99);                                           % no such node: nothing changes
            tc.verifyEqual(feaDetailHtml(app), html);
            tc.verifyEqual(app.FeaTree.SelectedNodes.NodeData, 7);
            setLanguage(app, 'en');
            tc.verifyEqual(toolTitle(app, 'design.fea'), gbd.ui.str('tool_design_fea_title', 'en'));
            tc.verifyEqual(app.FeaTree.SelectedNodes.NodeData, 7);          % the selection is kept
            tc.verifySubstring(textOf(feaDetailHtml(app)), ['FE-06 · ' char(D.items.title_en(7))]);
            tc.verifyEqual({app.FeaTree.Children.Text}, gbd.fea.nodeTexts(D, 'en'));
            tc.verifyEqual(app.FeaTree.Children(7).Text, '7. FE-06 · Planetary stage');
            tc.verifyEqual(app.FeaTree.Children(end).Text, 'Results not shown (18)');
            verifyIntro(tc, app, 'en');
            showFeaItem(app, 0);
            txt = textOf(feaDetailHtml(app));
            tc.verifySubstring(txt, 'Results not shown');
            for j = [1 5:9 11:18 20:23]
                tc.verifySubstring(txt, sprintf('X-%02d · ', j));
            end
        end

        function testAppTabOtherEngine(tc)
            D = gbd.fea.load();
            N = height(D.items);
            app = openApp(tc);
            verifyNote(tc, app, 'tr');                                      % (a) no engine chosen
            html = feaDetailHtml(app);
            showFeaItem(app, 1);                                            % nothing to show
            tc.verifyEqual(feaDetailHtml(app), html);
            applyLibrary(app, 'study_t700');                                % (b) the study, then custom
            tc.assertEqual(feaNodeCount(app), N + 1);
            applyLibrary(app, 'custom');
            verifyNote(tc, app, 'tr');
            applyLibrary(app, 'study_t700');                                % (c) "Kendi motorum" in the list
            tc.assertEqual(feaNodeCount(app), N + 1);
            choose(app.Fields.engine_id, 'custom');
            verifyNote(tc, app, 'tr');
            applyLibrary(app, 'study_t700');                                % (d) the empty choice in the list
            tc.assertEqual(feaNodeCount(app), N + 1);
            choose(app.Fields.engine_id, '');
            verifyNote(tc, app, 'tr');
            setLanguage(app, 'en');
            verifyNote(tc, app, 'en');
        end

        function testFeaErrorsStayInTheTab(tc)
            D = gbd.fea.load();
            N = height(D.items);
            head = @(lang) extractBefore(gbd.ui.str('ui_fea_error', lang), '%s');
            % (a) a set that cannot be loaded: the window opens, the page says why, in red
            app = openApp(tc, 'FeaFolder', brokenCopy(tc, 'items.csv', 'FE-02;2;', 'FE-01;2;'));
            applyLibrary(app, 'study_t700');
            tc.verifyEqual(feaNodeCount(app), 0);
            html = feaDetailHtml(app);
            tc.verifySubstring(textOf(html), head('tr'));
            tc.verifySubstring(textOf(html), 'FE-01');                      % the id of the error
            tc.verifySubstring(html, '#b42318');                            % the red of the app
            g = app.FeaTree.Parent;
            tc.verifyEqual(g.RowHeight{1}, 'fit');
            tc.verifyEqual(g.ColumnWidth{1}, 0);
            setLanguage(app, 'en');
            tc.verifySubstring(textOf(feaDetailHtml(app)), head('en'));
            % (b) a figure that fails its check before drawing: the other items show
            copy = withoutRow(tc, 'case_modes.csv', @(v) v(1) >= 2733 && v(1) <= 3749);
            app = openApp(tc, 'FeaFolder', copy);
            applyLibrary(app, 'study_t700');
            tc.verifyEqual(feaNodeCount(app), N + 1);
            tc.verifySubstring(textOf(feaDetailHtml(app)), ['FE-01 · ' char(D.items.title_tr(1))]);
            showFeaItem(app, 7);                                            % FE-06
            tc.verifySubstring(textOf(feaDetailHtml(app)), head('tr'));
            tc.verifySubstring(textOf(feaDetailHtml(app)), 'FE-06');
            showFeaItem(app, 1);
            tc.verifySubstring(textOf(feaDetailHtml(app)), ['FE-01 · ' char(D.items.title_tr(1))]);
        end

        function testChoiceDuringDrawingKeepsItsItem(tc)
            % an item chosen while the figure of another is being drawn (a click handled
            % during the drawing) keeps its node and its detail: the first call, which
            % ends later, does not write over them
            app = openApp(tc);
            applyLibrary(app, 'study_t700');
            D = gbd.fea.load();
            seen = containers.Map({'inner'}, {0});
            listener = addlistener(groot, 'ObjectChildAdded', @(~, ~) chooseOnce(app, seen));
            tc.addTeardown(@() delete(listener));
            showFeaItem(app, 7);                    % FE-06, drawn: its figure is made meanwhile
            delete(listener);
            tc.assertEqual(seen('inner'), 1, 'no item was chosen during the drawing');
            tc.verifyEqual(app.FeaTree.SelectedNodes.NodeData, 1);
            tc.verifySubstring(textOf(feaDetailHtml(app)), ['FE-01 · ' char(D.items.title_tr(1))]);
            tc.verifyFalse(contains(textOf(feaDetailHtml(app)), 'FE-06 · '));
            showFeaItem(app, 7);                    % chosen again, it shows (drawn once, kept)
            tc.verifySubstring(textOf(feaDetailHtml(app)), ['FE-06 · ' char(D.items.title_tr(7))]);
        end
    end
end

function chooseOnce(app, seen)
% Chooses FEA item 1 the first time a figure is made, as a click handled during a drawing.
if seen('inner') == 0
    seen('inner') = 1; %#ok<NASGU> a handle: the test reads it
    showFeaItem(app, 1);
end
end

% ---------------------------------------------------------------- the set and its copies

function root = repoRoot()
root = fileparts(fileparts(mfilename('fullpath')));
end

function folder = setFolder()
folder = fullfile(repoRoot(), 'data', 'fea_t700');
end

function rows = payloadTable(folder)
% The table "Uygulamaya kopyalanan dosyalar" of the set's KAYNAK.md: per file its path
% and its MD5 ('' where the table has none, the note itself).
lines = splitlines(readUtf8(fullfile(folder, 'KAYNAK.md')));
k = find(startsWith(lines, '## Uygulamaya kopyalanan dosyalar'), 1);
k = k + find(startsWith(lines(k + 1:end), '|'), 1);
rows = cell(0, 2);
while k <= numel(lines) && startsWith(lines{k}, '|')
    t = regexp(lines{k}, '^\| `([^`]+)` \| .* \| (`[0-9a-f]{32}`|–) \|$', 'tokens', 'once');
    if ~isempty(t)                                          % not the head or the rule
        rows(end + 1, :) = {t{1}, erase(t{2}, {'`', '–'})}; %#ok<AGROW>
    end
    k = k + 1;
end
end

function names = filesUnder(folder)
% Every file under folder, in its subfolders too, as a path relative to it with '/'.
f = dir(fullfile(folder, '**', '*'));
f = f(~[f.isdir]);
names = strrep(strrep(fullfile({f.folder}, {f.name}), [folder filesep], ''), '\', '/')';
end

function folder = setCopy(tc)
% A copy of the set in a temporary folder, removed after the test.
folder = fullfile(newFolder(tc), 'fea_t700');
copyfile(setFolder(), folder);
end

function folder = brokenCopy(tc, name, from, to)
% A copy of the set in which file name holds to where the set has from (once).
folder = setCopy(tc);
file = fullfile(folder, name);
text = readUtf8(file);
tc.assertEqual(count(text, from), 1, from);
writeBytes(file, unicode2native(strrep(text, from, to), 'UTF-8'));
end

function folder = withoutRow(tc, name, isRow)
% A copy of the set without the first data row of data/step36/<name> whose numbers v
% make isRow(v) true. The row is dropped as text: the file's bytes are read, that line
% is left out and the other bytes are written back as they were.
folder = setCopy(tc);
file = fullfile(folder, 'data', 'step36', name);
lines = regexp(char(bytesOf(file).'), '[^\n]*\n|[^\n]+$', 'match');   % each line with its end
k = find(cellfun(@(l) isRow(str2double(strsplit(strtrim(l), ','))), lines(2:end)), 1) + 1;
tc.assertNotEmpty(k, name);
lines(k) = [];
writeBytes(file, uint8([lines{:}]));
end

% ---------------------------------------------------------------- checks

function verifyDataError(tc, f, id)
% f raises gbd:fea:data, with id in its message.
try
    f();
    tc.verifyFail(['no gbd:fea:data error for ' id]);
catch err
    tc.verifyEqual(err.identifier, 'gbd:fea:data', err.message);
    tc.verifySubstring(err.message, id);
end
end

function verifyIntro(tc, app, lang)
% The three paragraphs above the cards, in the language: what is shown and that it is not
% the app's design, how to read the page and where the user's own design is analysed, how
% long the runs take. The commit of the set, 0c5336e, the steps and the run times stand in
% the set's note (KAYNAK.md), not on the page.
lines = cellstr(app.FeaIntro.Text);
tc.assertNumElements(lines, 3, 'the frame, the source and the reproduction');
intro = strjoin(lines, newline);
for id = {'ui_fea_frame', 'ui_fea_source', 'ui_fea_repro'}
    tc.verifySubstring(intro, gbd.ui.str(id{1}, lang), id{1});
end
tc.verifyEmpty(regexp(intro, '0c5336e|4d723c5|commit', 'once'), [lang ': no commit on the page']);
advanced = gbd.ui.str('group_advanced', lang);
tc.verifySubstring(lines{2}, advanced, [lang ': the pages that analyse the design of the user']);
tc.verifySubstring(lines{3}, '140');                        % 25 + 20 + 25 + 70 min
note = readUtf8(fullfile(setFolder(), 'KAYNAK.md'));
part = struct('tr', {{'(adım 1.3, 2.1, 2.4, 2.5, 2.8, 3.1, 3.5, 3.6, 3.9)', ...
        'adım 2.8 (ve onun doğrulama koşusu), 3.5 ve 3.6 betiklerinin', 'yaklaşık 25 + 20, 25 ve 70 dk'}}, ...
    'en', {{'(step 1.3, 2.1, 2.4, 2.5, 2.8, 3.1, 3.5, 3.6, 3.9)', ...
        'step 2.8 (and its verification run), 3.5 and 3.6 scripts', 'about 25 + 20, 25 and 70 min'}});
for j = 1:3
    tc.verifySubstring(note, part.(lang){j}, [lang ': ' part.(lang){j}]);
end
end

function verifyNote(tc, app, lang)
% The page of an engine other than the T700 study: no nodes, the sentences above and the
% tree hidden, the note in the detail, which names the engine to choose to see the results.
tc.verifyEqual(feaNodeCount(app), 0);
g = app.FeaTree.Parent;
tc.verifyEqual(g.RowHeight{1}, 0);
tc.verifyEqual(g.ColumnWidth{1}, 0);
E = gbd.lib.engines();
name = char(E.(['name_' lang])(E.id == "study_t700"));
tc.verifySubstring(textOf(feaDetailHtml(app)), sprintf(gbd.ui.str('ui_fea_other', lang), name));
tc.verifySubstring(textOf(feaDetailHtml(app)), name);
end

function E = cardBlocks()
% The value and analytic blocks of each card, in the order of the set: id, value TR and
% EN, analytic TR and EN ('' where the card shows the method alone).
E = {
    'FE-01', '3,154 | 3,187', '3.154 | 3.187', ...
             '3,153 | 3,177', '3.153 | 3.177'
    'FE-02', '4.818,7 [Hz]', '4,818.7 [Hz]', '4.795,6 [Hz]', '4,795.6 [Hz]'
    'FE-03', ['252,13 / 712,22 / 1.363,13 [Hz] | 239,36 / 693,15 / 1.340,75 [Hz] | ' ...
              '913,0 / 974,1 / 1.664,3 / 1.720,4 [Hz]'], ...
             ['252.13 / 712.22 / 1,363.13 [Hz] | 239.36 / 693.15 / 1,340.75 [Hz] | ' ...
              '913.0 / 974.1 / 1,664.3 / 1,720.4 [Hz]'], ...
             '252,32 / 713,67 / 1.368,40 [Hz] | 239,69 / 695,11 / 1.347,13 [Hz] | —', ...
             '252.32 / 713.67 / 1,368.40 [Hz] | 239.69 / 695.11 / 1,347.13 [Hz] | —'
    'FE-04', '3,26×10⁷ [N/m] | 9,47×10⁷ / 6,56×10⁷ [N/m] | 9,65×10⁷ / 6,69×10⁷ [N/m]', ...
             '3.26×10⁷ [N/m] | 9.47×10⁷ / 6.56×10⁷ [N/m] | 9.65×10⁷ / 6.69×10⁷ [N/m]', '', ''
    'FE-11', '42,2 / 67,3 [MPa] | 4,55 / 2,85', '42.2 / 67.3 [MPa] | 4.55 / 2.85', ...
             '24,5 [MPa] | —', '24.5 [MPa] | —'
    'FE-12', '157,3 / 174,8 [MPa] | 1,22 / 1,10', '157.3 / 174.8 [MPa] | 1.22 / 1.10', ...
             '122,8 [MPa] | 1,56', '122.8 [MPa] | 1.56'
    'FE-06', '9 / 25 / 46 | 1.802 / 1.891 / 5.556 / 5.582 / 8.370 [Hz]', ...
             '9 / 25 / 46 | 1,802 / 1,891 / 5,556 / 5,582 / 8,370 [Hz]', '', ''
    'FE-08', '25,78 [µm] | 0,0371 [°]', '25.78 [µm] | 0.0371 [°]', '13,13 [µm] | —', '13.13 [µm] | —'
    'FE-09', '252,8 [MPa]', '252.8 [MPa]', '234,2 [MPa]', '234.2 [MPa]'
    'FE-10', '8 / 13', '8 / 13', '', ''};
end

% ---------------------------------------------------------------- text and bytes
% textOf, the text of an HTML part, is a shared helper of the tests (tests/textOf.m).

function s = blockOf(html, tag, id)
% The inner HTML of the element <tag id="id">.
t = regexp(html, sprintf('<%s id="%s">(.*?)</%s>', tag, id, tag), 'tokens', 'once');
s = '';
if ~isempty(t)
    s = t{1};
end
end

function b = pngChunksButPixels(file)
% The type and data bytes of every chunk of a PNG but IDAT.
bytes = bytesOf(file).';
b = uint8([]);
k = 9;                                                      % after the signature
while k + 7 <= numel(bytes)
    n = double(bytes(k:k + 3)) * [2^24; 2^16; 2^8; 1];
    if ~strcmp(char(bytes(k + 4:k + 7)), 'IDAT')
        b = [b, bytes(k + 4:k + 7 + n)]; %#ok<AGROW>
    end
    k = k + 12 + n;
end
end

function h = md5Of(file)
% The MD5 of a file's bytes in lower-case hex (MATLAB has none of its own).
md = java.security.MessageDigest.getInstance('MD5');
md.update(typecast(bytesOf(file), 'int8'));
h = lower(reshape(dec2hex(typecast(md.digest(), 'uint8'), 2).', 1, []));
end

function b = bytesOf(file)
fid = fopen(file, 'r');
c = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8');
end

function writeBytes(file, b)
fid = fopen(file, 'w');
c = onCleanup(@() fclose(fid));
fwrite(fid, b, 'uint8');
end

function txt = readUtf8(file)
% A text file as UTF-8, independent of the Windows locale.
txt = native2unicode(bytesOf(file).', 'UTF-8');
end

% ---------------------------------------------------------------- the app

function app = openApp(tc, varargin)
% A new app window, hidden, closed after the test.
app = GearboxDesigner('Visible', 'off', varargin{:});
tc.addTeardown(@delete, app);
end

function choose(h, value)
% Chooses value in the drop-down h, as a user does (its callback).
h.Value = value;
h.ValueChangedFcn(h, struct('Value', value));
end

function folder = newFolder(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end
