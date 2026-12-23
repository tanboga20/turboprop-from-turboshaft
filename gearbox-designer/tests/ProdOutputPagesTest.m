classdef ProdOutputPagesTest < matlab.unittest.TestCase
    %PRODOUTPUTPAGESTEST The pages of the materials, of the time and cost and of the production
    %   sheets (gbd.tools.production), in a hidden window with a stand-in for the shell. The PDF
    %   printer is a stand-in that writes a small whole PDF.

    properties
        ctx
        folder
    end

    methods (TestMethodSetup)
        function open(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.folder = fullfile(f.Folder, 'Üretim çıktısı');
            mkdir(tc.folder);
            tc.ctx = StubContext();
            tc.ctx.Result = designCase('M1');
            tc.ctx.OutputFolder = tc.folder;
            tc.ctx.PdfFcn = @smallPdf;
        end
    end

    methods (Test)
        % ---- the materials
        function testAliasSearch(tc)
            P = pageOf(tc, @gbd.tools.production.MaterialsPage);
            all = numel(P.GradeIds);
            tc.verifyEqual(all, height(gbd.prod.grade()));
            search(P, '17crnimo6');
            tc.verifyEqual(P.GradeIds, {'18CrNiMo7-6'});
            tc.verifyEqual(P.Shown, '18CrNiMo7-6');
            tc.verifySubstring(P.SearchNote.Text, '1 malzeme');
            search(P, '1.8523');                                    % a close steel, not the same
            tc.verifySubstring(P.SearchNote.Text, 'aynı malzeme değildir');
            search(P, 'plastik');
            tc.verifyEmpty(P.GradeIds);
            tc.verifySubstring(P.SearchNote.Text, 'katalogda yok');
            search(P, '');
            tc.verifyNumElements(P.GradeIds, all);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testGradeChangesTheRoute(tc)
            P = pageOf(tc, @gbd.tools.production.MaterialsPage);
            choose(P, 'planet');
            tc.verifyEqual(P.Shown, 'P53');
            tc.verifySubstring(P.Headline.Text, 'uygun');
            tc.verifySubstring(P.Summary.Text, 'baştaki seçimidir');
            ops = @() {shownItem(P).route.ops.op};
            tc.verifyTrue(any(strcmp(ops(), 'carburize')));
            showGrade(P, 'N13');
            useGrade(P);
            tc.verifyTrue(any(strcmp(ops(), 'nitride')));
            tc.verifyFalse(any(ismember({'carburize', 'gear_grind'}, ops())));
            tc.verifyEqual(P.Headline.FontColor, P.RED, 'the design counts on another steel');
            tc.verifySubstring(P.Message.Text, 'uygun değil');
            tc.verifySubstring(P.HeatLine.Text, 'nitrürleme');
            useDefault(P);
            tc.verifyTrue(any(strcmp(ops(), 'carburize')));
            tc.verifyEqual(P.Shown, 'P53');
            tc.verifyFalse(isSet(state(P), 'grades'), 'nothing left in the project');
            choose(P, 'brg_prop_qj');
            tc.verifyEqual(char(P.Buttons.use.Enable), 'off');
            choose(P, 'housing_mid');
            tc.verifyEqual(P.Shown, 'A357');
            tc.verifyEmpty(tc.ctx.Errors);
        end

        % ---- the cost
        function testMissingPriceLeadsToItsCell(tc)
            P = pageOf(tc, @gbd.tools.production.CostPage);
            tc.verifyTrue(P.All);
            tc.verifySubstring(P.Headline.Text, 'Toplam maliyet yok');
            n = numel(unique({state(P).Q.total.missing.item}));
            tc.verifyNumElements(P.MissingItems, n);
            item = P.MissingItems{end};
            goToPrice(P, item);
            tc.verifyEqual(P.Tabs.SelectedTab.Title, gbd.ui.str('prodoutput_tab_prices', 'tr'));
            k = P.PriceTable.Selection(1);
            tc.verifyEqual(P.PriceItems{k}, item);
            tc.verifyEmpty(P.PriceTable.Data{k, 3});
            edit(P.PriceTable, k, 3, '12,5');
            tc.verifyNumElements(P.MissingItems, n - 1);
            tc.verifyEqual(P.PriceTable.Data{strcmp(P.PriceItems, item), 3}, '12,5');
            edit(P.PriceTable, k, 4, 'teklif, Aralık 2026');
            tc.verifyEqual(state(P).Settings.rates.source, "teklif, Aralık 2026");
            edit(P.PriceTable, k, 3, 'on iki');
            tc.verifySubstring(P.Message.Text, 'okunamadı');
            tc.verifyEqual(P.PriceTable.Data{strcmp(P.PriceItems, item), 3}, '12,5', 'the price stays');
            edit(P.PriceTable, k, 3, '');
            tc.verifyNumElements(P.MissingItems, n);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testTotalAppearsWhenNothingIsMissing(tc)
            P = pageOf(tc, @gbd.tools.production.CostPage);
            items = P.MissingItems;
            for k = 1:numel(items) - 1
                setPrice(P, items{k}, '0');                         % zero is a price
            end
            tc.verifySubstring(P.Headline.Text, 'Toplam maliyet yok');
            tc.verifyEqual(P.Overview.Data{end, 5}, '–');
            setPrice(P, items{end}, '10');
            Q = state(P).Q;
            tc.verifyFalse(isnan(Q.total.cost));
            tc.verifySubstring(P.Headline.Text, 'TRY');
            tc.verifyEqual(P.Headline.FontColor, P.GREEN);
            tc.verifyEmpty(P.MissingItems);
            tc.verifyEqual(P.Overview.Classes{end}, 'pass');
        end

        function testBatchAndTimes(tc)
            P = pageOf(tc, @gbd.tools.production.CostPage);
            one = state(P).Q.total.time_min;
            setBatch(P, '0');
            tc.verifySubstring(P.Message.Text, 'tam sayı');
            tc.verifyEqual(state(P).Q.total.time_min, one);
            setBatch(P, '10');
            tc.verifyLessThan(state(P).Q.total.time_min, one);
            setBatch(P, '1');
            k = find(strcmp(P.TimeOps, 'hob'));
            edit(P.TimeTable, k, 3, '600');                         % the set-up of the shop
            tc.verifyGreaterThan(state(P).Q.total.time_min, one);
            tc.verifyEqual(P.TimeTable.Data{k, 3}, '600');
            edit(P.TimeTable, k, 3, '');
            tc.verifyEqual(state(P).Q.total.time_min, one, 'RelTol', 1e-12);
            tc.verifyFalse(isSet(state(P), 'times'));
            tc.verifyEqual(P.TimeTable.Data{k, 4}, 'hesaplanır');
        end

        function testFurnaceOfTheShop(tc)
            % a small furnace takes fewer parts a load, so a large lot needs more of its time
            P = pageOf(tc, @gbd.tools.production.CostPage);
            setBatch(P, '100');
            before = state(P).Q.total.time_min;
            setFurnace(P, 'height_mm', '-5');
            tc.verifySubstring(P.Message.Text, 'sıfırdan büyük');
            tc.verifyEqual(state(P).Q.total.time_min, before);
            setFurnace(P, 'mass_kg', '150');
            tc.verifyGreaterThan(state(P).Q.total.time_min, before);
            tc.verifyEqual(P.FurnaceFields.mass_kg.Value, '150');
            tc.verifyEqual(P.FurnaceFields.width_mm.Placeholder, '915');
            it = item(state(P), 'gear');
            s = it.cost.lines(strcmp({it.cost.lines.op}, 'harden'));
            tc.verifySubstring(s(1).source_tr, 'atölyenin fırını');
            setFurnace(P, 'mass_kg', '');
            tc.verifyEqual(state(P).Q.total.time_min, before, 'RelTol', 1e-12);
            tc.verifyFalse(isSet(state(P), 'furnace'));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testShopFileFromTheContext(tc)
            P = pageOf(tc, @gbd.tools.production.CostPage);
            tc.ctx.SaveFile = fullfile(tc.folder, 'fiyat.csv');
            file = saveShop(P);
            [T, W] = gbd.prod.readShop(file);
            tc.verifyEmpty(W);
            tc.verifyEqual(reshape(cellstr(T.item), 1, []), P.PriceItems, 'every item of the plan is in the file');
            T.price(:) = 7;                                         % the workshop fills it in
            T.source(:) = "teklif";
            gbd.prod.writeShop(file, T, 'tr');
            tc.ctx.OpenFile = file;
            openShop(P);
            tc.verifyEqual(P.ModeList.Value, 'shop');
            tc.verifyFalse(isnan(state(P).Q.total.cost));
            tc.verifySubstring(P.Summary.Text, 'atölye tablosu');
            % a table with a price that reads two ways: said with its row, not guessed
            text = fileread(file, 'Encoding', 'UTF-8');
            text = regexprep(text, ';7;', ';1.650;', 'once');
            gbd.io.writeAtomic(file, text);
            openShop(P);
            tc.verifySubstring(P.Message.Text, 'sorun var');
            tc.verifyTrue(logical(P.PriceNotes.Table.Visible));
            tc.verifyNumElements(P.MissingItems, 1);
            % no price table at all
            tc.ctx.OpenFile = fullfile(tc.folder, 'baska.csv');
            gbd.io.writeAtomic(tc.ctx.OpenFile, 'a;b');
            openShop(P);
            tc.verifySubstring(P.Message.Text, 'fiyat tablosu değil');
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testShopTableStartsFromTheGeneralModel(tc)
            P = pageOf(tc, @gbd.tools.production.CostPage);
            before = P.MissingItems;
            setMode(P, 'shop');
            tc.verifyGreaterThan(numel(P.MissingItems), numel(before), 'the fees are not taken over silently');
            copyGeneral(P);
            tc.verifyEqual(sort(P.MissingItems), sort(before));
            tc.verifySubstring(P.Summary.Text, 'genel modelden');
            setCurrency(P, 'eur');
            tc.verifyEqual(state(P).Settings.currency, 'EUR');
            tc.verifyGreaterThan(numel(P.MissingItems), numel(before), 'a fee in TRY is no price in EUR');
        end

        % ---- the sheets
        function testSheetsOfTheChosenParts(tc)
            P = pageOf(tc, @gbd.tools.production.SheetPage);
            tc.verifySubstring(char(P.Preview.HTMLSource), '<html');
            tick(P, 'all', false);
            tc.verifyEmpty(writeSheets(P));
            tc.verifySubstring(P.Message.Text, 'İşaretli parça yok');
            tick(P, 'planet', true);
            tick(P, 'housing_mid', true);
            files = writeSheets(P);
            tc.verifyNumElements(files, 2);
            tc.verifyTrue(all(endsWith(files, '-uretim-foyu.pdf')));
            tc.verifyEqual({P.Results.state}, {'pass', 'pass'});
            tc.verifySubstring(P.Results(1).text_tr, '1 sayfa');
            tc.verifySubstring(P.Message.Text, '2 föy yazıldı');
            tc.verifyTrue(any(contains(P.FileTable.Data(:, 3), 'geri okundu')));
            file = writeBook(P);
            tc.verifyTrue(isfile(file));
            tc.verifySubstring(P.Message.Text, 'planla aynı');
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testCancelKeepsTheFinishedSheets(tc)
            P = pageOf(tc, @gbd.tools.production.SheetPage);
            n = 0;
            tc.ctx.PdfFcn = @(html, pdf) printTwo(html, pdf);
            files = writeSheets(P);
            tc.verifyNumElements(files, 2);
            tc.verifyTrue(all(cellfun(@isfile, files)));
            tc.verifySubstring(P.Message.Text, 'Durduruldu');
            tc.verifyFalse(P.Busy);
            tc.verifyEqual(char(P.Buttons.write.Enable), 'on');

            function [ok, why] = printTwo(html, pdf)
                n = n + 1;
                [ok, why] = smallPdf(html, pdf);
                if n == 2
                    stopWriting(P);
                end
            end
        end

        function testWithoutEdge(tc)
            P = pageOf(tc, @gbd.tools.production.SheetPage);
            tick(P, 'all', false);
            tick(P, 'planet', true);
            tc.ctx.PdfFcn = @(~, ~) deal(false, 'no_edge');
            files = writeSheets(P);
            tc.verifyTrue(endsWith(files{1}, '.html') && isfile(files{1}));
            tc.verifyEqual(P.Results.state, 'not_evaluated');
            tc.verifySubstring(P.Results.text_tr, 'Edge');
            tc.ctx.SaveFile = fullfile(tc.folder, 'föy.pdf');
            choose(P, 'planet');
            file = exportPdf(P);
            tc.verifyTrue(endsWith(file, '.html'));
            tc.verifySubstring(P.Message.Text, 'Microsoft Edge');
            % a printer that leaves half a file is found when it is read back
            tc.ctx.PdfFcn = @halfPdf;
            writeSheets(P);
            tc.verifyEqual(P.Results.state, 'finding');
        end

        function testStaleSheetsAreRefused(tc)
            P = pageOf(tc, @gbd.tools.production.SheetPage);
            tc.ctx.Stale = true;
            tc.verifyEmpty(writeSheets(P));
            tc.verifyEmpty(writeBook(P));
            tc.verifySubstring(P.Message.Text, 'yeniden hesapla');
        end
    end
end

function P = pageOf(tc, page)
fig = uifigure('Visible', 'off', 'Position', [60 60 1200 800]);
tc.addTeardown(@() delete(fig));
P = page(uipanel(uigridlayout(fig, [1 1]), 'BorderType', 'none'), tc.ctx);
end

function edit(h, row, column, text)
% What the user types into a cell of a table.
h.CellEditCallback(h, struct('Indices', [row column], 'NewData', text));
end

function [ok, why] = smallPdf(html, pdf)
assert(isfile(html));
fid = fopen(pdf, 'w');
fprintf(fid, '%%PDF-1.4\n1 0 obj << /Type /Page >> endobj\ntrailer << >>\n%%%%EOF\n');
fclose(fid);
[ok, why] = deal(true, '');
end

function [ok, why] = halfPdf(~, pdf)
fid = fopen(pdf, 'w');
fprintf(fid, '%%PDF-1.4\n1 0 obj << /Type /Page >> endobj\n');
fclose(fid);
[ok, why] = deal(true, '');
end
