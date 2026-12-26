classdef EngineDataPanelTest < matlab.unittest.TestCase
%ENGINEDATAPANELTEST The engine's own data: the panel under step 1, what a run waits for,
%   and how a project, a comparison and the sensitivity keep what was given and decided.

    properties (Constant)
        % one of each kind: the study, published data in part, an own engine without any
        ENGINES = {'study_t700', 'pt6a_1971', 'custom'}
    end

    methods (Test)
        function testMissingDataStandsFirst(tc)
            order = {'blocks', 'open', 'estimated', 'without', 'known'};
            for lang = {'tr', 'en'}
                T = gbd.ui.str(lang{1});
                for id = tc.ENGINES
                    R = gbd.lib.ownData(registryOf(id{1}), lang{1});
                    [~, at] = ismember({R.group}, order);
                    tc.verifyTrue(issorted(at) && all(at > 0), id{1});
                    for r = R(~strcmp({R.group}, 'known'))
                        what = [lang{1} ' ' id{1} ' ' r.id];
                        tc.verifyNotEmpty(r.effect, what);
                        tc.verifyNotEmpty(r.where, what);
                        tc.verifyTrue(any(strcmp(r.ways, 'enter')), what);
                        tc.verifyTrue(all(isfield(T, strcat('engdata_way_', r.ways))), what);
                        tc.verifyEmpty(regexp([r.now r.effect r.where], '%[sd]', 'once'), what);
                    end
                    for r = R(strcmp({R.group}, 'known'))
                        tc.verifyTrue(isfield(T, ['engdata_origin_' r.origin]), [id{1} ' ' r.id]);
                    end
                end
            end
            tc.verifyEmpty(gbd.lib.ownData(gbd.params.Registry(), 'tr'));      % no engine yet
        end

        function testAnotherEngineGetsNoStudyValue(tc)
            % an own engine: nothing is known but what its own shaft gives, and the mission,
            % the 1P moment and the bearing life hold the run
            R = gbd.lib.ownData(registryOf('custom'), 'en');
            known = R(strcmp({R.group}, 'known'));
            tc.verifyEqual(unique({known.origin}), {'design'});
            tc.verifyEqual(sort({R(strcmp({R.group}, 'blocks')).id}), {'L10_req_h', 'M_1P_Nm', 'mission'});
            for id = {'pt6a_1971', 'custom'}
                R = gbd.lib.ownData(registryOf(id{1}), 'en');
                tc.verifyFalse(any(strcmp({R.origin}, 'study')), id{1});
                tc.verifyFalse(any(contains({R.source}, 'örnek için seçilen')), id{1});
            end
        end

        function testPanelTellsWhatIsNotOfThisEngine(tc)
            % in sight: a value of another engine of the family; the sizes the design finds by
            % itself stand apart from the engine's data; the button of an estimate that still
            % lacks inputs says so
            T = gbd.ui.str('tr');
            [~, P] = panelOf(tc, 'pt6a_1971');
            body = P.DataPanel.Part.Body;
            R = P.DataPanel.Rows;
            family = R(strcmp({R.group}, 'known') & strcmp({R.origin}, 'family'));
            tc.assertNotEmpty(family);
            tc.verifySubstring(body, gbd.ui.esc(sprintf(T.engdata_note_family, strjoin({family.name}, ', '))));
            [~, P] = panelOf(tc, 'custom');
            body = P.DataPanel.Part.Body;
            R = P.DataPanel.Rows;
            own = nnz(strcmp({R.origin}, 'design'));
            tc.verifySubstring(body, gbd.ui.esc(sprintf(T.engdata_group_design, own)));
            tc.verifyEqual(nnz(strcmp({R.group}, 'known')), own);
            tc.verifySubstring(body, gbd.ui.esc(T.engdata_way_lacks));
        end

        function testDecisionsAreTakenAndUndone(tc)
            [ctx, P] = panelOf(tc, 'custom');
            p = P.DataPanel;
            % go on without a value, and back
            take(p, 'n_over_pct', 'without');
            refresh(ctx);
            tc.verifyEqual(ctx.Reg.source('n_over_pct'), gbd.params.decision('without'));
            tc.verifyEqual(groupOf(p, 'n_over_pct'), 'without');
            tc.verifyFalse(any(strcmp({ctx.Reg.missing().id}, 'n_over_pct')) && isempty(ctx.Reg.source('n_over_pct')));
            take(p, 'n_over_pct', 'undo');
            refresh(ctx);
            tc.verifyEqual(ctx.Reg.source('n_over_pct'), '');
            tc.verifyEqual(groupOf(p, 'n_over_pct'), 'open');
            % the usual bearing life, only on a press and with its source
            tc.verifyEmpty(P.Fields.L10_req_h.Value);
            take(p, 'L10_req_h', 'usual');
            refresh(ctx);
            tc.verifyEqual(ctx.Reg.value('L10_req_h'), 8000);
            tc.verifySubstring(ctx.Reg.source('L10_req_h'), 'NASA CR-135192');
            tc.verifyEqual(groupOf(p, 'L10_req_h'), 'known');
            % the choices of the mission and the 1P moment
            take(p, 'mission', 'continuous');
            take(p, 'M_1P_Nm', 'left_out');
            tc.verifyEqual({ctx.Reg.value('mission_mode'), ctx.Reg.value('onep_mode')}, {'continuous', 'left_out'});
            tc.verifyEqual({groupOf(p, 'mission'), groupOf(p, 'M_1P_Nm')}, {'without', 'without'});
            take(p, 'M_1P_Nm', 'undo');
            tc.verifyEqual(ctx.Reg.value('onep_mode'), 'given');
            tc.verifyEqual(groupOf(p, 'M_1P_Nm'), 'blocks');
            % an estimate that lacks inputs: the first of them
            r = p.Rows(strcmp({p.Rows.id}, 'M_1P_Nm'));
            tc.assertNotEmpty(r.lacks);
            take(p, 'M_1P_Nm', 'estimate');
            tc.verifyEqual(ctx.GoneTo, r.lacks{1});
            take(p, 'mission', 'undo');
            take(p, 'mission', 'enter');
            tc.verifyEqual(ctx.GoneTo, 'mission_t');
        end

        function testAcceptedEstimateIsKept(tc)
            [ctx, P] = panelOf(tc, 'custom');
            basics(ctx.Reg);
            refresh(ctx);
            p = P.DataPanel;
            tc.assertEqual(groupOf(p, 'thrust_N'), 'estimated');
            used = ctx.Reg.value('thrust_use_N');
            take(p, 'thrust_N', 'estimate');
            refresh(ctx);
            r = p.Rows(strcmp({p.Rows.id}, 'thrust_N'));
            tc.verifyEqual({r.group, r.decided}, {'estimated', true});
            tc.verifyEqual(ctx.Reg.value('thrust_use_N'), used);        % a decision moves no number
            % a value entered later takes its place, and with it the decision
            ctx.Reg.set('thrust_N', 9000);
            refresh(ctx);
            tc.verifyEqual(groupOf(p, 'thrust_N'), 'known');
            ctx.Reg.set('thrust_N', NaN);
            refresh(ctx);
            r = p.Rows(strcmp({p.Rows.id}, 'thrust_N'));
            tc.verifyFalse(r.decided);
        end

        function testComputeWaitsForTheMissing(tc)
            % the status line names what the run waits for, one less with each decision; what
            % only takes a check away does not hold it
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            chooseInput(app, 'engine_id', 'custom');
            reg = inputModel(app).Reg;
            basics(reg);
            enterInputs(app, struct());
            T = gbd.ui.str('tr');
            names = {T.owndata_name_mission_t, T.owndata_name_M_1P_Nm, T.owndata_name_L10_req_h};
            tc.assertEmpty(reg.conflicts());
            for n = names
                tc.verifySubstring(app.StatusLabel.Text, n{1});
            end
            tc.verifyFalse(isComputeEnabled(app));
            p = toolPage(app, 'design.engine').DataPanel;
            take(p, 'L10_req_h', 'usual');
            tc.verifyFalse(contains(app.StatusLabel.Text, names{3}));
            take(p, 'mission', 'continuous');
            tc.verifyEqual(app.StatusLabel.Text, sprintf(T.engdata_waiting, names{2}));
            setLanguage(app, 'en');
            tc.verifyEqual(app.StatusLabel.Text, sprintf(gbd.ui.str('engdata_waiting', 'en'), ...
                gbd.ui.str('owndata_name_M_1P_Nm', 'en')));
            take(p, 'M_1P_Nm', 'left_out');
            tc.verifyTrue(isComputeEnabled(app));
            open = p.Rows(strcmp({p.Rows.group}, 'open'));
            tc.verifyTrue(any(strcmp({open.id}, 'n_over_pct')));
        end

        function testProjectKeepsOriginAndDecision(tc)
            reg = registryOf('pt6a_1971');
            reg.set('prop_cg_mm', NaN, gbd.params.decision('without'));
            reg.set('L10_req_h', 8000, gbd.ui.str('src_l10_usual', 'tr'));
            P = struct('language', 'tr', 'design', struct('inputs', gbd.project.inputsOf(reg)));
            text = gbd.project.encode(P);
            J = jsondecode(text);
            tc.verifyEqual(J.version, 2);
            tc.verifyEqual(J.design.inputs.prop_cg_mm.choice, 'without');
            tc.verifyEqual({J.design.inputs.L10_req_h.origin, J.design.inputs.L10_req_h.choice}, {'assumed', 'entered'});
            [Q, notes] = gbd.project.decode(text);
            tc.verifyEmpty(notes);
            back = gbd.params.Registry();
            for id = reshape(fieldnames(Q.design.inputs), 1, [])
                x = Q.design.inputs.(id{1});
                if isempty(x.value) && isnumeric(x.value)
                    x.value = NaN;
                end
                if ~isempty(x.source) || ~(isnumeric(x.value) && all(isnan(x.value)))
                    back.set(id{1}, x.value, x.source);
                end
            end
            tc.verifyEqual(back.source('prop_cg_mm'), gbd.params.decision('without'));
            tc.verifyTrue(isequaln(gbd.project.inputsOf(back).prop_cg_mm, gbd.project.inputsOf(reg).prop_cg_mm));
            tc.verifyEmpty(gbd.project.originNotes(Q.design.inputs, reg));
            % the library gives the value another origin now: one note, in words
            in = Q.design.inputs;
            in.n_over_pct.origin = 'family';
            notes = gbd.project.originNotes(in, reg);
            tc.verifyEqual({notes.code}, {'origin'});
            tc.verifySubstring(notes.msg_tr, gbd.ui.str('engdata_origin_family', 'tr'));
            tc.verifySubstring(notes.msg_en, gbd.ui.str('engdata_origin_family', 'en'));
            % a file of version 1 opens without notes: it kept neither
            J.version = 1;
            for id = reshape(fieldnames(J.design.inputs), 1, [])
                J.design.inputs.(id{1}) = rmfield(J.design.inputs.(id{1}), ...
                    intersect(fieldnames(J.design.inputs.(id{1})), {'origin', 'choice'}));
            end
            [Q, notes] = gbd.project.decode(jsonencode(J));
            tc.verifyEmpty(notes);
            tc.verifyEmpty(gbd.project.originNotes(Q.design.inputs, reg));
        end

        function testComparisonNamesAChangedOrigin(tc)
            % the same number, once the engine's published one and once entered by hand
            a = registryOf('pt6a_1971');
            b = registryOf('pt6a_1971');
            b.set('n_over_pct', a.value('n_over_pct'), 'kullanıcı');
            C = gbd.lib.originChanges(a.toStruct(), sourcesOf(a), b.toStruct(), sourcesOf(b));
            tc.verifyEqual({C.id, C.origin_a, C.origin_b}, {'n_over_pct', 'published', 'user'});
            tc.verifyEmpty(gbd.lib.originChanges(a.toStruct(), sourcesOf(a), a.toStruct(), sourcesOf(a)));
        end

        function testSampleValuesAreMarked(tc)
            % an input of a calculator whose default only fills the page says so until it is
            % given; one with a recommended default does not
            C = gbd.tools.catalog('All');
            for page = {'calc.bolt', 'Tf_Nm', 'alphaA'; 'calc.lube', 'Lp_m', 'Cd_jet'}'
                fig = uifigure('Visible', 'off', 'Position', [40 40 1100 700]);
                tc.addTeardown(@() delete(fig));
                ctx = StubContext();
                P = gbd.tools.CalcPage(uipanel(fig, 'Position', [1 1 1100 700]), ctx, ...
                    C(strcmp({C.id}, page{1})));
                text = @(id) findall(P.Root, 'Tag', ['label.' id]).Text;
                note = gbd.ui.str('engdata_sample_note', 'tr');
                tc.verifySubstring(text(page{2}), note, page{1});
                tc.verifyFalse(contains(text(page{3}), note), page{1});
                setInput(P, page{2}, '7');
                tc.verifyFalse(contains(text(page{2}), note), page{1});
                ctx.Lang = 'en';
                relabel(P);
                tc.verifyFalse(contains(text(page{2}), gbd.ui.str('engdata_sample_note', 'en')), page{1});
            end
        end

        function testSensitivityLeavesOutWhatNobodyGave(tc)
            % an own engine: its thrust is an upper bound, so it is no variable of the sweep
            reg = registryOf('custom');
            basics(reg);
            res = struct('params', reg.toStruct(), 'sources', sourcesOf(reg));
            N = gbd.sens.notGiven(res);
            O = gbd.lib.origins(res.params, res.sources);
            stands = {O(~strcmp({O.choice}, 'entered')).id};
            v = gbd.sens.variables();
            for x = v
                tc.verifyEqual(any(strcmp({N.id}, x.id)), any(ismember(x.inputs, stands)), x.id);
            end
            for n = N
                tc.verifyNotEqual(n.reason_tr, n.reason_en);
            end
            % the study has every value: nothing is left out for it
            study = registryOf('study_t700');
            tc.verifyFalse(any(ismember({'n_over_pct', 'L10_req_h'}, ...
                {gbd.sens.notGiven(struct('params', study.toStruct(), 'sources', sourcesOf(study))).id})));
        end
    end
