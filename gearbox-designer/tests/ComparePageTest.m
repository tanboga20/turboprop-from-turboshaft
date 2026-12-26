classdef ComparePageTest < matlab.unittest.TestCase
%COMPAREPAGETEST The page that compares two calculations (gbd.tools.design.ComparePage) and
%   its places in the window: from the history, from the line under a new result, and with
%   runs of an earlier session. The runs are searches of a second (diffCase 'M4').

    methods (Test)
        function testLastTwoRunsAreCompared(tc)
            [P, ctx] = page(tc, {diffCase('M4'), diffCase('M4', 'SH_min', 1.3)});
            tc.verifyEmpty(P.X);
            shown(P, true);                             % opened: nothing to calculate, so at once
            tc.assertNotEmpty(P.X);
            tc.verifyEqual(P.X.D.b.params.SH_min, 1.3);
            tc.verifyTrue(P.X.full);
            tc.verifyEmpty(ctx.Errors);
            text = strjoin(visibleTexts(P.Root), newline);
            T = P.X.T;
            tc.verifySubstring(text, gbd.ui.prose(T.summary_tr, 'plain'));
            for s = T.steps
                tc.verifySubstring(text, s.title_tr);
            end
            tc.verifySubstring(text, 'Sınırına en yakın kontroller');
            % a new run comes: it is the new one, and the comparison of the others goes
            add(ctx, diffCase('M4', 'SH_min', 1.1));
            runsChanged(P);
            tc.verifyEmpty(P.X);
            shown(P, true);
            tc.verifyEqual([P.X.D.a.params.SH_min, P.X.D.b.params.SH_min], [1.3 1.1]);
            text = strjoin(visibleTexts(P.Root), newline);
            % one changed input: its share is the whole difference, and there is no button for it
            tc.verifyEqual(char(P.ShareButton.Parent.Visible), 'off');
            tc.verifySubstring(text, 'Her girdinin kütledeki payı');
            % swapped: the other way round, compared at once
            mass = P.X.D.masses(end).delta;
            swapRuns(P);
            tc.verifyEqual(P.X.D.masses(end).delta, -mass);
            % the user has chosen now: a new run changes nothing
            add(ctx, diffCase('M4', 'P_TO_kW', 1000));
            runsChanged(P);
            tc.verifyEqual(P.X.D.masses(end).delta, -mass);
        end

        function testNothingToCompare(tc)
            P = page(tc, {});
            shown(P, true);
            tc.verifyEmpty(P.X);
            tc.verifySubstring(P.StateLabel.Text, 'en az iki hesap');
            tc.verifyEqual(char(P.CompareButton.Enable), 'off');
            tc.verifyEqual(exportWhy(P), 'comparepage_export_none');
            tc.verifyEmpty(document(P));
            tc.verifyEmpty(datasets(P));
            compareNow(P);
            tc.verifyEmpty(P.X);
            P = page(tc, {diffCase('M4')});
            tc.verifySubstring(P.StateLabel.Text, 'en az iki hesap');
        end

        function testRunOfAnEarlierSession(tc)
            % without its result a run is calculated again from its inputs, the progress naming
            % it; its result is kept, and the comparison is that of the two results
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300));
            [P, ctx] = page(tc, {});
            add(ctx, a, false);
            add(ctx, b, true);
            runsChanged(P);
            shown(P, true);
            tc.verifyEmpty(P.X);                        % not without being asked
            tc.verifySubstring(P.StateLabel.Text, 'yeniden hesaplar');
            tc.verifySubstring(P.StateLabel.Text, '12');
            calls = containers.Map({'n'}, {0});
            P.RunFcn = @(varargin) counted(calls, varargin{:});
            compareNow(P);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyEqual(calls('n'), 1);
            tc.verifyEqual(ctx.Kept, gbd.history.keys(ctx.Runs(2)));
            tc.assertNotEmpty(P.X);
            tc.verifyTrue(P.X.full);
            want = gbd.diff.explain(a, b);
            tc.verifyEqual(P.X.T, want.T);
            tc.verifyEmpty(P.StateLabel.Text);          % the same result as then: nothing to say
            compareNow(P);
            tc.verifyEqual(calls('n'), 1);              % not twice
        end

        function testCancelledRunLeavesTheRecords(tc)
            % stopped before the search: the records of the history are compared, the page says
            % that a part of the reason is missing, and no cause rests on a trial
            [P, ctx] = page(tc, {});
            add(ctx, diffCase('M4'), false);
            add(ctx, diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300), true);
            runsChanged(P);
            P.StopFcn = @() true;
            P.RunFcn = @(varargin) error('test:run', 'nothing is calculated after a cancel');
            compareNow(P);
            tc.verifyEmpty(ctx.Errors);
            tc.assertNotEmpty(P.X);
            tc.verifyFalse(P.X.full);
            tc.verifyFalse(any(ismember({P.X.K.proof}, {'trial', 'runs', 'search'})));
            tc.verifyNotEmpty(P.X.T.open_tr);
            tc.verifySubstring(P.StateLabel.Text, 'durduruldu');
            tc.verifySubstring(strjoin(visibleTexts(P.Root), ' '), P.X.T.open_tr{1});
            % stopped during the search: the run raises inside gbd.run and counts for nothing
            asked = containers.Map({'n'}, {0});
            P.StopFcn = @() after(asked, 1);
            P.RunFcn = @gbd.run;
            compareNow(P);
            tc.verifyEmpty(ctx.Kept);
            tc.verifyFalse(P.X.full);
            tc.verifyEmpty(ctx.Errors);
            % then let through
            P.StopFcn = @() false;
            compareNow(P);
            tc.verifyTrue(P.X.full);
        end

        function testChangedAppIsSaid(tc)
            % a record another version made: the new result differs, which is said with both
            % masses; an entry without a digest is calculated again too
            [P, ctx] = page(tc, {});
            add(ctx, diffCase('M4'), false);
            add(ctx, diffCase('M4', 'SH_min', 1.3), true);
            ctx.Runs(2).summary.mass = 70;
            ctx.Runs(2).digest = [];
            runsChanged(P);
            P.StopFcn = @() true;
            compareNow(P);                              % neither a result nor a record
            tc.verifyEmpty(P.X);
            tc.verifySubstring(P.Message.Text, 'ayrıntılı kaydı yok');
            P.StopFcn = @() false;
            compareNow(P);
            tc.verifyTrue(P.X.full);
            tc.verifySubstring(P.StateLabel.Text, '70,00 kg yerine');
            tc.verifySubstring(P.StateLabel.Text, [gbd.ui.fmt(gbd.arch.massOf(diffCase('M4').R.best), 'tr', 'Decimals', 2) ' kg']);
        end

        function testSharesOnThePage(tc)
            % three inputs: the button, its number of calculations and their time; stopped inside
            % the first there is no share and no error, stopped after it the share found stays;
            % then all of them, with the rest and the total
            [P, ctx] = page(tc, {diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300, 'SH_min', 1.3, ...
                'n_prop_rpm', 1300)});
            shown(P, true);
            tc.verifyEqual(char(P.ShareButton.Parent.Visible), 'on');
            tc.verifySubstring(P.ShareLabel.Text, '3 hesap');
            tc.verifySubstring(P.ShareLabel.Text, '36 s');
            for k = 1:2                                 % inside the search, then after it
                asked = containers.Map({'n'}, {0});
                P.StopFcn = @() after(asked, k);
                calculateShares(P);
                tc.verifyEqual({P.X.S.rows.status}, {'cancelled', 'cancelled', 'cancelled'});
                tc.verifyEmpty(ctx.Errors);
            end
            ran = containers.Map({'n'}, {0});
            P.RunFcn = @(varargin) finished(ran, varargin{:});
            P.StopFcn = @() ran('n') > 0;               % after the 1st
            calculateShares(P);
            tc.verifyEqual({P.X.S.rows.status}, {'ok', 'cancelled', 'cancelled'});
            tc.verifySubstring(strjoin(visibleTexts(P.Shares.Component.Parent), ' '), 'Hesap durduruldu');
            tc.verifyEqual(char(P.ShareButton.Enable), 'on');
            P.StopFcn = @() false;
            calculateShares(P);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyTrue(P.X.S.complete);
            tc.verifyEqual(char(P.ShareButton.Parent.Visible), 'off');
            text = strjoin(visibleTexts(P.Root), newline);
            tc.verifySubstring(text, 'Girdilerin birlikte etkisi');
            tc.verifySubstring(text, 'Toplam fark');
        end

        function testFilesOfThePage(tc)
            % the three buttons of the window (gbd.tools.writePage): the report through the
            % printer of the context, the workbook and the CSV files read back; they follow the
            % page: nothing to write before a comparison, all three after it
            [P, ctx] = page(tc, {diffCase('M4'), diffCase('M4', 'SH_min', 1.3)});
            told = containers.Map({'n'}, {0});
            tc.addTeardown(@delete, addlistener(P, 'ExportsChanged', @(~, ~) noted(told)));
            r = gbd.tools.writePage(P, ctx, 'pdf');
            tc.verifyEqual(r.text('tr'), gbd.ui.str('comparepage_export_none', 'tr'));
            shown(P, true);
            tc.verifyGreaterThan(told('n'), 0);
            tc.verifyEmpty(exportWhy(P));
            folder = char(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            r = gbd.tools.writePage(P, ctx, 'pdf');         % the user gave up
            tc.verifyEmpty(r.file);
            tc.verifyEqual(ctx.SaveAsked, struct('ext', '.pdf', 'name', 'Neden değişti.pdf'));
            ctx.PdfFcn = @(varargin) deal(false, 'no_edge');
            r = gbd.tools.writePage(P, ctx, 'pdf', fullfile(folder, 'b.pdf'));
            tc.verifyEqual(r.file, fullfile(folder, 'b.html'));
            tc.verifySubstring(fileread(r.file, 'Encoding', 'UTF-8'), gbd.ui.prose(P.X.T.summary_tr, 'html'));
            r = gbd.tools.writePage(P, ctx, 'excel', fullfile(folder, 'c.xlsx'));
            tc.verifyTrue(r.ok);
            [~, diff] = gbd.report.readData(r.file, 'tr', datasets(P));
            tc.verifyEmpty(diff);
            r = gbd.tools.writePage(P, ctx, 'csv', folder);
            tc.verifyTrue(r.ok);
            tc.verifyNotEmpty(dir(fullfile(r.file, '*.csv')));
            tc.verifyEmpty(ctx.Errors);
        end

        function testRelabelAndNoRawIds(tc)
            % every state in both languages: no id, no source form of a symbol, nothing left in
            % the other language
            cases = {{diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300, 'n_prop_rpm', 1300)}, ...
                {diffCase('M4'), diffCase('M4', 'axis_layout', 'offset')}, ...
                {diffCase('M4', 'P_TO_kW', 12000), diffCase('M4')}, {diffCase('M4'), diffCase('M4')}, ...
                {diffCase('M4'), diffCase('M4', 'planet_bearing', 'plain')}};
            for c = cases
                [P, ctx] = page(tc, c{1});
                shown(P, true);
                tc.assertNotEmpty(P.X);
                for lang = {'tr', 'en'}
                    ctx.Lang = lang{1};
                    relabel(P);
                    for s = visibleTexts(P.Root)
                        tc.verifyEmpty(notationLeaks(s{1}), s{1});
                        tc.verifyEmpty(rawIds(s{1}, lang{1}), s{1});
                        tc.verifyFalse(contains(s{1}, 'NaN'), s{1});
                        if strcmp(lang{1}, 'en') && ~contains(s{1}, 'No. ')
                            tc.verifyEmpty(regexp(s{1}, '[ığşİĞŞ]', 'once'), s{1});
                        end
                    end
                end
                tc.verifyEqual(P.CompareButton.Text, 'Compare');
            end
        end

        function testCompareTwoRowsOfTheHistory(tc)
            % the window: two runs, the line under the second, both rows selected in the
            % history; the older one is the old one whatever the order of the clicks
            app = openedWindow(tc);
            compute(app);
            R = toolPage(app, 'design.result');
            tc.verifyEqual(char(R.ChangeLabel.Parent.Visible), 'off');       % no run before it
            setValue(app, 'SH_min', 1.3);
            compute(app);
            tc.assertTrue(app.Result.ok);
            delta = app.History(1).summary.mass - app.History(2).summary.mass;
            tc.verifyEqual(char(R.ChangeLabel.Parent.Visible), 'on');
            tc.verifySubstring(R.ChangeLabel.Text, [gbd.ui.fmt(abs(delta), 'tr', 'Decimals', 2) ' kg']);
            press(R.ChangeButton);
            tc.verifyEqual(currentTool(app), 'design.compare');
            P = toolPage(app, 'design.compare');
            tc.verifyEqual(P.X.D.masses(end).delta, delta, 'AbsTol', 1e-9);
            openTool(app, 'design.history');
            H = toolPage(app, 'design.history');
            selectRows(H.HistoryTable, 1);
            tc.verifyEqual(states([H.HistoryLoadButton, H.HistoryCompareButton]), {'on', 'off'});
            selectRows(H.HistoryTable, [2 1]);
            tc.verifyEqual(states([H.HistoryLoadButton, H.HistoryShowButton, H.HistoryDeleteButton, ...
                H.HistoryCompareButton]), {'off', 'off', 'off', 'on'});
            press(H.HistoryCompareButton);
            tc.verifyEqual(currentTool(app), 'design.compare');
            tc.verifyEqual(P.X.D.masses(end).delta, delta, 'AbsTol', 1e-9);
            % a run that is gone takes its comparison with it
            deleteHistoryEntry(app, 2);
            tc.verifyEmpty(P.X);
            tc.verifyEqual(char(R.ChangeLabel.Parent.Visible), 'off');
            tc.verifyEmpty(app.LastError);
        end

        function testHistoryFileKeepsTheDigest(tc)
            % a second session: the digest and the time come from the file, the result is
            % calculated again; a file of an earlier version opens without them
            file = fullfile(char(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder), 'history.mat');
            app = openedWindow(tc, 'HistoryFile', file);
            compute(app);
            setValue(app, 'SH_min', 1.3);
            compute(app);
            tc.verifyGreaterThan(app.History(1).seconds, 0);
            d = dir(file);
            tc.verifyLessThan(d.bytes, 120e3);
            other = GearboxDesigner('Visible', 'off', 'HistoryFile', file);
            tc.addTeardown(@delete, other);
            tc.verifyEqual(other.History(1).digest, app.History(1).digest);
            tc.verifyEqual(other.History(1).seconds, app.History(1).seconds);
            tc.verifyEmpty(other.History(1).result);
            openTool(other, 'design.compare');
            P = toolPage(other, 'design.compare');
            inputs = inputState(other);
            compareNow(P);
            tc.verifyTrue(P.X.full);
            tc.verifyNotEmpty(other.History(2).result);
            tc.verifyEqual(inputState(other), inputs);          % the design of the window is not touched
            tc.verifyEmpty(other.Result);
            S = load(file);
            tc.verifyFalse(isfield(S.history, 'result'));
            history = rmfield(S.history, {'digest', 'seconds'});
            history(1).inputs.values.no_longer = 5;
            save(file, 'history');
            third = GearboxDesigner('Visible', 'off', 'HistoryFile', file);
            tc.addTeardown(@delete, third);
            tc.verifyEqual(height(historyTable(third)), 2);
            tc.verifyEmpty(third.History(1).digest);
            openTool(third, 'design.compare');
            compareNow(toolPage(third, 'design.compare'));
            tc.verifyTrue(toolPage(third, 'design.compare').X.full);
            tc.verifyNotEmpty(third.History(1).digest);
            tc.verifyEmpty(third.LastError);
        end
    end
