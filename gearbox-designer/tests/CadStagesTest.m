classdef CadStagesTest < matlab.unittest.TestCase
    %CADSTAGESTEST The steps in which a gearbox is put together (gbd.cad.assemblySequence,
    %   assemblyStepInfo, StageView, partMesh, vbs.stageScript), the page that shows them
    %   (gbd.tools.cad.StagesPage) and the assembly sheet (gbd.report.assemblyInstructions).
    %   No CATIA is needed; that it takes the pictures is CatiaCadTest's.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        % ---- the order
        function testRearHousingFirstFrontHousingLast(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            tc.verifyEqual({S(1).kind, S(1).parts{1}}, {'start', 'housing_rear'});
            tc.verifyEqual(S(end).kind, 'join');
            housings = P.parts(strcmp({P.parts.kind}, 'housing'));
            [~, k] = max(arrayfun(@frontOf, housings));
            tc.verifyEqual(S(end).parts{1}, housings(k).id);      % the one at the front, whatever it is called
            tc.verifyEqual([S.k], 1:numel(S));
        end

        function testSeatBeforeWhatSitsOnIt(tc, arch)
            S = gbd.cad.assemblySequence(planOf(arch));
            for s = S(~strcmp({S.kind}, 'start'))
                tc.verifyTrue(any(strcmp(s.prev, s.carrier)), strjoin(s.parts, ' '));
            end
        end

        function testEveryInstanceExactlyOnce(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            tc.verifyEqual(sort([S.instances]), sort({A.normal.instances.name}));
            tc.verifyEqual(sort([S(end).prev, S(end).moves]), sort({A.normal.instances.name}));
        end

        function testNothingHasToPassWhatIsThere(tc, arch)
            % on one shaft the parts of the first group come from the rear end on, those of a
            % group built apart from its front end: a gear between two bearings goes on between
            % them
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            for g = 1:max([S.group])
                last = containers.Map('KeyType', 'char', 'ValueType', 'double');
                for s = S([S.group] == g & strcmp({S.kind}, 'add'))
                    q = A.normal.instances(strcmp({A.normal.instances.name}, s.instances{1}));
                    seat = extractBefore(s.carrier, strlength(s.carrier) - 1);
                    z = q.M(12) * (3 - 2 * min(g, 2));
                    if isKey(last, seat) && ~contains(q.partId, 'housing')
                        tc.verifyGreaterThanOrEqual(z, last(seat) - 60, [q.name ' on ' s.carrier]);
                    end
                    last(seat) = z;
                end
            end
        end

        function testPlanetSetsInOneStep(tc)
            P = planOf('M1');
            S = gbd.cad.assemblySequence(P);
            k = find(cellfun(@(p) any(strcmp(p, 'planet')), {S.parts}));
            tc.assertNumElements(k, 1);
            tc.verifyEqual(sort(S(k).parts), {'planet', 'planet_pin', 'planet_rollers'});
            n = numel(P.parts(strcmp({P.parts.id}, 'planet')).instances);
            tc.verifyNumElements(S(k).instances, 3 * n);
            % and the two bearings of the intermediate shaft on both sides of its gear
            of = @(id) find(cellfun(@(p) any(strcmp(p, id)), {S.parts}));
            tc.verifyLessThan(min(of('brg_mid_roller')), of('gear'));
            tc.verifyGreaterThan(max(of('brg_mid_roller')), of('gear'));
        end

        function testIncompletePlanGivesNoOrder(tc)
            P = planOf('M0');
            P.parts = P.parts(~strcmp({P.parts.id}, 'housing_rear'));
            tc.verifyEmpty(gbd.cad.assemblySequence(P));
        end

        % ---- what each step says
        function testEveryStepHasItsWay(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            I = gbd.cad.assemblyStepInfo(S, P, designCase(arch));
            tc.verifyNumElements(I, numel(S));
            for q = I
                for f = {'title', 'tools', 'source'}
                    tc.verifyNotEmpty(q.([f{1} '_tr']), q.title_en);
                    tc.verifyNotEmpty(q.([f{1} '_en']), q.title_en);
                end
                tc.verifyNotEmpty(q.methods);
                for x = [q.facts, q.checks]
                    tc.verifyFalse(any(contains({x.label_tr, x.label_en, x.value_tr, x.value_en}, {'%s', '_'})), x.label_en);
                    tc.verifyEqual(strcmp(x.value_en, 'not calculated'), ~isempty(x.tool), x.label_en);
                end
            end
            tc.verifyEqual(I(end).methods, {'join'});
        end

        function testBearingsCarryTheirFits(tc)
            [S, I] = steps('M1', struct());
            k = find(cellfun(@(p) any(startsWith(p, 'brg_')), {S.parts}));
            for q = I(k)
                labels = {q.facts.label_en};
                tc.verifyTrue(any(strcmp(labels, 'Fit on the shaft')), q.title_en);
                tc.verifyTrue(any(strcmp(labels, 'Fit in the housing')), q.title_en);
            end
        end

        function testPressFitShowsHeatingTemperature(tc)
            % a press fit calculated for the bore of the gear on the intermediate shaft
            P = planOf('M1');
            p = P.parts(strcmp({P.parts.id}, 'gear'));
            d = p.surfaces(strcmp({p.surfaces.type}, 'gear_bore')).d;
            in = gbd.calc.defaults(gbd.calc.shafthub.spec());
            [in.joint, in.DF_mm, in.DAa_mm] = deal('press', d, 2 * d);
            out = gbd.calc.shafthub.compute(in);
            [S, I] = steps('M1', struct('shafthub', struct('in', in, 'out', out)));
            q = I(cellfun(@(x) isequal(x, {'gear'}), {S.parts}));
            tc.verifyEqual(q.methods, {'press'});
            f = q.facts(strcmp({q.facts.label_en}, 'Heating temperature'));
            T = out.rows(strcmp({out.rows.id}, 'T_joint')).value;
            tc.verifyEqual(f.value_en, sprintf('%d °C', ceil(T)));
            % one for another diameter is not taken
            in.DF_mm = d + 5;
            [S, I] = steps('M1', struct('shafthub', struct('in', in, 'out', out)));
            q = I(cellfun(@(x) isequal(x, {'gear'}), {S.parts}));
            tc.verifyFalse(any(strcmp({q.facts.label_en}, 'Heating temperature')));
            tc.verifyTrue(any(strcmp({q.facts.tool}, 'calc.shafthub')) || strcmp(q.methods{1}, 'spline'));
        end

        function testTorqueOfTheHousingBolts(tc)
            % the torque comes from the bolt page, when it was calculated for the bolts of the plan
            H = planOf('M0').layout.hardware;
            in = gbd.calc.defaults(gbd.calc.bolt.spec());
            in.thread = H(strcmp({H.id}, 'joint_bolt')).thread;
            out = gbd.calc.bolt.compute(in);
            [~, I] = steps('M0', struct('bolt', struct('in', in, 'out', out)));
            f = I(end).facts(strcmp({I(end).facts.label_en}, 'Tightening torque'));
            T = out.rows(strcmp({out.rows.id}, 'M_A')).value;
            tc.verifyEqual(sscanf(f.value_en, '%f'), round(T, 2, 'significant'));
            other = {'M6', 'M12'};
            in.thread = other{1 + strcmp(in.thread, 'M6')};
            [~, I] = steps('M0', struct('bolt', struct('in', in, 'out', gbd.calc.bolt.compute(in))));
            f = I(end).facts(strcmp({I(end).facts.label_en}, 'Tightening torque'));
            tc.verifyEqual({f.value_tr, f.tool}, {'hesaplanmadı', 'calc.bolt'});
        end

        function testBoltsComeWhenTheGearboxIsClosed(tc)
            % they go through all three flanges of M1 and M3: the plate between is only seated
            for a = {'M1', 'M3'}
                [S, I] = steps(a{1}, struct());
                has = arrayfun(@(q) any(strcmp({q.facts.label_en}, 'Tightening torque')), I);
                tc.verifyEqual(find(has), numel(I), a{1});
                k = find(cellfun(@(p) any(contains(p, 'housing')), {S.parts}) & strcmp({S.kind}, 'add'));
                tc.assertNumElements(k, 1, a{1});
                tc.verifyEqual(I(k).methods, {'plate'});
            end
        end

        function testPlanetPhasing(tc)
            [~, I] = steps('M1', struct());
            c = [I.checks];
            c = c(strcmp({c.label_en}, 'Place of the planets'));
            tc.assertNumElements(c, 1);
            tc.verifySubstring(c.value_en, 'is a whole number');
        end

        % ---- the picture
        function testAnimationEndsAtAssembledPosition(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            f = figure('Visible', 'off');
            tc.addTeardown(@() delete(f));
            V = gbd.cad.StageView(axes(f), P, S);
            for k = 1:numel(S)
                show(V, k, 0);
                tc.verifyEqual(sort(shownNames(V)), sort([S(k).prev, S(k).moves]));
                if ~strcmp(S(k).kind, 'start')
                    q = A.normal.instances(strcmp({A.normal.instances.name}, S(k).moves{1}));
                    tc.verifyGreaterThan(norm(placeOf(V, q.name) - q.M), 10);
                end
                show(V, k, 1);
                for n = [S(k).prev, S(k).moves]
                    q = A.normal.instances(strcmp({A.normal.instances.name}, n{1}));
                    tc.verifyEqual(placeOf(V, n{1}), q.M, 'AbsTol', 1e-9, n{1});
                end
            end
        end

        function testMeshHasTheSizeOfThePart(tc, arch)
            for p = planOf(arch).parts
                F = gbd.cad.partMesh(p);
                tc.assertNotEmpty(F, p.id);
                v = vertcat(F.vertices);
                box = gbd.cad.partBox(p);
                tc.verifyEqual([min(v(:, 3)), max(v(:, 3))], box([3 6]), 'AbsTol', 1e-6, p.id);
                for f = F
                    tc.verifyLessThanOrEqual(max(f.faces(:)), size(f.vertices, 1), p.id);
                end
            end
        end

        % ---- CATIA
        function testStageScriptTakesOnePicturePerStep(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            txt = gbd.cad.vbs.stageScript(A.normal, S);
            tc.verifyTrue(all(txt < 128));
            tc.verifyNumElements(regexp(txt, '^TakePicture ', 'lineanchors'), numel(S));
            tc.verifyNumElements(regexp(txt, '^ShowOnly ', 'lineanchors'), numel(S));
            line = strsplit(txt, sprintf('\r\n'));
            calls = ~cellfun(@isempty, regexp(line, '^(OpenStages|ShowOnly|PaintInstances|TakePicture|LeaveMotion)', 'once'));
            tc.verifyEqual(nnz(calls), nnz(strcmp(line, 'Check')));
            tc.verifyFalse(contains(txt, 'SaveProduct'));
        end

        % ---- the sheet
        function testInstructionPageOnePerStep(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            P = planOf('M0');
            [S, I] = steps('M0', struct());
            for lang = {'tr', 'en'}
                [ok, ~, html] = gbd.report.assemblyInstructions(P, S, I, fullfile(f, ['a-' lang{1} '.pdf']), lang{1}, ...
                    struct('print', @(h, p) deal(false, 'no_edge')));
                tc.verifyFalse(ok);
                t = fileread(html, 'Encoding', 'UTF-8');
                tc.verifyNumElements(strfind(t, '<section>'), numel(S) + 1);
                tc.verifyNumElements(strfind(t, '<img src="data:image/png'), numel(S));
                tc.verifySubstring(t, gbd.ui.str('cadstage_doc_note', lang{1}));
                tc.verifyEmpty(notationLeaks(regexprep(regexprep(t, '<style>.*?</style>|data:image[^"]*', ''), '<[^>]*>', ' ')));
            end
        end

        function testInstructionPdf(tc)
            tc.assumeNotEmpty(gbd.report.edgePath(), 'Microsoft Edge is not on this computer');
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            [S, I] = steps('M0', struct());
            file = fullfile(f, 'a.pdf');
            [ok, why] = gbd.report.assemblyInstructions(planOf('M0'), S, I, file, 'tr');
            tc.assertTrue(ok, why);
            fid = fopen(file, 'r');
            raw = fread(fid, [1 Inf], '*char');
            fclose(fid);
            tc.verifyNumElements(regexp(raw, '/Type\s*/Page[^s]'), numel(S) + 1);
        end

        % ---- the page
        function testPageShowsAndPlays(tc)
            ctx = StubContext();
            ctx.Result = designCase('M0');
            P = pageOf(tc, ctx);
            n = numel(P.S);
            tc.verifySize(P.StepTable.Data, [n 2]);
            tc.verifyEqual(P.Step, 1);
            press(P.Buttons.next);
            tc.verifyEqual(P.Step, 2);
            press(P.Buttons.previous);
            tc.verifyFalse(logical(P.Buttons.previous.Enable));
            P.Speed.Value = 'fast';
            goTo(P, n - 1);
            press(P.Buttons.play);
            tc.verifyEqual(P.Step, n);
            tc.verifyFalse(P.Playing);
            tc.verifyFalse(logical(P.Buttons.next.Enable));
            % the bolts have no torque yet: the button leads to their page
            tc.verifyTrue(any(strcmp(P.FactTable.Data(:, 2), 'hesaplanmadı')));
            press(P.Buttons.tool);
            tc.verifyEqual(ctx.Opened, 'calc.bolt');
            ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(P.TitleLabel.Text, 'Group built apart');
            tc.verifyEmpty(ctx.Errors);
        end

        function testNoRawUnderscoreOnPage(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                P = pageOf(tc, ctx);
                for k = 1:numel(P.S)
                    goTo(P, k);
                    text = [{P.TitleLabel.Text, P.HowLabel.Text, P.NeedLabel.Text}, P.FactTable.Data(:).', P.CheckTable.Data(:).'];
                    tc.verifyFalse(any(contains(text, '_')), P.TitleLabel.Text);
                end
            end
        end

        function testSheetWithoutEdgeIsKeptAsHtml(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            ctx = StubContext();
            ctx.Result = designCase('M0');
            ctx.SaveFile = fullfile(f, 'föy.pdf');
            P = pageOf(tc, ctx);
            press(P.Buttons.sheet);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyTrue(isfile(fullfile(f, 'föy.html')));
            tc.verifySubstring(P.Message.Text, 'Microsoft Edge');
        end

        function testTextsAndMethods(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            for file = {'strings/cadstage.csv', 'assembly_methods.csv'}
                T = gbd.lib.readLibrary(fullfile(root, 'data', file{1}), {});
                c = T.Properties.VariableNames(2:end);
                for s = reshape(table2array(T(:, c)), 1, [])
                    tc.verifyEmpty(notationLeaks(s), s);
                    tc.verifyGreaterThan(strlength(strtrim(s)), 0);
                end
            end
        end
    end
end

function P = planOf(arch)
P = gbd.cad.numbering(gbd.cad.partPlan(designCase(arch)), [], 'RGB');
end

function z = frontOf(p)
% The front end of a part in the assembly [mm].
box = gbd.cad.partBox(p);
z = p.instances(1).t(3) + box(6);
end

function [S, I] = steps(arch, calcs)
P = planOf(arch);
S = gbd.cad.assemblySequence(P);
I = gbd.cad.assemblyStepInfo(S, P, designCase(arch), calcs);
end

function P = pageOf(tc, ctx)
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
P = gbd.tools.cad.StagesPage(p, ctx, struct('probe', @(o) struct('state', 'not_running', 'version', '', ...
    'msg_tr', 'CATIA V5 açık değil.', 'msg_en', 'CATIA V5 is not running.', 'action_tr', '', 'action_en', '')));
end

function press(b)
b.ButtonPushedFcn(b, []);
end
