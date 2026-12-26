classdef DrwToolTest < matlab.unittest.TestCase
    %DRWTOOLTEST The page Drawings (gbd.tools.cad.DrawingsPage) and the sheets it keeps
    %   (DrawingState), in a hidden window with a stand-in for the shell (StubContext). CATIA is
    %   never asked: the look for it and the run of a job are stand-ins.

    properties
        ctx
        folder
    end

    methods (TestMethodSetup)
        function open(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.folder = f.Folder;
            tc.ctx = StubContext();
            tc.ctx.Result = designCase('M1');
            tc.ctx.OutputFolder = fullfile(tc.folder, 'Çıktı');
            mkdir(tc.ctx.OutputFolder);
        end
    end

    methods (Test)
        function testCatalogListsTheDrawingsTool(tc)
            T = gbd.tools.catalog();
            e = T(strcmp({T.id}, 'cad.drawings'));
            tc.assertNumElements(e, 1);
            tc.verifyEqual(func2str(e.build), 'gbd.tools.cad.DrawingsPage');
        end

        function testSheetListAndPreview(tc)
            P = page(tc);
            parts = state(P).All.parts;
            made = arrayfun(@(p) gbd.cad.drw.hasSheet(p), parts);
            data = P.SheetTable.Data;
            tc.verifyEqual(data(:, 1), [{parts(made).file}, {'RGB-montaj'}].', 'one sheet a part, then the assembly');
            tc.verifyEqual(data(:, 2).', [{parts(made).name_tr}, data(end, 2)]);
            % only the chosen sheet is planned; the others show it
            tc.verifyEqual(P.Chosen, data{1, 1});
            tc.verifyMatches(data{1, 3}, '^A[0-4]$');
            tc.verifyMatches(data{1, 4}, '^\d+:\d+$');
            tc.verifyEqual(unique(data(2:end, 3)), {'…'});
            n = numel(findall(P.Axes, 'Type', 'text'));
            tc.verifyGreaterThan(n, 20);
            % another one
            P.SheetTable.SelectionChangedFcn(P.SheetTable, struct('Selection', 2));
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual(P.Chosen, data{2, 1});
            tc.verifyMatches(P.SheetTable.Data{2, 3}, '^A[0-4]$');
            tc.verifySubstring(P.PartLabel.Text, data{2, 1});
            % the assembly has no proposals
            tc.verifyTrue(choose(P, 'RGB-montaj'));
            tc.verifyEmpty(P.ProposalTable.Data);
            tc.verifyFalse(logical(P.NoRuleTable.Visible));
            tc.verifyFalse(choose(P, 'RGB-99-999'));
            % the rest one by one
            k = 1;
            while planNext(P)
                k = k + 1;
                tc.assertLessThan(k, size(data, 1));
            end
            tc.verifyFalse(any(strcmp(P.SheetTable.Data(:, 3), '…')));
        end

        function testNoSheetIsPlannedForADesignThatIsGone(tc)
            % The timer behind the page can come between the end of one result and the next one.
            P = page(tc);
            tc.assertTrue(planNext(P));
            before = P.SheetTable.Data;
            setToolResult(tc.ctx, 'cad.parts', []);      % the parts of the old result go first
            tc.verifyFalse(planNext(P));
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual(P.SheetTable.Data, before);
        end

        function testNoSheetOfTheAssemblyWithoutAllParts(tc)
            S = gbd.tools.cad.JobState.of(tc.ctx);
            designChanged(S, tc.ctx);
            setIncluded(S, tc.ctx, S.All.parts(1).id, false);
            P = page(tc);
            tc.verifyFalse(any(strcmp(P.SheetTable.Data(:, 1), 'RGB-montaj')));
            tc.verifyFalse(any(strcmp(P.SheetTable.Data(:, 1), S.All.parts(1).file)));
            tc.verifyTrue(logical(P.SheetNote.Visible));
        end

        function testOverrideSavedInTheProject(tc)
            P = page(tc);
            [r, key] = frameOf(P);
            typed(P, r, 3, '0,05');
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual(P.Rows(r).item.value_mm, 0.05);
            tc.verifyEqual(P.ProposalTable.Data(r, [3 6]), {'0,05', 'Sen'});
            typed(P, r, 4, 'a');
            tc.verifyEqual(P.ProposalTable.Data{r, 4}, 'A');
            in = tc.ctx.toolInputs('cad.drawings');
            tc.verifyEqual(in.overrides.key, {key});
            % through a project file into another window
            tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
            tools('cad.drawings') = struct('inputs', in);
            Q = gbd.project.decode(gbd.project.encode(struct('schema', 'rgbproj', 'version', 1, 'units', 'SI-mm', ...
                'language', 'tr', 'design', struct('inputs', struct()), 'tools', tools, ...
                'ui', struct('lastTool', 'cad.drawings'))));
            other = StubContext();
            other.Result = tc.ctx.Result;
            other.setToolInputs('cad.drawings', Q.tools('cad.drawings').inputs);
            P = page(tc, other);
            tc.verifyEqual(P.Rows(r).key, key);
            tc.verifyEqual(P.ProposalTable.Data(r, [3 4 6]), {'0,05', 'A', 'Sen'});
        end

        function testOnlyTheSheetOfTheChangeIsPlannedAnew(tc)
            P = page(tc);
            [ids, first] = deal(P.SheetTable.Data(:, 1), P.Chosen);
            choose(P, ids{2});
            S = gbd.tools.cad.DrawingState.of(tc.ctx);
            [r, ~] = frameOf(P);
            typed(P, r, 3, '0.05');
            tc.verifyTrue(isPlanned(S, first));
            choose(P, first);
            [r, ~] = frameOf(P);
            change(S, tc.ctx, P.Rows(r).key, 'value_mm', 0.05);
            tc.verifyFalse(isPlanned(S, first));
            tc.verifyTrue(isPlanned(S, ids{2}));
        end

        function testInvalidOverrideShownOnItsRow(tc)
            P = page(tc);
            [r, key] = frameOf(P);
            old = P.ProposalTable.Data(r, 3);
            typed(P, r, 3, '99');                                    % no tolerance is above 10 mm
            W = P.W(strcmp({P.W.field}, key));
            tc.assertNumElements(W, 1);
            tc.verifyEqual(W.code, 'frame_value');
            tc.verifyTrue(P.Rows(r).wrong);
            tc.verifyEqual(P.ProposalTable.Data(r, 3), old, 'the value of the rule stays');
            % a click on the warning leads back to the row
            P.Tabs.SelectedTab = P.Tabs.Children(1);
            P.ProposalTable.Selection = [];
            tc.verifyTrue(focusField(P, key));
            tc.verifyEqual(P.ProposalTable.Selection, r);
            % no number: nothing changes
            typed(P, r, 3, 'abc');
            tc.verifySubstring(P.Message.Text, 'abc');
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testRemovedProposalStaysInTheList(tc)
            P = page(tc);
            [r, key] = frameOf(P);
            n = size(P.ProposalTable.Data, 1);
            typed(P, r, 7, true);
            tc.verifySize(P.ProposalTable.Data, [n 7]);
            at = strcmp({P.Rows.key}, key);
            tc.verifyTrue(P.ProposalTable.Data{at, 7});
            s = gbd.tools.cad.DrawingState.of(tc.ctx).sheet(tc.ctx, P.Chosen);
            tc.verifyFalse(any(strcmp({s.proposals.frames.key}, key)));
            typed(P, find(at), 7, false);
            tc.verifyEmpty(tc.ctx.toolInputs('cad.drawings'), 'as the rule has it again');
        end

        function testResetReturnsToTheRule(tc)
            P = page(tc);
            first = P.ProposalTable.Data;
            [r, key] = frameOf(P);
            typed(P, r, 3, '0,05');
            fit = find(strcmp({P.Rows.list}, 'surfaces'), 1);
            typed(P, fit, 3, '0,2');
            tc.verifyTrue(logical(P.Buttons.reset_row.Enable));
            focusField(P, key);
            resetRow(P);
            tc.verifyEqual(P.ProposalTable.Data(r, :), first(r, :));
            tc.verifyNotEqual(P.ProposalTable.Data(fit, 3), first(fit, 3));
            tc.ctx.Confirm = false;
            resetAll(P);
            tc.verifyNotEqual(P.ProposalTable.Data(fit, 3), first(fit, 3));
            tc.ctx.Confirm = true;
            resetAll(P);
            tc.verifyEqual(P.ProposalTable.Data, first);
            tc.verifyEmpty(tc.ctx.toolInputs('cad.drawings'));
            tc.verifyFalse(logical(P.Buttons.reset_all.Enable));
        end

        function testCoverageTableListsTheLimits(tc)
            K = gbd.tools.cad.DrawingsPage.coverage();
            tc.verifyEqual(numel(unique({K.id})), numel(K));
            state = @(id) K(strcmp({K.id}, id)).state;
            tc.verifyEqual({state('notes3d'), state('oil'), state('frames')}, {'unsupported', 'unsupported', 'partial'});
            for k = K
                for s = {k.item_tr, k.item_en, k.reason_tr, k.reason_en}
                    tc.verifyNotEmpty(strtrim(s{1}), k.id);
                end
            end
            tc.verifySize(rows(page(tc).Coverage), [numel(K) 3]);
        end

        function testNoRuleListVisible(tc)
            % the planet carrier has surfaces the rules do not know
            P = page(tc);
            found = false;
            for id = P.SheetTable.Data(:, 1).'
                choose(P, id{1});
                s = gbd.tools.cad.DrawingState.of(tc.ctx).sheet(tc.ctx, id{1});
                n = 0;
                if isfield(s.proposals, 'noRule')
                    n = numel(s.proposals.noRule);
                end
                tc.verifySize(P.NoRuleTable.Data, [n 2], id{1});
                tc.verifyEqual(logical(P.NoRuleTable.Visible), n > 0, id{1});
                found = found || n > 0;
                if found && n == 0
                    break
                end
            end
            tc.verifyTrue(found);
        end

        function testLanguageOfSheetsSwitches(tc)
            P = page(tc);
            word = @(w) any(contains(string({findall(P.Axes, 'Type', 'text').String}), w));
            tc.verifyTrue(word('Ölçek'));
            P.LanguageField.ValueChangedFcn(P.LanguageField, struct('Value', 'en'));
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyTrue(word('Scale'));
            tc.verifyFalse(word('Ölçek'));
            tc.verifyEqual(P.LanguageField.Value, 'en');
            tc.verifyEqual(P.LanguageField.Items, {'Türkçe', 'İngilizce'}, 'the page stays Turkish');
            % the revision
            P.RevisionField.ValueChangedFcn(P.RevisionField, struct('Value', 'b'));
            tc.verifyEqual(P.RevisionField.Value, 'B');
            P.RevisionField.ValueChangedFcn(P.RevisionField, struct('Value', 'B-2'));
            tc.verifyEqual(P.RevisionField.Value, 'B');
            tc.verifySubstring(P.Message.Text, 'B-2');
            tc.verifyEqual(tc.ctx.toolInputs('cad.drawings'), struct('lang', 'en', 'revision', 'B'));
        end

        function testPreviewAsPdf(tc)
            P = page(tc);
            tc.ctx.SaveFile = fullfile(tc.folder, 'pafta.pdf');
            savePdf(P);
            tc.verifyEqual(tc.ctx.SaveAsked.ext, '.pdf');
            tc.verifySubstring(tc.ctx.SaveAsked.name, P.Chosen);
            tc.verifyTrue(isfile(tc.ctx.SaveFile));
        end

        function testRunButtonDisabledWithoutCatia(tc)
            P = page(tc);
            shown(P, true);
            tc.verifyFalse(logical(P.Buttons.run.Enable));
            tc.verifyTrue(logical(P.Buttons.write.Enable));
            P = page(tc, tc.ctx, struct('probe', @(o) link('connected')));
            shown(P, true);
            tc.verifyTrue(logical(P.Buttons.run.Enable));
        end

        function testScriptsAreAddedToTheJob(tc)
            P = page(tc);
            id = P.Chosen;
            tc.verifyTrue(writeScripts(P));                          % the parts first, there is no job yet
            tc.verifyEmpty(tc.ctx.Errors);
            J = state(P).Job;
            drawing = J.scripts(strcmp({J.scripts.kind}, 'drawing'));
            tc.verifyEqual({drawing.partId}, {['drawing_' id]});
            tc.verifyTrue(isfile(fullfile(J.user, 'Betikler', [id '-resim.wsf'])));
            tc.verifyEqual(P.SheetTable.Data{1, 5}, 'Çizilmedi');
            tc.verifyEqual(P.SheetTable.Data{2, 5}, '—');
            % once more: nothing to do; after a change: written again
            tc.verifyTrue(writeScripts(P));
            tc.verifySubstring(P.Message.Text, 'değişmemiş');
            r = frameOf(P);
            typed(P, r, 3, '0,05');
            tc.verifyEqual(P.SheetTable.Data{1, 5}, 'Eski');
            tc.verifyTrue(writeScripts(P));
            tc.verifyEqual(P.SheetTable.Data{1, 5}, 'Çizilmedi');
            tc.verifyEqual(state(P).Job.user, J.user, 'the same job');
            % a job that another version of the app wrote: one sentence, no script and no error
            for f = fullfile({J.user, J.stage}, 'Betikler', 'catlib.vbs')
                gbd.io.writeAtomic(f{1}, 'x = 1');
            end
            typed(P, frameOf(P), 3, '0,07');
            tc.verifyFalse(writeScripts(P));
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual(P.Message.Text, gbd.ui.str('cadjob_older', 'tr'));
        end

        function testRunShowsWhatCatiaDrew(tc)
            % the run is a stand-in that writes the reports of a CATIA that drew every sheet
            asked = containers.Map('KeyType', 'char', 'ValueType', 'any');
            P = page(tc, tc.ctx, struct('probe', @(o) link('connected'), 'run', @(J, o) drawnBy(J, o, asked)));
            shown(P, true);
            id = P.Chosen;
            part = state(P).All.parts(strcmp({state(P).All.parts.file}, id)).id;
            press(P.Buttons.run);
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual(sort(asked('only')), sort({['drawing_' id], part}), 'the part and its sheet, nothing else');
            tc.verifyEqual(P.SheetTable.Data{1, 5}, 'Uygun');
            tc.verifySubstring(P.Message.Text, 'Resimler');
            tc.verifySubstring(P.CompareLabel.Text, id);
            tc.verifyGreaterThan(size(rows(P.Checks), 1), 2);
            % a change makes the drawing an old one
            r = frameOf(P);
            typed(P, r, 3, '0,05');
            tc.verifyEqual(P.SheetTable.Data{1, 5}, 'Eski');
            % the sheet of the assembly needs every part
            choose(P, 'RGB-montaj');
            press(P.Buttons.run);
            tc.verifyEmpty(tc.ctx.Errors);
            only = asked('only');
            tc.verifyTrue(all(ismember([{state(P).All.parts.id}, {'assembly', 'drawing_RGB-montaj'}], only)));
            tc.verifyFalse(any(strcmp(only, ['drawing_' id])));
            tc.verifyEqual(P.SheetTable.Data{end, 5}, 'Uygun');
        end

        function testCompareReadsWhatIsThere(tc)
            P = page(tc);
            writeScripts(P);
            compareDrawings(P);
            tc.verifyEqual(P.Message.Text, gbd.ui.str('drawpage_compare_none', 'tr'));
            drawnBy(state(P).Job, struct('only', {{['drawing_' P.Chosen]}}), []);
            press(P.Buttons.compare);
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual(P.SheetTable.Data{1, 5}, 'Uygun');
        end

        function testNoDesignMessage(tc)
            tc.ctx.Result = [];
            P = page(tc);
            tc.verifyFalse(logical(P.Work.Visible));
            tc.verifyTrue(logical(P.DesignButton.Visible));
        end

        function testNoRawIdsOnThePage(tc)
            for lang = {'tr', 'en'}
                tc.ctx.Lang = lang{1};
                P = page(tc);
                shown(P, true);
                relabel(P);
                for id = {P.Chosen, 'RGB-montaj'}
                    choose(P, id{1});
                    for h = findall(P.Tabs, '-property', 'Text').'
                        text = strjoin(cellstr(h.Text));
                        tc.verifyEmpty(regexp(text, '\w+_\w+', 'match', 'once'), text);
                    end
                    for t = {P.SheetTable, P.ProposalTable, P.NoRuleTable}
                        cells = [t{1}.ColumnName(:); t{1}.Data(cellfun(@ischar, t{1}.Data))];
                        for c = reshape(cells, 1, [])
                            tc.verifyEmpty(regexp(c{1}, '\w+_\w+', 'match', 'once'), c{1});
                        end
                    end
                end
                titles = {P.Tabs.Children.Title};
                tc.verifyFalse(any(contains(titles, '_')));
            end
        end
    end
end

% ================================================================ helpers

function P = page(tc, ctx, opts)
% The page with stand-ins for CATIA: not open unless opts says so.
O = struct('probe', @(o) link('not_running'), 'staging', fullfile(tc.folder, 'ara'), 'background', false);
if nargin < 2
    ctx = tc.ctx;
end
if nargin > 2
    for f = fieldnames(opts).'
        O.(f{1}) = opts.(f{1});
    end
end
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
P = gbd.tools.cad.DrawingsPage(uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none'), ctx, O);
tc.addTeardown(@() delete(P));
end

function [r, key] = frameOf(P)
% The first geometrical tolerance of the sheet shown that refers to a datum.
r = find(cellfun(@(d) contains(d, 'A'), P.ProposalTable.Data(:, 4)).', 1);
key = P.Rows(r).key;
end

function typed(P, r, c, value)
P.ProposalTable.CellEditCallback(P.ProposalTable, struct('Indices', [r c], 'NewData', value));
end

function press(b)
b.ButtonPushedFcn(b, []);
end

function c = link(state)
% What gbd.cad.probe says, without a look for CATIA.
if strcmp(state, 'connected')
    msg = gbd.calc.shared.say('cadlink_connected', 'V5 R19 SP4');
    action = {'', ''};
else
    msg = gbd.calc.shared.say(['cadlink_' state]);
    action = gbd.calc.shared.say(['cadlink_' state '_action']);
end
c = struct('state', state, 'version', '', 'msg_tr', msg{1}, 'msg_en', msg{2}, 'action_tr', action{1}, 'action_en', action{2});
end

function R = drawnBy(J, opts, asked)
% The result of gbd.cad.runJob for a CATIA that drew the sheets of opts.only as planned.
if isa(asked, 'containers.Map')             % one without a key counts as empty
    asked('only') = opts.only; %#ok<NASGU>
end
for s = J.scripts(strcmp({J.scripts.kind}, 'drawing') & ismember({J.scripts.partId}, opts.only))
    id = erase(s.partId, 'drawing_');
    sheet = gbd.cad.drw.readSheetFile(fullfile(J.user, 'Resimler', [id '.sheet.tsv']));
    gbd.io.writeAtomic(fullfile(J.user, 'GeriOkuma', [id '.check.csv']), drwCheckReport(gbd.cad.drw.checklist(sheet)));
end
R = struct('job', J, 'compare', [], 'report', [], 'reason_tr', '', 'reason_en', '');
end
