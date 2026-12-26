classdef WorkbookTest < matlab.unittest.TestCase
%WORKBOOKTEST The Excel workbook (gbd.report.writeWorkbook) and its page
%   (gbd.tools.reports.ExcelPage with StubContext): the sheets in the language of the
%   interface, then one per calculator named after its title (without what no sheet
%   name may hold, a name taken numbered); the formulas of the trace sheet as plain
%   text, a few of them written out; the numbers of the study's result as number
%   cells (total mass, the module of the first stage) and one row per architecture of
%   the comparison; without a design the design sheets saying so and the calculator's
%   sheet whole; the page refusing a stale design or no result at all, and writing the
%   book into the output folder. The class setup runs the study once.

    properties
        Study       % gbd.run of the study case
    end

    methods (TestClassSetup)
        function runStudy(tc)
            tc.Study = designCase('M1');
        end
    end

    methods (Test)
        function testWorkbookSheetsInTheLanguage(tc)
            folder = newFolder(tc);
            calc = stubCalc();
            names = struct('tr', {{'Özet', 'Girdiler', 'Düzenler', 'Kademeler', 'Miller', 'Rulmanlar', ...
                'Kütle', 'Hesap adımları'}}, 'en', {{'Summary', 'Inputs', 'Arrangements', 'Stages', 'Shafts', ...
                'Bearings', 'Mass', 'Calculation steps'}});
            % formulas of the study's trace as the trace sheet writes them, plain text with
            % the subscripts run on as every text of the design sheets, written out here:
            % the signs, delimiters, set braces and Greek letters as characters, the
            % decimals of the language
            tip = @(d) ['Mtip = (√((π D nprop (ncr/100)/60)² + (Vcruise/3' d '6)²))/a ≤ Mtip,max, ' ...
                'Mtip,0 = (π D nprop/60)/a0 < 1, Mtip,0 ≤ Mtip,0,max, ' ...
                'nprop,max = (60√((Mtip,max a)² - (Vcruise/3' d '6)²))/(π D (ncr/100)), ' ...
                'imin = nout/(nprop,max)'];
            teeth = ['⌈u1,min z1⌉ ≤ z2 ≤ ⌊u1,max z1⌋, zr = zs + 2 zp, i = (z2/z1)(1 + zr/zs): ' ...
                '|i/itarget - 1| ≤ itol, gcd(z1, z2) = 1, (zs + zr)/N ∈ Z, ' ...
                '(zs + zp) sin(π/N) - (zp + 2) ≥ cmin'];
            stage1 = ['Ft1 = (2000 Tdesign)/d1, b1 = ⌈ψ1 d1⌉, ' ...
                'σH = ZH ZE Zε Zβ √(Ft1/(d1 b1) (z1 + z2)/z2 KA Kγ Kv KHβ KHα), ' ...
                'SH = min((σHlim ZNT ZLvR)/(ZB σH), (σHlim ZNT ZLvR)/(ZD σH)), ' ...
                'σF,k = Ft1/(b1 mn) YFS,k Yε Yβ KA Kγ Kv KFβ KHα, SF,k = (2 σFlim YNT YM)/(σF,k), k = 1, 2'];
            ranking = ['Dv = {k: vj,k ≤ vmax,j}, ' ...
                'De = {k ∈ Dv: a1,k ≥ offsetmin}, nkeep = |De|, mmin = mink ∈ De mk, ' ...
                'k^* = argmink ∈ W mdrawn,k'];
            formulas = struct('tr', {{'derived.tip', tip(','); 'teeth.rules', teeth; 'stage1', stage1; ...
                'select', ranking}}, 'en', {{'derived.tip', tip('.'); 'teeth.rules', teeth; ...
                'stage1', stage1; 'select', ranking}});
            for lang = {'tr', 'en'}
                file = fullfile(folder, ['book ' lang{1} '.xlsx']);
                tc.verifyEqual(gbd.report.writeWorkbook(file, tc.Study, calc, lang{1}), file);
                tc.verifyEqual(cellstr(sheetnames(file))', [names.(lang{1}), {calc.entry.(['title_' lang{1}])}]);
                % the summary of the run, line by line (readcell drops the indent)
                lines = splitlines(gbd.report.summaryText(tc.Study, lang{1}));
                S = readcell(file, 'Sheet', names.(lang{1}){1});
                tc.verifyEqual(S{1, 1}, lines{1});
                tc.verifySubstring(strjoin(S(cellfun(@ischar, S)), newline), strtrim(lines{end}));
                % the estimated installed mass after it, apart from the total mass
                M = gbd.report.massText(tc.Study, lang{1});
                text = strjoin(S(cellfun(@ischar, S)), newline);
                tc.verifySubstring(text, [M.row{1} ': ' M.row{2}]);
                account = splitlines([M.short newline M.note]);     % a line a cell
                for x = reshape(account(~cellfun(@isempty, account)), 1, [])
                    tc.verifySubstring(text, x{1});
                end
                tc.verifyEmpty(notationLeaks(text));
                % the trace: one row per entry after the column headings
                Z = readcell(file, 'Sheet', names.(lang{1}){8});
                tc.verifySize(Z, [numel(tc.Study.trace) + 1, 5]);
                e = tc.Study.trace(2);
                tc.verifyEqual(Z(3, 1:2), {2, e.(['title_' lang{1}])});
                tc.verifySubstring(Z{3, 4}, gbd.ui.prose(e.outputs.name{1}, 'plain'));
                F = formulas.(lang{1});
                for f = 1:size(F, 1)
                    k = find(strcmp({tc.Study.trace.id}, F{f, 1}));
                    tc.assertNumElements(k, 1, F{f, 1});
                    tc.verifyEqual(Z{k + 1, 3}, F{f, 2}, [lang{1} ' ' F{f, 1}]);
                end
            end
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            % a written workbook is replaced whole: no sheet of the earlier one stays
            file = fullfile(folder, 'book tr.xlsx');
            gbd.report.writeWorkbook(file, tc.Study, [], 'tr');
            tc.verifyEqual(cellstr(sheetnames(file))', names.tr);
        end

        function testSheetNamesOfTheTools(tc)
            % a title too long, characters no sheet name holds, the same title twice
            folder = newFolder(tc);
            calc = repmat(stubCalc(), 1, 3);
            calc(1).entry.title_tr = 'Cıvatalı bağlantı ve sıkma torku';
            calc(2).entry.title_tr = 'Mil: [taslak] *?/\ hesabı';
            calc(3).entry.title_tr = 'cıvatalı bağlantı ve sıkma torku';
            file = fullfile(folder, 'book.xlsx');
            gbd.report.writeWorkbook(file, [], calc, 'tr');
            names = cellstr(sheetnames(file))';
            tc.verifyEqual(names(9:11), {'Cıvatalı bağlantı ve sıkma tork', 'Mil taslak  hesabı', ...
                'cıvatalı bağlantı ve sıkma (2)'});
            % no apostrophe or space at either end; a word when nothing is left; History,
            % which Excel keeps for itself, numbered
            c = calc(1);
            titles = {''' Özel hesap ''', 'Özel hesap'; '[]:*?', gbd.ui.str('export_default_name', 'tr')
                'history', 'history (2)'};
            for k = 1:size(titles, 1)
                c.entry.title_tr = titles{k, 1};
                [~, name] = gbd.report.calcSheet(c.entry, c.spec, c.in, c.out, 'tr');
                tc.verifyEqual(name, titles{k, 2}, titles{k, 1});
            end
        end

        function testWorkbookNumbersMatchTheResult(tc)
            res = tc.Study;
            file = fullfile(newFolder(tc), 'book.xlsx');
            gbd.report.writeWorkbook(file, res, [], 'tr');
            % the total mass, a number cell
            M = readcell(file, 'Sheet', 'Kütle');
            k = rowOf(M, gbd.ui.prose('m_total', 'plain'));
            tc.assertGreaterThan(k, 0);
            tc.verifyClass(M{k, 2}, 'double');
            tc.verifyEqual(M{k, 2}, res.R.best.mass.total, 'AbsTol', 1e-9);      % the estimate of the step
            tc.verifyEqual(M(2:3, 1:2), {gbd.ui.str('sum_mass', 'tr'), gbd.arch.massOf(res.R.best); ...
                gbd.ui.str('mass_search', 'tr'), res.R.best.mass.total}, 'AbsTol', 1e-9);
            tc.verifyEqual(M{1, 1}, entryOf(res.trace, 'mass').title_tr);
            % one row per architecture of the comparison: the forced run of the study has
            % its own row only
            t = gbd.ui.architectureRows(res, 'tr');
            A = readcell(file, 'Sheet', 'Düzenler');
            tc.verifyEqual(height(t), 1);
            tc.verifyEqual(size(A, 1) - 1, height(t));
            tc.verifyEqual(A{1, 1}, gbd.ui.str('ui_arch_col_code', 'tr'));
            tc.verifyEqual(A{2, 1}, char(t.code(1)));
            tc.verifyEqual(A{2, 7}, gbd.ui.parseNum(t.mass(1), 'tr'));
            tc.verifyClass(A{2, 7}, 'double');
            tc.verifyEqual(A{1, 9}, gbd.ui.str('ui_arch_col_eta', 'tr'));
            tc.verifyEqual(A{2, 9}, gbd.ui.parseNum(t.eta(1), 'tr'));
            tc.verifyClass(A{2, 9}, 'double');
            % the stages: the module of the first stage, a number cell
            K = readcell(file, 'Sheet', 'Kademeler');
            stage1 = entryOf(res.trace, 'stage1');
            tc.verifyEqual(K{1, 1}, stage1.title_tr);
            k = rowOf(K, gbd.ui.prose('m_n', 'plain'));
            tc.assertGreaterThan(k, 0);
            tc.verifyEqual(K{k, 2}, stage1.outputs.value{strcmp(stage1.outputs.name, 'm_n')}, 'AbsTol', 1e-12);
            tc.verifyGreaterThan(rowOf(K, entryOf(res.trace, 'stage2').title_tr), k);
            % the shafts hold their critical speeds, the bearings their life
            tc.verifyGreaterThan(rowOf(readcell(file, 'Sheet', 'Miller'), entryOf(res.trace, 'layout.critical').title_tr), 0);
            B = readcell(file, 'Sheet', 'Rulmanlar');
            tc.verifyEqual(B{1, 1}, entryOf(res.trace, 'layout.bearings').title_tr);
            % the inputs: a number of the run as a number, with its source
            I = readcell(file, 'Sheet', 'Girdiler');
            defs = gbd.params.definitions();
            d = defs(strcmp({defs.id}, 'n_prop_rpm'));
            k = rowOf(I, d.label_tr);
            tc.assertGreaterThan(k, 0);
            tc.verifyEqual(I{k, 2}, res.params.n_prop_rpm);
            tc.verifyEqual(I{k, 3}, d.unit);
            tc.verifyEqual(I{1, 1}, gbd.ui.str('ui_step1', 'tr'));
        end

        function testWorkbookWithoutADesign(tc)
            calc = stubCalc();
            file = fullfile(newFolder(tc), 'book.xlsx');
            gbd.report.writeWorkbook(file, [], calc, 'tr');
            names = cellstr(sheetnames(file))';
            tc.verifyNumElements(names, 9);
            for k = 1:8
                tc.verifyEqual(readcell(file, 'Sheet', names{k}), {gbd.ui.str('export_wb_no_design', 'tr')}, names{k});
            end
            % the calculator's sheet whole: the cells of its calculation sheet
            C = gbd.report.calcSheet(calc.entry, calc.spec, calc.in, calc.out, 'tr');
            C(cellfun(@isempty, C)) = {missing};
            R = readcell(file, 'Sheet', names{9});
            tc.verifySize(R, size(C));
            tc.verifyTrue(isequaln(R, C));
        end

        function testProductionSheets(tc)
            % the routes, inspections and cost of the plan with the cells of prodSheets, a line
            % at the foot; none for a plan without parts
            Q = prodFixture();
            folder = newFolder(tc);
            for lang = {'tr', 'en'}
                L = lang{1};
                file = gbd.report.writeWorkbook(fullfile(folder, [L '.xlsx']), tc.Study, [], L, [], Q);
                names = cellstr(sheetnames(file))';
                X = gbd.report.prodSheets(Q, L);
                X = X([4 6 7]);
                tc.verifyEqual(names(9:end), {X.name});
                for x = X
                    R = readcell(file, 'Sheet', x.name);
                    tc.verifyEqual(R(1, :), x.cells(1, :));
                    tc.verifySize(R, [size(x.cells, 1) + 2, size(x.cells, 2)]);
                    k = cellfun(@isnumeric, x.cells) & ~cellfun(@isempty, x.cells);
                    A = R(1:end - 2, :);
                    tc.verifyEqual(cell2mat(A(k)), cell2mat(x.cells(k)), 'RelTol', 1e-12);
                    tc.verifyEqual(R{end, 1}, gbd.ui.str('export_wb_production_note', L));
                end
            end
            Q.items = Q.items([]);
            file = gbd.report.writeWorkbook(fullfile(folder, 'none.xlsx'), tc.Study, [], 'tr', [], Q);
            tc.verifyNumElements(sheetnames(file), 8);
        end

        function testExcelPageRefusesStaleAndWritesTheBook(tc)
            ctx = StubContext();
            folder = newFolder(tc);
            ctx.OutputFolder = folder;
            ctx.Result = tc.Study;
            ctx.Stale = true;
            P = openPage(tc, ctx, [stubcalc.entry(), gbd.tools.catalog()]);
            book = fullfile(folder, 'gearbox_workbook.xlsx');
            tc.verifyEqual(P.FolderField.Value, folder);
            tc.verifySubstring(strjoin(P.Contents.Text, ' '), gbd.ui.str('export_wb_design_stale', 'tr'));
            % a stale design: refused, the message says so on the page and on the shell's line
            tc.verifyEqual(exportWorkbook(P, folder), '');
            tc.verifyFalse(isfile(book));
            tc.verifyEqual(ctx.OutputMessage.tone, 'error');
            tc.verifyEqual(ctx.OutputMessage.text('tr'), gbd.ui.str('ui_out_need_fresh', 'tr'));
            tc.verifyEqual(ctx.OutputMessage.text('en'), gbd.ui.str('ui_out_need_fresh', 'en'));  % it follows the language
            tc.verifyEqual(P.Message.Text, gbd.ui.str('ui_out_need_fresh', 'tr'));
            tc.verifyEqual(P.Message.FontColor, P.RED);
            % no result at all: refused
            ctx.Result = [];
            ctx.Stale = false;
            designChanged(P);
            tc.verifySubstring(strjoin(P.Contents.Text, ' '), gbd.ui.str('export_wb_design_none', 'tr'));
            tc.verifySubstring(strjoin(P.Contents.Text, ' '), gbd.ui.str('export_wb_calcs_none', 'tr'));
            tc.verifyEqual(exportWorkbook(P, ''), '');
            tc.verifyEqual(ctx.OutputMessage.text('tr'), gbd.ui.str('export_wb_nothing', 'tr'));
            tc.verifyFalse(isfile(book));
            % a fresh design and a calculator with a result: the book in the folder of
            % the context, the button doing the same
            ctx.Result = tc.Study;
            calc = stubCalc();
            ctx.Results('calc.stub') = calc.out;
            ctx.Inputs('calc.stub') = struct('d_mm', 60);      % the rest at their defaults
            designChanged(P);
            list = strjoin(P.Contents.Text, ' ');
            tc.verifySubstring(list, gbd.ui.str('export_sheet_mass', 'tr'));
            tc.verifySubstring(list, gbd.ui.str('statuspage_doc_title', 'tr'));
            tc.verifySubstring(list, 'Üretim: Rota, Muayene, Süre ve maliyet.');
            tc.verifySubstring(list, calc.entry.title_tr);
            pushButton(P.WriteButton);
            tc.verifyTrue(isfile(book));
            tc.verifyEqual(ctx.OutputMessage.text('tr'), sprintf(gbd.ui.str('export_written', 'tr'), book));
            tc.verifyEqual(ctx.OutputMessage.tone, 'ok');
            tc.verifyEqual(P.Message.FontColor, P.GREEN);
            tc.verifyEqual(cellstr(sheetnames(book))', [{'Özet', 'Girdiler', 'Düzenler', 'Kademeler', ...
                'Miller', 'Rulmanlar', 'Kütle', 'Hesap adımları', 'Rota', 'Muayene', 'Süre ve maliyet', 'Parçaların durumu', ...
                'Arıza analizi'}, {calc.entry.title_tr}]);
            R = readcell(book, 'Sheet', calc.entry.title_tr);
            tc.verifyEqual(R{3, 3}, calc.out.headline.value);
            tc.verifyEqual(exportWorkbook(P, folder), book);
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            % in English
            ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(strjoin(P.Contents.Text, ' '), calc.entry.title_en);
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('export_written', 'en'), book));
            tc.verifyEmpty(ctx.Errors);
        end
    end
end

% ---------------------------------------------------------------- helpers

function c = stubCalc()
% The stand-in calculator with its default inputs and their result, as a calculator of
% the workbook.
S = stubcalc.spec();
in = gbd.calc.defaults(S);
c = struct('entry', stubcalc.entry(), 'spec', S, 'in', in, 'out', stubcalc.compute(in));
end

function P = openPage(tc, ctx, tools)
% The Excel page in a hidden window with the tools given, closed after the test.
fig = uifigure('Visible', 'off', 'Position', [60 60 1100 700]);
tc.addTeardown(@() delete(fig));
g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
panel = uipanel(g, 'BorderType', 'none');
P = gbd.tools.reports.ExcelPage(panel, ctx, 'Tools', tools);
end

function k = rowOf(C, text)
% The first row of the cells C whose first cell is text; 0 when there is none.
k = find(cellfun(@(c) (ischar(c) || isstring(c)) && strcmp(c, text), C(:, 1)), 1);
if isempty(k)
    k = 0;
end
end

function pushButton(b)
% A press of button b, through its callback.
b.ButtonPushedFcn(b, []);
end

function folder = newFolder(tc)
% A temporary folder of the running test, removed after it.
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end