end

function [P, ctx] = page(tc, runs)
% The page on a stand-in of the window with the runs, the last one the newest.
ctx = HistoryStubContext();
for r = runs
    add(ctx, r{1});
end
fig = uifigure('Visible', 'off', 'Position', [60 60 1200 800]);
tc.addTeardown(@delete, fig);
g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
P = gbd.tools.design.ComparePage(uipanel(g, 'BorderType', 'none'), ctx);
end

function app = openedWindow(tc, varargin)
% A window with the inputs of diffCase 'M4'.
app = GearboxDesigner('Visible', 'off', varargin{:});
tc.addTeardown(@delete, app);
enterStudy(app);
for c = {'axis_layout', 'coaxial'; 'architecture', 'auto'; 'n_out_rpm', 9000; 'n_prop_rpm', 1500}'
    setValue(app, c{:});
end
end

function res = counted(calls, varargin)
calls('n') = calls('n') + 1; %#ok<NASGU> a handle: the test reads it
res = gbd.run(varargin{:});
end

function res = finished(ran, varargin)
% A run of the search, counted once it is done.
res = gbd.run(varargin{:});
ran('n') = ran('n') + 1; %#ok<NASGU> a handle
end

function tf = after(asked, n)
% True from the call after the n-th on.
asked('n') = asked('n') + 1; %#ok<NASGU> a handle
tf = asked('n') > n;
end

function noted(calls)
calls('n') = calls('n') + 1;
end

function selectRows(t, r)
t.Selection = r;
t.SelectionChangedFcn(t, struct('Selection', r));
end

function s = states(h)
s = arrayfun(@(x) char(x.Enable), h, 'UniformOutput', false);
end

function press(h)
h.ButtonPushedFcn(h, []);
end
