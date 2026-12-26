classdef CadAgbPagesTest < matlab.unittest.TestCase
    %CADAGBPAGESTEST The accessory gearbox on the CAD pages (gbd.tools.cad): its parts among those
    %   of the reducer once it is calculated, a line that says so while it is not, and a job with
    %   its scripts. In a hidden window with a stand-in for the shell; CATIA is never asked.

    methods (Test)
        function testPartsOfBothGearboxes(tc)
            res = agbDesign('study_t700');
            P0 = gbd.cad.partPlan(res, struct('agb', true, 'lube', true));     % the page draws the oil system too
            ctx = StubContext();
            ctx.Result = res;
            P = gbd.tools.cad.PartsPage(panelOf(tc), ctx, struct('probe', @(~) noCatia()));
            tc.verifyEqual(size(P.PartTable.Data, 1), numel(P0.parts));
            tc.verifyTrue(any(contains(P.PartTable.Data(:, 3), 'Aksesuar kutusunun kapağı')));
            tc.verifySubstring(P.TotalsLabel.Text, ['Aksesuar dişli kutusu ', ...
                gbd.ui.fmt(gbd.agb.drawn(res, res.agb).total, 'tr', 'Significant', 3), ' kg']);    % the number of its own page
            tc.verifyFalse(contains(P.TotalsLabel.Text, 'NaN'));
            tc.verifyFalse(logical(P.BoxNote.Visible));
            S = state(P);
            tc.verifyEqual(S.Plan.mass.cad_kg, P0.mass.cad_kg, 'RelTol', 1e-12);
            % the box leaves with its result
            ctx.Result = rmfield(res, 'agb');
            designChanged(P);
            tc.verifyFalse(any(contains(P.PartTable.Data(:, 3), 'Aksesuar kutusu')));
            tc.verifyTrue(logical(P.BoxNote.Visible));
            tc.verifySubstring(P.BoxNote.Text, 'henüz hesaplanmadı');
            w = P.W(strcmp({P.W.code}, 'agb_missing'));
            tc.verifyEqual({w.field, w.severity}, {'page.design.agb', 'info'});
            focusField(P, w.field);
            tc.verifyEqual(ctx.Opened, 'design.agb');
            ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(P.BoxNote.Text, 'has not been calculated yet');
            tc.verifyEmpty(ctx.Errors);
        end

        function testJobHoldsBothGearboxes(tc)
            % the folder of a job: a script for every part and the three products
            [res, P0] = agbDesign('study_t700');
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            J = gbd.cad.writeJob(P0, f);
            tc.addTeardown(@() gbd.cad.clearStage(J));
            tc.verifyEqual(nnz(strcmp({J.scripts.kind}, 'part')), numel(P0.parts));
            tc.verifyEqual(nnz(strcmp({J.scripts.kind}, 'assembly')), 4);
            % as it comes back from job.json it gives the same products
            K = jsondecode(fileread(fullfile(J.user, 'job.json'), 'Encoding', 'UTF-8'));
            [A, A0] = deal(gbd.cad.assemblyPlan(K.plan), gbd.cad.assemblyPlan(P0));
            tc.verifyEqual({A.normal.instances.name}, {A0.normal.instances.name});
            tc.verifyEqual([A.normal.constraints.value], [A0.normal.constraints.value], 'AbsTol', 1e-9);
            tc.verifyEqual(reshape([A.motion.joints.speed], 1, []), [A0.motion.joints.speed], 'RelTol', 1e-9);
            % the list for ANSYS has every part, a bought one without a material and with a note
            csv = fileread(fullfile(J.user, 'ANSYS', 'parca-malzeme.csv'), 'Encoding', 'UTF-8');
            tc.verifyTrue(contains(csv, P0.parts(strcmp({P0.parts.id}, 'agb_base')).file));
            row = strsplit(csv, newline);
            unit = P0.parts(strcmp({P0.parts.id}, 'agb_unit_generator'));
            row = strsplit(strtrim(row{startsWith(row, [unit.partNo ';'])}), ';', 'CollapseDelimiters', false);
            tc.verifyEqual(row([4:10 12]), repmat({''}, 1, 8));
            tc.verifyEqual(row{13}, gbd.ui.str('cadmaterial_bought_note', 'tr'));
            % and the steps of the assembly can be told
            S = gbd.cad.assemblySequence(P0);
            I = gbd.cad.assemblyStepInfo(S, P0, res);
            tc.verifyNumElements(I, numel(S));
            text = [{I.title_tr}, {I.title_en}];
            tc.verifyFalse(any(cellfun(@isempty, text)));
            k = find(arrayfun(@(s) strcmp(s.kind, 'join') && strcmp(s.parts{1}, 'agb_base'), S));
            tc.verifyNumElements(k, 1);
            tc.verifySubstring(strjoin({I(k).facts.value_en}), P0.layout.agb.mount.thread);
        end

        function testOtherPagesSeeTheReducerAlone(tc)
            [res, P0] = agbDesign('study_t700');
            Q = gbd.cad.agb.without(P0);
            alone = gbd.cad.partPlan(res);
            tc.verifyEqual({Q.parts.id}, {alone.parts.id});
            tc.verifyEqual({Q.layout.hardware.id}, {alone.layout.hardware.id});
            tc.verifyEqual({Q.layout.seats.part}, {alone.layout.seats.part});
            tc.verifyFalse(isfield(Q.layout, 'agb'));
            tc.verifyTrue(isequaln(gbd.cad.agb.without(alone), alone));
        end
    end
end

function c = noCatia()
c = struct('state', 'not_running', 'version', '', 'msg_tr', 'CATIA V5 açık değil.', 'msg_en', 'CATIA V5 is not open.', ...
    'action_tr', '', 'action_en', '');
end

function p = panelOf(tc)
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
end
