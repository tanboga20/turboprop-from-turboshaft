classdef CadEditPageTest < matlab.unittest.TestCase
    %CADEDITPAGETEST The page of the part editor (gbd.tools.cad.EditPage) in a hidden window,
    %   with a stand-in for the shell (StubContext) and the parts of editParts as its plan.

    properties
        ctx
        page
    end

    methods (TestMethodSetup)
        function open(tc)
            tc.ctx = StubContext();
            tc.ctx.Result = struct('ok', true, 'arch', 'M1');
            tc.page = pageOf(tc);
        end
    end

    methods (Test)
        function testPartsAndListOfTheDesign(tc)
            P = tc.page;
            tc.verifyEqual(P.PartList.Items, {'Ara mil', 'Planet pimi', 'Pinyon', 'Çark', 'Güneş dişli', 'Planet dişli'});
            tc.verifyEqual(P.Part.id, 'mid_shaft');
            % the operations stand under their step, the bore at the end
            names = strtrim(P.ItemTable.Data(:, 1));
            tc.verifyEqual(names(1:5), {'Kademe 1'; 'Pah 7'; 'Yuvarlatma 8'; 'Kademe 2'; 'Kademe 3'});
            tc.verifyEqual(names{end}, 'Delik 6');
            tc.verifyEqual(unique(P.ItemTable.Data(:, 5)), {'Uygun'});
            tc.verifyEqual(P.ItemTable.Data{1, 3}, 'Ø50 × 22 mm');
            tc.verifySubstring(P.MassLabel.Text, gbd.ui.fmt(P.Part.mass_kg, 'tr'));
            tc.verifyEmpty(P.Warnings.rows());
            tc.verifyFalse(logical(P.Buttons.strength.Visible));
            tc.verifyFalse(logical(P.Buttons.reset.Enable));
            tc.verifyNotEmpty(findobj(P.Axes, 'Tag', 'section'));
            tc.verifyEmpty(tc.ctx.Inputs.keys());                    % looking changes nothing
            for id = {P.Plan.parts.id}
                choosePart(P, id{1});
                tc.verifyEqual(P.PartList.Value, id{1});
                tc.verifyEmpty(P.Warnings.rows(), id{1});
            end
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testEditIsDrawnCheckedAndKept(tc)
            P = tc.page;
            select(P, 'step3');
            tc.verifyEqual(P.Fields.d.Value, '50');
            setField(P, 'd', '45,5');
            tc.verifyEqual(P.E.items(3).d, 45.5);
            tc.verifyEqual(findobj(P.Axes, 'Tag', 'size.step3').String, 'Ø45,5');
            tc.verifyNotEmpty(findobj(P.Axes, 'Tag', 'mark.step3'));
            tc.verifySubstring(P.MassLabel.Text, 'Kademe 3 Ø50 → Ø45,5');
            tc.verifyEqual(P.Differences.Data, {'Kademe 3', 'Çap', '50 mm', '45,5 mm'});
            % the design's part stays; the list is in the inputs of the tool, for the project
            tc.verifyEqual(P.Part, tc.partOf('mid_shaft'));
            S = tc.ctx.toolInputs('cad.partedit');
            tc.verifyEqual(S.part, 'mid_shaft');
            tc.verifyEqual(gbd.cad.edit.load(S, P.Part), P.E);
            tc.verifyEqual(P.State, 'edited');
            % a text that is no number is refused in red, the value stays
            setField(P, 'd', 'kalın');
            tc.verifySubstring(P.Message.Text, 'kalın');
            tc.verifyEqual(P.E.items(3).d, 45.5);
            tc.verifyEqual(P.Fields.d.Value, '45,5');
            % a blank one is an error on its item
            setField(P, 'd', '');
            tc.verifyEqual(P.W(1).field, 'step3');
            tc.verifyEqual(P.ItemTable.Data{strcmp(strtrim(P.ItemTable.Data(:, 1)), 'Kademe 3'), 5}, 'Hata');
            tc.verifyEqual(P.MassLabel.Text, gbd.ui.str('cadedit_mass_none', 'tr'));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testLengthsKeepTheWhole(tc)
            P = tc.page;
            select(P, 'step1');
            setField(P, 'L', '23');
            tc.verifyEqual([P.E.items(1:2).L], [23 5.25], 'AbsTol', 1e-9);
            P.KeepLength.Value = false;
            setField(P, 'L', '30');
            tc.verifyEqual([P.E.items(1:2).L], [30 5.25], 'AbsTol', 1e-9);
            tc.verifyTrue(any(strcmp({P.W.code}, 'length')));
        end

        function testAddDeleteMoveUndo(tc)
            P = tc.page;
            select(P, 'step3');
            P.TypeList.Value = 'keyway';
            press(P.Buttons.add);
            tc.verifyEqual(P.Selected, 'keyway13');
            tc.verifyEqual(P.Fields.b.Value, '14');
            tc.verifyEqual(P.Fields.on.Value, 'step3');
            tc.verifyEqual(P.Fields.form.Items, {'A: yuvarlak uçlu', 'B: düz uçlu'});
            h = findobj(P.Axes, 'Tag', 'selected.keyway13');
            tc.verifySubstring(h.String, 'Kama kanalı 13: 14 × 5,5 × 90 mm');
            press(P.Buttons.remove);
            tc.verifyFalse(any(strcmp({P.E.items.id}, 'keyway13')));
            tc.verifyEmpty(tc.ctx.toolInputs('cad.partedit'));       % as designed again: not kept
            press(P.Buttons.undo);
            tc.verifyTrue(any(strcmp({P.E.items.id}, 'keyway13')));
            press(P.Buttons.redo);
            tc.verifyFalse(any(strcmp({P.E.items.id}, 'keyway13')));
            tc.verifyFalse(logical(P.Buttons.redo.Enable));
            select(P, 'step1');
            tc.verifyFalse(logical(P.Buttons.up.Enable));
            press(P.Buttons.down);
            tc.verifyEqual({P.E.items(1:2).id}, {'step2', 'step1'});
            % each part has its own steps back
            choosePart(P, 'planet_pin');
            tc.verifyFalse(logical(P.Buttons.undo.Enable));
            choosePart(P, 'mid_shaft');
            tc.verifyTrue(logical(P.Buttons.undo.Enable));
            % back to the design, once confirmed
            tc.ctx.Confirm = false;
            press(P.Buttons.reset);
            tc.verifyEqual(P.State, 'edited');
            tc.ctx.Confirm = true;
            press(P.Buttons.reset);
            tc.verifyEqual(P.State, 'none');
            tc.verifyEmpty(tc.ctx.toolInputs('cad.partedit'));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testEveryKindCanBeAdded(tc)
            P = tc.page;
            for id = {'mid_shaft', 'planet_pin', 'pinion', 'gear', 'sun', 'planet'}
                choosePart(P, id{1});
                tc.verifyFalse(any(ismember({'bore', 'teeth', 'gear'}, P.TypeList.ItemsData)));  % one is enough
                for type = P.TypeList.ItemsData
                    addItem(P, type{1});
                    tc.verifyTrue(startsWith(P.Selected, type{1}), [id{1} ' ' type{1}]);
                    press(P.Buttons.undo);
                end
            end
            % a solid pin can be bored
            pin = gbd.cad.part.pin('planet_pin', 28, 60, 0, struct('b', 40));
            P = pageOf(tc, @(~) struct('parts', pin));
            tc.verifyTrue(any(strcmp(P.TypeList.ItemsData, 'bore')));
            addItem(P, 'bore');
            tc.verifyEqual(P.Fields.d.Value, '14');
            tc.verifyFalse(any(strcmp(P.TypeList.ItemsData, 'bore')));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testWarningLeadsToItsItem(tc)
            P = tc.page;
            select(P, 'step3');
            setField(P, 'd', 45);
            select(P, 'bore6');
            k = find(strcmp({P.W.code}, 'strength'));
            rows = P.Warnings.rows();
            tc.verifyEqual(rows{k, 4}, 'Kademe 3');
            tc.verifyTrue(all(cellfun(@isempty, cellstr(P.Note.Text))));
            click(P.Warnings, k);
            tc.verifyEqual(P.Selected, 'step3');
            tc.verifySubstring(strjoin(cellstr(P.Note.Text)), [P.W(k).msg_tr ' ' P.W(k).action_tr]);
            tc.verifyFalse(focusField(P, 'step99'));
            % the way to the page that checks the strength of the part
            tc.verifyTrue(logical(P.Buttons.strength.Visible));
            press(P.Buttons.strength);
            tc.verifyEqual(tc.ctx.Opened, 'calc.shaft');
            choosePart(P, 'gear');
            select(P, 'rim4');
            setField(P, 't', 5);
            press(P.Buttons.strength);
            tc.verifyEqual(tc.ctx.Opened, 'calc.gearpair');
        end

        function testANewPageAndAProjectShowTheList(tc)
            P = tc.page;
            choosePart(P, 'gear');
            addItem(P, 'holes');
            E = P.E;
            Q = pageOf(tc);
            tc.verifyEqual(Q.Part.id, 'gear');
            tc.verifyEqual(Q.E, E);
            % a project opened: the context has its inputs, the page reads them
            S = tc.ctx.toolInputs('cad.partedit');
            tc.ctx.Inputs.remove('cad.partedit');
            setInputs(Q, []);
            tc.verifyEqual(Q.State, 'none');
            tc.ctx.setToolInputs('cad.partedit', S);
            setInputs(Q, S);
            tc.verifyEqual(Q.E, E);
        end

        function testChangedDesignSaysSo(tc)
            P = tc.page;
            select(P, 'step3');
            setField(P, 'd', 55);
            tc.ctx.Stale = true;
            designChanged(P);
            tc.verifyEqual(P.Selected, 'step3');                     % the item stays selected
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('cadedit_state_stale', 'tr'));
            tc.ctx.Stale = false;
            % the same part 2 mm thicker: the list stays and is called outdated
            parts = editParts();
            parts(1) = gbd.cad.part.shaft('mid_shaft', struct('d_o', 52, 'd_i', 30, 'stations', ...
                struct('z0', {0, 150}, 'z1', {22, 176}, 'role', 'journal', 'D_brg', {100, 120})));
            P = pageOf(tc, @(~) struct('parts', parts));
            tc.verifyEqual(P.State, 'outdated');
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('cadedit_state_outdated', 'tr'));
            tc.verifyEqual(P.E.items(3).d, 55);
            % hidden, the page waits with the plan until it is opened
            n = containers.Map('n', 0);
            P = pageOf(tc, @(~) counted(n, parts));
            shown(P, false);
            designChanged(P);
            designChanged(P);
            tc.verifyEqual(n('n'), 1);
            shown(P, true);
            tc.verifyEqual(n('n'), 2);
        end

        function testNoDesign(tc)
            tc.ctx.Result = [];
            designChanged(tc.page);
            tc.verifyEqual(tc.page.StateLabel.Text, gbd.ui.str('cadedit_no_design', 'tr'));
            tc.verifyFalse(logical(tc.page.Work.Visible));
            tc.verifyTrue(logical(tc.page.Buttons.design.Visible));
            press(tc.page.Buttons.design);
            tc.verifyEqual(tc.ctx.Opened, 'design.engine');
            relabel(tc.page);
            % a plan that fails goes to the shell, the page says there is nothing to edit
            tc.ctx.Result = struct('ok', true, 'arch', 'M1');
            P = pageOf(tc, @noPlan);
            tc.verifyEqual(tc.ctx.Errors{1}.identifier, 'test:plan');
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('cadedit_no_design', 'tr'));
        end

        function testPlanOfARealDesign(tc)
            % without a plan of its own the page takes that of the design shown
            tc.ctx.Result = designCase('M4');
            f = uifigure('Visible', 'off');
            tc.addTeardown(@() delete(f));
            P = gbd.tools.cad.EditPage(uipanel(f), tc.ctx);
            plan = gbd.cad.partPlan(tc.ctx.Result);
            ids = {plan.parts.id};                  % the quill only where the sun is not cut on it
            tc.verifyEqual(P.PartList.ItemsData, ids(ismember(ids, {'quill', 'sun', 'planet', 'planet_pin', 'prop_shaft'})));
            tc.verifyGreaterThanOrEqual(numel(P.PartList.ItemsData), 4);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testBothLanguagesWithoutRawIds(tc)
            P = tc.page;
            for lang = {'en', 'tr'}
                tc.ctx.Lang = lang{1};
                relabel(P);
                for id = {'mid_shaft', 'gear'}
                    choosePart(P, id{1});
                    for type = P.TypeList.ItemsData
                        addItem(P, type{1});
                        for s = visibleTexts(P.Root)
                            tc.verifyEmpty(notationLeaks(s{1}), s{1});
                            tc.verifyEmpty(regexp(s{1}, 'cadedit|NaN|%s', 'match'), s{1});
                        end
                        press(P.Buttons.undo);
                    end
                end
            end
            tc.ctx.Lang = 'en';
            relabel(P);
            choosePart(P, 'mid_shaft');
            tc.verifyEqual(P.Buttons.add.Text, 'Add');
            tc.verifyEqual(P.ItemTable.Data{1, 1}, 'Step 1');
            tc.verifyEqual(P.ItemTable.ColumnName{1}, 'Item');
            tc.verifySubstring(strjoin(P.PartList.Items), 'Intermediate shaft');
            select(P, 'step1');
            setField(P, 'L', '23.5');
            tc.verifyEqual(P.E.items(1).L, 23.5);
            tc.verifyEmpty(tc.ctx.Errors);
        end
    end

    methods
        function p = partOf(~, id)
            P = editParts();
            p = P(strcmp({P.id}, id));
        end
    end
end

function P = pageOf(tc, planFcn)
% The page in a hidden window of its own.
if nargin < 2
    planFcn = @(~) struct('parts', editParts());
end
f = uifigure('Visible', 'off', 'Position', [50 50 1300 850]);
tc.addTeardown(@() delete(f));
g = uigridlayout(f, [1 1], 'Padding', [0 0 0 0]);
P = gbd.tools.cad.EditPage(uipanel(g, 'BorderType', 'none'), tc.ctx, planFcn);
end

function press(b)
b.ButtonPushedFcn(b, []);
end

function plan = noPlan(~)
plan = [];
error('test:plan', 'no plan');
end

function plan = counted(n, parts)
n('n') = n('n') + 1;
plan = struct('parts', parts);
end
