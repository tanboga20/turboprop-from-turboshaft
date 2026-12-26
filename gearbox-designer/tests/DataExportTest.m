classdef DataExportTest < matlab.unittest.TestCase
%DATAEXPORTTEST The numbers behind results and drawings in Excel and CSV.
%   Data sets (gbd.report.dataset, validateDataset) written by gbd.report.writeData and
%   read back by gbd.report.readData: the contents sheet with every sheet, the title, note
%   and units on each, the same numbers and texts in both languages and in both formats;
%   the curves, bars, names and limit lines of a drawing read from the picture
%   (gbd.report.drawnData); a long table thinned in Excel, its peaks kept, whole in its
%   CSV; sheet names; unknown and infinite values; a mesh written only when asked for. Then
%   every calculator of the catalog: its inputs, results, checks and drawings as data sets
%   (gbd.report.calcDatasets), those drawn the numbers the picture shows. The workbook
%   writer (gbd.io.writeXlsx): sheets, texts with signs of XML, a whole or no file.

    methods (Test)

        % ---- the workbook and the files
        function testContentsSheetListsEverySheet(tc)
            folder = newFolder(tc);
            D = [small('a', {'Kuvvetler', 'Forces'}), small('b', {'Momentler', 'Moments'})];
            [D.tool_tr] = deal('Mil');
            [D.tool_en] = deal('Shaft');
            r = gbd.report.writeData(folder, D, 'tr');
            tc.verifyEqual(r.file, fullfile(folder, 'Veriler.xlsx'));
            tc.verifyEqual(cellstr(sheetnames(r.file)).', {'İçindekiler', 'Kuvvetler', 'Momentler'});
            C = readcell(r.file, 'Sheet', 1, 'UseExcel', false);
            tc.verifyEqual(C(5:6, 1), {1; 2});
            tc.verifyEqual(C(5:6, 2), {'Kuvvetler'; 'Momentler'});
            tc.verifyEqual(C{5, 4}, D(1).note_tr);
            tc.verifyEqual(C{5, 5}, height(D(1).T));
            tc.verifyEqual(C{5, 6}, gbd.ui.str('dataset_origin_computed', 'tr'));
            tc.verifyEqual(C{5, 7}, 'Mil');
            C = readcell(r.file, 'Sheet', 2, 'UseExcel', false);
            tc.verifyEqual(C{1, 1}, 'Mil: Kuvvetler');
            C = readcell(r.file, 'Sheet', 1, 'UseExcel', false);
            tc.verifyEqual(C{6, 8}, '02-Momentler.csv');
            % the CSV folder: the contents and a file per data set
            list = dir(fullfile(folder, 'CSV', '*.csv'));
            tc.verifyEqual(sort({list.name}), {'00-İçindekiler.csv', '01-Kuvvetler.csv', '02-Momentler.csv'});
            tc.verifyEmpty(r.others);
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            % data sets of two calculations: the calculation is in the names
            D(2).tool_tr = 'Cıvata';
            r = gbd.report.writeData(newFolder(tc), D, 'tr');
            tc.verifyEqual({r.items.sheet}, {'Kuvvetler, Mil', 'Momentler, Cıvata'});
            tc.verifyEqual({r.items.csv}, {'01-Mil, Kuvvetler.csv', '02-Cıvata, Momentler.csv'});
            [~, diff] = gbd.report.readData(r.file, 'tr', D);
            tc.verifyEmpty(diff);
            % a file of an earlier export stays and is named
            r = gbd.report.writeData(folder, D(1), 'tr', 'Name', 'iki', 'Excel', false);
            tc.verifyEqual(r.others, {'02-Momentler.csv'});
            tc.verifyEqual(r.file, '');
            tc.verifyFalse(isfile(fullfile(folder, 'iki.xlsx')));
        end

        function testUnitsAndNotesOnEverySheet(tc)
            folder = newFolder(tc);
            D = [small('a', {'Kuvvetler', 'Forces'}), small('b', {'Momentler', 'Moments'})];
            r = gbd.report.writeData(folder, D, 'en');
            for k = 1:2
                C = readcell(r.file, 'Sheet', k + 1, 'UseExcel', false);
                tc.verifyEqual(C{1, 1}, D(k).title_en);
                tc.verifyEqual(C{2, 1}, D(k).note_en);
                tc.verifyEqual(C(3, :), {'Distance', 'Force', 'Place'});
                tc.verifyEqual(C(4, 1:2), {'mm', 'N'});
                tc.verifyTrue(isnumeric(C{5, 2}));
            end
            text = splitlines(string(native2unicode(readBytes(fullfile(r.folder, '01-Forces.csv')), 'UTF-8')));
            tc.verifyEqual(text(4), "mm;N;");
        end

        function testReadsBackExactly(tc)
            stream = RandStream('mt19937ar', 'Seed', 0);
            x = [0; -1; 1 / 3; pi * 1e-9; 1e12 / 7; 10 .^ (12 * rand(stream, 40, 1) - 6)];
            T = table(x, (1:numel(x)).', repmat({{'yazı; "tırnak"', 'text & <sign>'}}, numel(x), 1), repmat({'8.8'}, numel(x), 1));
            D = [small('a', {'Kuvvetler', 'Forces'}), gbd.report.dataset('b', {'Sayılar: deneme', 'Numbers: trial'}, ...
                {'Deneme; sayıları.', 'Trial numbers.'}, T, 'Labels', {{'Değer', 'Value'}, {'Sıra', 'Order'}, ...
                {'Yazı', 'Text'}, {'Sınıf', 'Class'}}, 'Units', {'m/s', '', '', ''})];
            for lang = {'tr', 'en'}
                folder = newFolder(tc);
                r = gbd.report.writeData(folder, D, lang{1});
                for from = {r.file, r.folder}
                    [E, diff] = gbd.report.readData(from{1}, lang{1}, D);
                    tc.verifyEmpty(diff, [lang{1} ' ' from{1}]);
                    tc.verifyEqual(E(2).T.(1), x, 'RelTol', 1e-14);
                    tc.verifyEqual({E.title_tr}, {D.(['title_' lang{1}])});
                end
            end
            % the decimal comma of a Turkish spreadsheet
            text = native2unicode(readBytes(fullfile(r.folder, '02-Numbers trial.csv')), 'UTF-8');
            tc.verifySubstring(text, '0.333333333333333');
            r = gbd.report.writeData(newFolder(tc), D, 'tr', 'Excel', false);
            text = native2unicode(readBytes(fullfile(r.folder, '02-Sayılar deneme.csv')), 'UTF-8');
            tc.verifySubstring(text, '0,333333333333333;3;"yazı; ""tırnak""";8.8');
            % a cell that is not the same is named by its table, column and row
            D(1).T.y(2) = D(1).T.y(2) * (1 + 1e-9);
            [~, diff] = gbd.report.readData(r.folder, 'tr', D);
            tc.assertNumElements(diff, 1);
            tc.verifyEqual({diff.title, diff.column, diff.row}, {'Kuvvetler', 'Kuvvet', 2});
            tc.verifyError(@() gbd.report.readData(fullfile(folder, 'none.xlsx'), 'tr'), 'gbd:report:read');
        end

        function testLongSeriesIsThinnedInExcelOnly(tc)
            folder = newFolder(tc);
            t = (0:0.001:3).';
            y = sin(20 * t);
            y(1235) = 40;                               % one peak between two kept rows
            D = gbd.report.dataset('torque', {'Tork', 'Torque'}, {'Zamana göre tork.', 'Torque over time.'}, ...
                table(t, y), 'Labels', {{'Zaman', 'Time'}, {'Tork', 'Torque'}}, 'Units', {'s', 'N·m'});
            r = gbd.report.writeData(folder, D, 'tr', 'MaxRows', 500);
            E = gbd.report.readData(r.file, 'tr');
            tc.verifyLessThanOrEqual(height(E.T), 500);
            tc.verifyGreaterThan(height(E.T), 300);
            tc.verifyEqual(E.T.(1)([1 end]), [0; 3]);
            tc.verifyEqual(max(E.T.(2)), 40);
            tc.verifySubstring(E.note_tr, '3.001');
            tc.verifySubstring(E.note_tr, '01-Tork.csv');
            tc.verifyEqual(r.items.shown, height(E.T));
            E = gbd.report.readData(r.folder, 'tr');
            tc.verifyEqual(E.T.(2), y, 'AbsTol', 1e-14);
            tc.verifyEqual(E.note_tr, 'Zamana göre tork.');
            [~, diff] = gbd.report.readData(r.file, 'tr', D, 'MaxRows', 500);
            tc.verifyEmpty(diff);
        end

        function testNoTwoSheetsOfOneName(tc)
            folder = newFolder(tc);
            long = 'Planet dişlisinin diş dibindeki gerilme';
            titles = {long, [long ' 2'], upper(long), 'a/b: [c]*?', 'İçindekiler', 'History'};
            D = [];
            for k = 1:numel(titles)
                D = [D, small(sprintf('d%d', k), titles([k k]))]; %#ok<AGROW>
            end
            r = gbd.report.writeData(folder, D, 'tr');
            names = cellstr(sheetnames(r.file));
            tc.verifyNumElements(unique(lower(names)), numel(titles) + 1);
            tc.verifyLessThanOrEqual(cellfun(@numel, names), 31);
            tc.verifyEqual(names{5}, 'ab c');
            tc.verifyEqual(names{7}, 'History (2)');
            % the full titles stand in the contents
            C = readcell(r.file, 'Sheet', 1, 'UseExcel', false);
            tc.verifyEqual(C(5:10, 3), titles.');
            tc.verifyNumElements(unique({r.items.csv}), numel(titles));
        end

        function testInfiniteAndMissingValues(tc)
            folder = newFolder(tc);
            T = table([1.5; Inf; NaN; -Inf], [NaN; NaN; NaN; NaN], {'a'; ''; 'b'; 'c'});
            D = gbd.report.dataset('life', {'Ömür', 'Life'}, {'Ömürler.', 'Lives.'}, T, 'Labels', ...
                {{'Ömür', 'Life'}, {'Boş', 'Empty'}, {'Ad', 'Name'}}, 'Units', {'h', '', ''}, 'Cause', 'zero_load');
            for lang = {'tr', 'en'}
                r = gbd.report.writeData(folder, D, lang{1});
                C = readcell(r.file, 'Sheet', 2, 'UseExcel', false);
                tc.verifyEqual(C{5, 1}, 1.5);
                tc.verifyEqual(C{6, 1}, gbd.ui.valueText(Inf, lang{1}, 'Cause', 'zero_load'));
                tc.verifyTrue(ismissing(C{7, 1}));
                for from = {r.file, fullfile(r.folder, r.items.csv)}
                    [E, diff] = gbd.report.readData(from{1}, lang{1}, D);
                    tc.verifyEmpty(diff, from{1});
                    tc.verifyEqual(E.T.(1), T.(1));
                end
            end
        end

        function testMeshOnlyWhenAsked(tc)
            folder = newFolder(tc);
            mesh = small('mesh', {'Ağ', 'Mesh'});
            mesh.full = true;
            D = [small('a', {'Gerilme', 'Stress'}), mesh];
            r = gbd.report.writeData(folder, D, 'tr');
            tc.verifyEqual([r.items.written], [true, false]);
            tc.verifyEqual(cellstr(sheetnames(r.file)).', {'İçindekiler', 'Gerilme'});
            tc.verifyFalse(isfile(fullfile(r.folder, '02-Ağ.csv')));
            C = readcell(r.file, 'Sheet', 1, 'UseExcel', false);
            tc.verifyEqual(C{6, 8}, gbd.ui.str('dataset_not_written', 'tr'));
            [~, diff] = gbd.report.readData(r.file, 'tr', D);
            tc.verifyEmpty(diff);
            r = gbd.report.writeData(folder, D, 'tr', 'Full', true);
            tc.verifyTrue(isfile(fullfile(r.folder, '02-Ağ.csv')));
            tc.verifyEqual(cellstr(sheetnames(r.file)).', {'İçindekiler', 'Gerilme'});
            [~, diff] = gbd.report.readData(r.folder, 'tr', D);
            tc.verifyEmpty(diff);
        end

        function testBadDataSetIsRefused(tc)
            d = small('a', {'Kuvvetler', 'Forces'});
            tc.verifyWarningFree(@() gbd.report.validateDataset(d));
            for f = {'title_tr', 'note_en'}
                e = d;
                e.(f{1}) = '';
                tc.verifyError(@() gbd.report.validateDataset(e), 'gbd:report:dataset');
            end
            e = d;
            e.origin = 'guess';
            tc.verifyError(@() gbd.report.validateDataset(e), 'gbd:report:dataset');
            tc.verifyError(@() gbd.report.validateDataset([d, d]), 'gbd:report:dataset');
            e = d;
            e.T.Properties.CustomProperties.label_tr = {'F_t', 'b', 'c'};
            tc.verifyError(@() gbd.report.validateDataset(e), 'gbd:report:dataset');
            tc.verifyError(@() gbd.report.writeData(newFolder(tc), e, 'tr'), 'gbd:report:dataset');
        end

        % ---- drawings
        function testDrawnCurveIsReadFromThePicture(tc)
            x = linspace(0, 200, 81).';
            D = gbd.report.drawnData(@(ax, lang) twoCurves(ax, lang, x), 'tr', 'Id', 'bend');
            tc.assertNumElements(D, 1);
            gbd.report.validateDataset(D);
            tc.verifyEqual(D.title_tr, 'Sehim ve moment');
            tc.verifyEqual(D.title_en, 'Deflection and moment');
            tc.verifyEqual(D.origin, 'drawn');
            tc.verifyEqual(D.T.x, x);
            tc.verifyEqual(D.T.y1, sin(x / 50));
            tc.verifyEqual(D.T.y2, cos(x / 50));
            P = D.T.Properties;
            tc.verifyEqual(P.VariableUnits, {'mm', 'N·m', 'N·m'});
            tc.verifyEqual(P.CustomProperties.label_tr, {'Uzaklık x', 'Moment Malt: eğilme', 'Moment Malt: burulma'});
            tc.verifyEqual(P.CustomProperties.label_en, {'Distance x', 'Moment Malt: bending', 'Moment Malt: torsion'});
        end

        function testCurvesOfDifferentLength(tc)
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            ax = axes(fig);
            plot(ax, 1:5, (1:5).^2, 'DisplayName', 'ölçü');
            hold(ax, 'on');
            plot(ax, [2 3], [7 NaN], 'o', 'DisplayName', 'nokta');
            plot(ax, NaN, NaN, 'DisplayName', 'boş');
            yline(ax, 20, 'Label', 'en çok');
            xline(ax, 4);
            fill(ax, [1 2 2], [1 1 2], 'r');
            xlabel(ax, 'Tork (N·m)');
            ylabel(ax, '\sigma_{H} [MPa]');
            D = gbd.report.drawnData(fig, 'tr', 'Title', {'Eğri', 'Curve'});
            gbd.report.validateDataset(D);
            names = cellfun(@(c) c{1}, D.T.curve, 'UniformOutput', false);
            area = sprintf(gbd.ui.str('dataset_area', 'tr'), 5);   % the fifth curve
            tc.verifyEqual(unique(names, 'stable').', {'ölçü', 'nokta', 'en çok', gbd.ui.str('dataset_limit', 'tr'), area});
            tc.verifyEqual(D.T.x(1:6), [1:5, 2].');
            tc.verifyEqual(D.T.y1(1:6), [1 4 9 16 25 7].');
            tc.verifyEqual([D.T.x(7), D.T.y1(7)], [NaN, 20]);
            tc.verifyEqual([D.T.x(8), D.T.y1(8)], [4, NaN]);
            tc.verifyEqual(D.T.Properties.VariableUnits, {'', 'N·m', 'MPa'});
            tc.verifyEqual(D.T.Properties.CustomProperties.label_tr{3}, 'σH');
            tc.verifyEqual([D.T.x(9:11), D.T.y1(9:11)], [1 1; 2 1; 2 2], 'the corners of the filled shape');
            tc.verifyFalse(contains(D.note_tr, gbd.ui.str('dataset_drawn_filled', 'tr')));
            rectangle(ax, 'Position', [1 1 1 1]);
            D = gbd.report.drawnData(fig, 'tr', 'Title', {'Eğri', 'Curve'});
            tc.verifySubstring(D.note_tr, gbd.ui.str('dataset_drawn_filled', 'tr'));
        end

        function testBarsKeepTheirNames(tc)
            D = gbd.report.drawnData(@bars, 'en');
            gbd.report.validateDataset(D);
            tc.verifyEqual(D.T.x{2}, {'akma', 'yield'});
            tc.verifyEqual(D.T.Properties.CustomProperties.label_en, {'Name', 'F'});
            tc.verifyEqual(D.T.y1, [10; 20; 30]);
            % bars lying down: the names are on the y axis
            D = gbd.report.drawnData(@lyingBars, 'en');
            names = cellfun(@(c) c{1}, D.T{:, end}, 'UniformOutput', false);
            tc.verifyEqual(names, {'Mil'; 'Dişli'});
            tc.verifyEqual(D.T.x, [3; 4]);
        end

        function testTwoAxesAndTwoSides(tc)
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            ax = subplot(2, 1, 1, 'Parent', fig);
            yyaxis(ax, 'left');
            plot(ax, 1:3, [1 2 3]);
            ylabel(ax, 'Sehim [mm]');
            yyaxis(ax, 'right');
            plot(ax, 1:3, [10 20 30]);
            ylabel(ax, 'Moment [N·m]');
            title(ax, 'Üst');
            ax2 = subplot(2, 1, 2, 'Parent', fig);
            surf(ax2, [0 1], [0 1 2], [1 2; 3 4; 5 6]);
            title(ax2, 'Alt');
            D = gbd.report.drawnData(fig, 'tr', 'Id', 'both');
            gbd.report.validateDataset(D);
            tc.assertNumElements(D, 2);
            tc.verifyEqual({D.title_tr}, {'Üst', 'Alt'});
            tc.verifyEqual(D(1).T.y1, [1 2 3 NaN NaN NaN].');
            tc.verifyEqual(D(1).T.y2, [NaN NaN NaN 10 20 30].');
            tc.verifyEqual(D(1).T.Properties.VariableUnits, {'', '', 'mm', 'N·m'});
            tc.verifyEqual(sortrows([D(2).T.x, D(2).T.y1, D(2).T.z]), [0 0 1; 0 1 3; 0 2 5; 1 0 2; 1 1 4; 1 2 6]);
            tc.verifyEqual(ax.YAxisLocation, 'right', 'the drawing is left as it was');
            tc.verifyEmpty(gbd.report.drawnData(figureWithoutNumbers(tc), 'tr'));
        end

        % ---- the calculators
        function testEveryCalculatorGivesItsNumbers(tc)
            folder = newFolder(tc);
            all = [];
            for e = gbd.tools.catalog()
                if isempty(e.calc)
                    continue
                end
                S = e.calc();
                in = gbd.calc.defaults(S);
                out = e.compute(in);
                D = gbd.report.calcDatasets(e, S, in, out);
                try
                    gbd.report.validateDataset(D);
                catch err
                    tc.verifyFail(sprintf('%s: %s', e.id, err.message));
                    continue
                end
                ids = {D.id};
                T = D(endsWith(ids, '_results')).T;
                tc.verifyEqual(T.(3), [out.rows.value].', e.id);
                % each drawing has its numbers: read from it, or given by the calculator
                own = nnz(~strcmp({D.origin}, 'drawn') & ~cellfun(@isempty, regexp(ids, '_data_', 'once')));
                tc.verifyGreaterThanOrEqual(nnz(strcmp({D.origin}, 'drawn')) + own, numel(out.figures), e.id);
                all = [all, D]; %#ok<AGROW>
            end
            clock = tic;
            r = gbd.report.writeData(folder, all, 'tr');
            seconds = toc(clock);
            fprintf('@@ %d sheets and as many CSV files in %.1f s\n', numel(all), seconds);
            tc.verifyLessThan(seconds, 600);        % only a runaway trips it
            [~, diff] = gbd.report.readData(r.folder, 'tr', all(~[all.full]));  % whole meshes only when asked for
            tc.verifyEmpty(diff, listOf(diff));
            some = all(1:min(12, end));                 % reading a sheet takes MATLAB a moment
            r = gbd.report.writeData(newFolder(tc), some, 'en', 'Csv', false);
            [~, diff] = gbd.report.readData(r.file, 'en', some);
            tc.verifyEmpty(diff);
        end

        % ---- the workbook writer
        function testWorkbookIsWholeOrNot(tc)
            folder = newFolder(tc);
            file = fullfile(folder, 'a.xlsx');
            s = struct('name', 'A & <b>', 'top', {{'x & <y> "z"'}}, 'styles', {{'title'}}, 'data', ...
                {{[1; NaN; 3], {'p'; 7; 'ğ'}}}, 'width', [10 10], 'freeze', 1, 'wrap', false, 'links', {{}});
            gbd.io.writeXlsx(file, s);
            C = readcell(file, 'UseExcel', false);
            tc.verifyEqual(C{1, 1}, 'x & <y> "z"');
            tc.verifyEqual(C([2 4], 1), {1; 3});
            tc.verifyTrue(ismissing(C{3, 1}));
            tc.verifyEqual(C(2:4, 2), {'p'; 7; 'ğ'});
            tc.verifyEqual(char(sheetnames(file)), 'A & <b>');
            before = readBytes(file);
            s.styles = {'none'};                        % fails before anything is written
            tc.verifyError(@() gbd.io.writeXlsx(file, s), ?MException);
            tc.verifyEqual(readBytes(file), before);
            tc.verifyError(@() gbd.io.writeXlsx(fullfile(folder, 'no', 'a.xlsx'), setfield(s, 'styles', {'title'})), ...
                'gbd:io:write');
        end
    end
end

% ---------------------------------------------------------------- helpers

function d = small(id, title)
T = table([0; 10; 20], [100; 250.5; -3], {{'sol', 'left'}; {'orta', 'middle'}; {'sağ', 'right'}}, ...
    'VariableNames', {'x', 'y', 'at'});
d = gbd.report.dataset(id, title, {'Mil boyunca kuvvet.', 'The force along the shaft.'}, T, 'Labels', ...
    {{'Uzaklık', 'Distance'}, {'Kuvvet', 'Force'}, {'Yer', 'Place'}}, 'Units', {'mm', 'N', ''});
end

function title = twoCurves(ax, lang, x)
words = {'Sehim ve moment', 'Uzaklık x [mm]', 'Moment M_{alt} [N·m]', 'eğilme', 'burulma'};
if strcmp(lang, 'en')
    words = {'Deflection and moment', 'Distance x [mm]', 'Moment M_{alt} [N·m]', 'bending', 'torsion'};
end
plot(ax, x, sin(x / 50), 'DisplayName', words{4});
hold(ax, 'on');
plot(ax, x, cos(x / 50), '--', 'DisplayName', words{5});
xlabel(ax, words{2});
ylabel(ax, words{3});
title = words{1};
end

function title = bars(ax, lang)
bar(ax, [10 20 30]);
names = {'ön yük', 'akma', 'sınır'};
if strcmp(lang, 'en')
    names = {'preload', 'yield', 'limit'};
end
set(ax, 'XTick', 1:3, 'XTickLabel', names);
ylabel(ax, 'F [N]');
title = names{1};
end

function title = lyingBars(ax, ~)
barh(ax, [3 4]);
set(ax, 'YTick', 1:2, 'YTickLabel', {'Mil', 'Dişli'});
xlabel(ax, 'Kütle [kg]');
title = 'Kütle';
end

function fig = figureWithoutNumbers(tc)
fig = figure('Visible', 'off');
tc.addTeardown(@() close(fig));
text(axes(fig), 0.5, 0.5, 'x');
end

function folder = newFolder(tc)
folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
end

function b = readBytes(file)
fid = fopen(file, 'r');
c = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8').';
end

function t = listOf(diff)
% The first differences, a line each.
t = '';
for d = diff(1:min(end, 8))
    t = sprintf('%s%s\n', t, strtrim(formattedDisplayText(d)));
end
end
