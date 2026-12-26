classdef ProdPagesTest < matlab.unittest.TestCase
    %PRODPAGESTEST The pages of the manufacturing route, the manufacturability and the inspection
    %   plan (gbd.tools.production), in a hidden window with a stand-in for the shell.

    properties (TestParameter)
        page = struct('route', @gbd.tools.production.RoutePage, 'dfm', @gbd.tools.production.DfmPage, ...
            'inspection', @gbd.tools.production.InspectionPage, 'materials', @gbd.tools.production.MaterialsPage, ...
            'cost', @gbd.tools.production.CostPage, 'sheet', @gbd.tools.production.SheetPage)
    end

    properties
        ctx
        folder
    end

    methods (TestMethodSetup)
        function open(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.folder = fullfile(f.Folder, 'Çıktı klasörü');
            mkdir(tc.folder);
            tc.ctx = StubContext();
            tc.ctx.Result = designCase('M1');
            tc.ctx.OutputFolder = tc.folder;
        end
    end

    methods (Test)
        % ---- what every page has in common
        function testPagesOpenWithADesignAndWithout(tc, page)
            P = pageOf(tc, page);
            tc.verifyTrue(logical(P.Tabs.Visible));
            tc.verifyEmpty(P.StateLabel.Text);
            n = numel(gbd.cad.partPlan(tc.ctx.Result, struct('lube', true)).parts);
            tc.verifyEqual(size(P.ListRows, 1), n, 'every part is listed');
            for k = 1:n
                choose(P, P.ListRows{k, 1});
                tc.verifyNotEmpty(P.Headline.Text, P.ListRows{k, 1});
                tc.verifyNotEmpty(P.Summary.Text, P.ListRows{k, 1});
                tc.verifySubstring(P.Title.Text, P.ListRows{k, 2});
            end
            tc.ctx.Result = [];
            designChanged(P);
            tc.verifyFalse(logical(P.Tabs.Visible));
            tc.verifyNotEmpty(P.StateLabel.Text);
            tc.verifyEqual(char(P.Buttons.excel.Enable), 'off');
            P.DesignButton.ButtonPushedFcn([], []);
            tc.verifyEqual(tc.ctx.Opened, 'design.engine');
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testTheIntroductionStandsAtTheFirstOpening(tc, page)
            % the sentences on top of the page, before the page has the height of its window
            P = pageOf(tc, page);
            rows = P.Root.Children(1);                               % the grid of the page
            tc.verifyEqual(rows.RowHeight{1}, 'fit');
            designChanged(P);
            tc.verifyEqual(rows.RowHeight{1}, 'fit');
        end

        function testRelabelAndNotation(tc, page)
            % every text in both languages: no Turkish left in English, no id, no underscore
            P = pageOf(tc, page);
            for id = {'planet', 'housing_mid', 'brg_prop_qj', 'ring'}
                choose(P, id{1});
                for lang = {'tr', 'en'}
                    tc.ctx.Lang = lang{1};
                    relabel(P);
                    texts = visibleTexts(P.Root);
                    for t = texts
                        if ~contains(t{1}, {'http', tc.folder})
                            tc.verifyEmpty(notationLeaks(t{1}), [lang{1} ': ' t{1}]);
                        end
                        tc.verifyEmpty(rawIds(t{1}, lang{1}), t{1});
                    end
                    if strcmp(lang{1}, 'en')
                        head = [P.Title.Text ' ' P.Headline.Text ' ' P.Summary.Text];
                        tc.verifyEmpty(regexp(head, '[çğışöüİ]', 'match'), head);
                    end
                end
            end
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testAPageOutOfTheWindowFollowsTheLanguage(tc, page)
            % the window takes out the panels of pages opened long ago; the language changes there too
            P = pageOf(tc, page);
            choose(P, 'planet');
            home = P.Root.Parent;
            before = P.Title.Text;
            P.Root.Parent = [];
            tc.ctx.Lang = 'en';
            relabel(P);
            tc.verifyNotEqual(P.Title.Text, before);
            P.Root.Parent = home;
            relabel(P);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testStaleDesignIsRefused(tc, page)
            P = pageOf(tc, page);
            choose(P, 'planet');
            tc.ctx.Stale = true;
            designChanged(P);
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('cadpages_stale', 'tr'));
            tc.ctx.SaveFile = fullfile(tc.folder, 'a.xlsx');
            tc.verifyEmpty(exportExcel(P));
            tc.verifyEqual(exportWhy(P), 'page_export_stale');
            tc.verifyEmpty(document(P));
            tc.verifyEmpty(datasets(P));
            tc.verifyEmpty(exportPdf(P));
            tc.verifyEmpty(copyTable(P));
            tc.verifySubstring(P.Message.Text, 'yeniden hesapla');
            tc.verifyEqual(numel(dir(fullfile(tc.folder, '*.*'))), 2, 'no file');
        end

        function testExports(tc, page)
            P = pageOf(tc, page);
            choose(P, 'planet');
            text = copyTable(P);
            rows = strsplit(text, newline);
            tc.verifyEqual(tc.ctx.Clipboard, text);
            tc.verifyGreaterThan(numel(rows), 1);
            tc.verifyEqual(unique(count(rows, sprintf('\t'))), count(rows{1}, sprintf('\t')), 'as many cells in every row');
            tc.ctx.SaveFile = fullfile(tc.folder, 'plan.xlsx');
            file = exportExcel(P);
            S = state(P);
            tc.verifyEmpty(gbd.prod.compareWorkbook(S.Q, gbd.prod.readWorkbook(file)));
            tc.verifySubstring(P.Message.Text, 'plan.xlsx');
            % a folder that is not there
            tc.ctx.SaveFile = fullfile(tc.folder, 'yok', 'plan.xlsx');
            tc.verifyEmpty(exportExcel(P));
            tc.verifySubstring(P.Message.Text, 'yazılamadı');
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testReportAndData(tc, page)
            % what the buttons of the window write: a whole report of the part shown in both
            % languages, and the tables of every part, read back without a difference
            P = pageOf(tc, page);
            for id = {'', 'planet', 'housing_mid', 'brg_prop_qj'}
                choose(P, id{1});
                tc.assertEqual(exportWhy(P), '');
                B = document(P);
                what = [P.Id ' ' id{1}];
                tc.verifyWarningFree(@() gbd.report.doc.validate(B), what);
                for lang = {'tr', 'en'}
                    html = gbd.report.doc.html(B, lang{1});
                    tc.verifyEmpty(regexp(html, '<p class="error">(.*?)</p>', 'tokens', 'once'), what);
                    tc.verifyFalse(contains(html, 'NaN'), what);
                    tc.verifyMatches(B.lead{1}.(['text_' lang{1}]), '[.:]$', [what ': the answer is a sentence']);
                end
            end
            D = datasets(P);
            tc.verifyWarningFree(@() gbd.report.validateDataset(D));
            tc.verifyEqual(height(D(1).T), size(gbd.prod.rows(state(P).Q, extractAfter(D(1).id, '_'), 'tr'), 1), ...
                'the rows of every part');
            r = gbd.report.writeData(tc.folder, D, 'tr', 'Name', 'veri', 'Csv', false);
            [~, differ] = gbd.report.readData(r.file, 'tr', D);
            tc.verifyEmpty(differ);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testALowWindowGivesTheIntroductionToThePart(tc)
            % and a higher one gives its row back. Only a window that is shown tells its size.
            P = pageOf(tc, @gbd.tools.production.RoutePage);
            rows = P.Root.Children(1);
            fig = ancestor(P.Root, 'figure');
            fig.Visible = 'on';
            for c = {460, 0; 900, 'fit'}.'
                fig.Position(4) = c{1};
                tc.verifyTrue(settles(@() isequal(rows.RowHeight{1}, c{2})), sprintf('window of %d px', c{1}));
            end
        end

        function testPartStaysChosenFromPageToPage(tc)
            P = pageOf(tc, @gbd.tools.production.RoutePage);
            choose(P, 'carrier');
            Q = pageOf(tc, @gbd.tools.production.InspectionPage);
            tc.verifySubstring(Q.Title.Text, 'Planet taşıyıcı');
            choose(Q, 'ring');
            shown(P, true);
            tc.verifySubstring(P.Title.Text, 'Halka dişli');
        end

        % ---- a part by hand
        function testPartByHand(tc)
            tc.ctx.Result = [];
            P = pageOf(tc, @gbd.tools.production.RoutePage);
            openForm(P);
            tc.verifyTrue(logical(P.FormVisible));
            P.Form.kind.Value = 'gear';
            P.Form.kind.ValueChangedFcn([], []);
            set(P.Form.name, 'Value', 'Deneme çarkı');
            sizes = struct('z', '40', 'mn', '2,5', 'b', '30', 'bore', '');
            for f = fieldnames(sizes)'
                P.Form.Sizes.(f{1}).Value = sizes.(f{1});
            end
            tc.verifyEmpty(addPart(P));
            tc.verifySubstring(P.Message.Text, 'Delik çapı');
            tc.verifyEqual(P.Form.Sizes.bore.BackgroundColor, P.HIGHLIGHT_COLOR);
            P.Form.Sizes.bore.Value = '300';                        % larger than the gear
            tc.verifyEmpty(addPart(P));
            tc.verifySubstring(P.Message.Text, 'parça kurulamıyor');
            P.Form.Sizes.bore.Value = '30';
            id = addPart(P);
            tc.verifyNotEmpty(id);
            tc.verifyFalse(logical(P.FormVisible));
            tc.verifySubstring(P.Title.Text, 'Deneme çarkı');
            tc.verifyGreaterThan(size(P.StepRows, 1), 10);
            tc.verifyTrue(logical(P.Buttons.remove.Visible));
            tc.ctx.SaveFile = fullfile(tc.folder, 'elle.xlsx');
            tc.verifyNotEmpty(exportExcel(P), 'a part by hand is written without a design');
            removePart(P);
            tc.verifyEmpty(P.ListRows);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        % ---- the route
        function testEveryStepSaysWhy(tc)
            P = pageOf(tc, @gbd.tools.production.RoutePage);
            for k = 1:size(P.ListRows, 1)
                choose(P, P.ListRows{k, 1});
                tc.verifyFalse(any(cellfun(@isempty, P.StepRows(:, [2 3 4])), 'all'), P.ListRows{k, 1});
            end
            choose(P, 'ring');                                      % nitrided: not ground
            tc.verifyTrue(any(strcmp(P.SkippedRows(:, 1), 'Diş taşlama')));
            tc.verifyFalse(any(cellfun(@isempty, P.SkippedRows(:, 2))));
        end

        function testBrokenOrderIsShownOnItsRow(tc)
            P = pageOf(tc, @gbd.tools.production.RoutePage);
            choose(P, 'planet');
            at = @(name) find(strcmp(P.StepRows(:, 2), name));
            start = P.StepRows(:, 2);
            chooseStep(P, at('Diş taşlama'));
            while at('Diş taşlama') > at('Sementasyon')
                moveStep(P, -1);
            end
            tc.verifySubstring(P.Headline.Text, 'yerde sıra yanlış');
            tc.verifyEqual(P.Headline.FontColor, P.RED);
            tc.verifyGreaterThan(count(P.Steps.Body, 'class="step wrong'), 0);
            tc.verifySubstring(P.Message.Text, 'yapılamaz');
            tc.verifySubstring(P.ListRows{strcmp(P.ListRows(:, 1), 'planet'), 4}, 'uyarı');
            restoreRoute(P);
            tc.verifyEqual(P.StepRows(:, 2), start);
            tc.verifyEqual(P.Headline.FontColor, P.GREEN);
        end

        function testStepAddedAndTakenOut(tc)
            P = pageOf(tc, @gbd.tools.production.RoutePage);
            choose(P, 'gear');
            n = size(P.StepRows, 1);
            removeStep(P);
            tc.verifySubstring(P.Message.Text, 'bir adıma tıkla');
            chooseStep(P, 2);
            addStep(P, 'balance');
            tc.verifyEqual({size(P.StepRows, 1), P.StepRows{3, 2}, P.Chosen}, {n + 1, 'Balans', 3});
            tc.verifySubstring(P.Steps.Body, gbd.ui.str('prodviews_route_yours', 'tr'));
            removeStep(P);
            tc.verifyEqual(size(P.StepRows, 1), n);
            tc.verifyEqual(char(P.Buttons.restore.Enable), 'on');
            tc.ctx.Confirm = false;
            resetPage(P);
            tc.verifyEqual(char(P.Buttons.restore.Enable), 'on', 'not without a yes');
            tc.ctx.Confirm = true;
            resetPage(P);
            tc.verifyEqual(char(P.Buttons.restore.Enable), 'off');
            choose(P, 'brg_prop_qj');
            tc.verifyEqual(char(P.Buttons.addStep.Enable), 'off', 'a bought part has no route of the shop');
        end

        function testHelixCorrection(tc)
            P = pageOf(tc, @gbd.tools.production.RoutePage);
            choose(P, 'planet');
            takeHelix(P);
            tc.verifySubstring(P.Message.Text, 'Alınacak bir değer yok');
            tc.ctx.setToolResult('advanced.carrierfea', struct('rows', struct('id', 'fm', 'value', 24.613)));
            takeHelix(P);
            tc.verifyEqual(P.HelixField.Value, '24,61');
            tc.verifyTrue(any(contains(P.StepRows(:, 5), '24,61')));
            setHelix(P, 'çok');
            tc.verifySubstring(P.Message.Text, '0 ile 500');
            setHelix(P, '');
            tc.verifyFalse(isSet(state(P), 'helix'));
            choose(P, 'gear');
            tc.verifyFalse(logical(P.HelixField.Parent.Visible), 'only for planets');
        end

        function testBlankIsExplained(tc)
            P = pageOf(tc, @gbd.tools.production.RoutePage);
            for c = {'prop_shaft', 'dövülür'; 'planet_pin', 'çubuktan'; 'housing_mid', 'dökülür'; 'brg_prop_qj', 'hazır alınır'}.'
                choose(P, c{1});
                tc.verifySubstring(strjoin(P.BlankText), c{2});
                tc.verifyEqual(contains(P.BlankView.Body, '<svg'), ~strcmp(c{1}, 'brg_prop_qj'), c{1});
            end
            % how heavy the blank of a gear is beside the finished gear, and what others publish
            choose(P, 'gear');
            it = item(state(P), 'gear');
            text = strjoin(P.BlankText);
            tc.verifySubstring(text, [gbd.ui.fmt(round(it.blank.V_blank / it.blank.V_part, 2), 'tr') ' katı']);
            tc.verifySubstring(text, '1,3');
            tc.verifySubstring(text, '1,5');
        end

        % ---- the manufacturability
        function testWarningOpensItsPart(tc)
            P = pageOf(tc, @gbd.tools.production.DfmPage);
            tc.verifyTrue(P.All);
            thin = endsWith({P.W.field}, '|thin_ring');    % the thin liners of the study
            tc.verifyTrue(any(thin));
            tc.verifyTrue(all(thin | startsWith({P.W.field}, 'cad.parts|')), 'and findings of its model');
            n = numel(P.W);
            first = P.W(find(thin, 1));
            name = extractBefore(first.msg_tr, ', et kalınlığı');
            tc.verifyEqual(count(first.msg_tr, name), 1, 'the name of the part is written once');
            S = state(P);
            setGrade(S, tc.ctx, 'planet', 'A357');
            designChanged(P);
            tc.verifyGreaterThan(numel(P.W), n);
            fields = {P.W.field};
            k = find(startsWith(fields, 'production.materials|planet|'), 1);
            tc.verifyNotEmpty(k);
            tc.verifySubstring(P.W(k).msg_tr, 'Planet dişli');
            tc.verifyNotEmpty(P.W(k).action_tr);
            choose(P, 'ring');
            goTo(P, fields{k});
            tc.verifyEqual(tc.ctx.Opened, 'production.materials');
            tc.verifyEqual(S.Selected, 'planet');
            goTo(P, 'production.dfm|carrier|rim_ratio');
            tc.verifySubstring(P.Title.Text, 'Planet taşıyıcı');
            tc.verifyFalse(P.All);
        end

        function testChecksGiveTheirEvidence(tc)
            P = pageOf(tc, @gbd.tools.production.DfmPage);
            choose(P, 'planet');
            it = shownItem(P);
            tc.verifyEqual(size(P.Checks.Data, 1), numel(it.dfm));
            tc.verifyTrue(all(cellfun(@(t) numel(t) > 20, P.Checks.Data(:, 3))));
            tc.verifyEqual(P.Checks.Classes(:), {it.dfm.state}.');
            tc.verifySubstring(P.Version.Text, 'sürümü 1');
        end

        % ---- the inspection
        function testAccuracyChangesTheTable(tc)
            P = pageOf(tc, @gbd.tools.production.InspectionPage);
            choose(P, 'planet');
            before = P.Lines.Data;
            setAccuracy(P, 7);
            tc.verifyNotEqual(P.Lines.Data, before);
            tc.verifyEqual(P.Headline.FontColor, P.RED, 'coarser than the design assumes');
            setAccuracy(P, NaN);
            tc.verifyEqual(P.Lines.Data, before);
            filter(P, 'hardness');
            n = nnz(strcmp({shownItem(P).inspection.group}, 'hardness'));
            tc.verifyEqual(size(P.Lines.Data, 1), n);
            choose(P, 'housing_rear');                              % keeps the subject where it has one
            tc.verifyEqual(char(P.AccuracyList.Enable), 'off');
        end
    end
end

function tf = settles(f)
% Whether f() gets true within 100 seconds: the window is drawn beside the program.
clock = tic;
tf = false;
while ~tf && toc(clock) < 100
    drawnow
    pause(0.1);
    tf = f();
end
end

function P = pageOf(tc, page)
fig = uifigure('Visible', 'off', 'Position', [60 60 1200 800]);
tc.addTeardown(@() delete(fig));
P = page(uipanel(uigridlayout(fig, [1 1]), 'BorderType', 'none'), tc.ctx);
end