end

function reg = registryOf(id)
% The inputs with an engine chosen, as the page chooses it.
reg = gbd.params.Registry();
reg.set('engine_id', id);
if ~strcmp(id, 'custom')
    gbd.lib.applyEngine(reg, id);
end
end

function basics(reg)
% What an own engine needs before its missing data is the only thing left.
own = {'P_TO_kW', 600; 'P_MC_kW', 600; 'n_out_rpm', 30000; 'D_prop_m', 2.4; 'M_tip_max', 0.9; ...
    'V_cruise_kmh', 420; 'h_cruise_m', 6000; 'MTOW_kg', 4800; 'axis_layout', 'any'; 'prop_config', 'tractor'; ...
    'n_prop_rpm', 2000; 'prop_mass_kg', 60; 'prop_blades', 4; 'gear_steel', 'carb_1500'};
for k = 1:size(own, 1)
    reg.set(own{k, :});
end
end

function s = sourcesOf(reg)
s = struct();
for id = reshape(fieldnames(reg.toStruct()), 1, [])
    s.(id{1}) = reg.source(id{1});
end
end

function [ctx, P] = panelOf(tc, id)
% The page Engine and mission of a stand-in window, in a hidden figure.
ctx = EngineStubContext(registryOf(id));
fig = uifigure('Visible', 'off', 'Position', [50 50 1200 800]);
tc.addTeardown(@delete, fig);
P = gbd.tools.design.EnginePage(uipanel(fig, 'Position', [1 1 1200 800]), ctx);
ctx.Page = P;
refresh(ctx);
end

function g = groupOf(p, id)
g = p.Rows(strcmp({p.Rows.id}, id)).group;
end
