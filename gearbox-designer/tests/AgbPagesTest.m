classdef AgbPagesTest < matlab.unittest.TestCase
    %AGBPAGESTEST The pages of the accessory list and of the accessory gearbox
    %   (gbd.tools.design.AccessoriesPage, AgbPage) and their drawings, on the T700 example.
    %   The box is calculated once by gbd.agb.run and handed to the page by a stand-in, so that the
    %   tests of the page take no search of their own.

    properties
        res                                 % the design of the T700 example
        B                                   % its accessory gearbox
    end

    methods (TestClassSetup)
        function study(tc)
            tc.res = agbStudy();
            acc = gbd.agb.list(gbd.agb.defaults('study_t700'), tc.res);
            tc.B = gbd.agb.run(tc.res, acc, struct('takeoff', 'mid', 'quick', 12, 'careful', 3));
            tc.assertTrue(tc.B.ok, tc.B.msg_en);
        end
    end

    methods (Test)

        % ------------------------------------------------------------ the accessory list

        function testPagesOfEveryEngine(tc)
            % each engine opens with its own published list, one row per accessory
            for id = {'study_t700', 't56_a1', 'ct7_9', 'pt6a_1971'}
                ctx = StubContext();
                ctx.Result = struct('ok', false, 'params', gbd.accept.inputsOf(id{1}).toStruct());
                P = listPage(tc, ctx);
                t = gbd.agb.defaults(id{1});
                tc.verifyEqual(size(P.Table.Data, 1), height(t), id{1});
                tc.verifyEqual(P.Table.Data(:, 2), cellstr(t.name_tr), id{1});
                tc.verifyEqual(cell2mat(P.Table.Data(:, 1)), t.use);
                tc.verifySubstring(P.CountLabel.Text, 'kW');
                tc.verifyEmpty(ctx.Errors);
            end
        end

        function testUsersEngineIsAskedForItsList(tc)
            % an engine without a published list: an empty table that says how to start, and a row
            % from a pad starts it
            ctx = StubContext();
            S = tc.res.params;
            S.engine_id = 'custom';
            ctx.Result = struct('ok', false, 'params', S);
            P = listPage(tc, ctx);
            tc.verifyEmpty(P.Table.Data);
            c = rows(P.Warnings);
            tc.verifySubstring(strjoin(c(:, 2)), 'yayımlanmamış');
            add(P, 'generator', 'MS3326-3');
            tc.verifyEqual(P.Table.Data{1, 7}, 'MS3326-3');
            tc.verifySubstring(P.Table.Data{1, 9}, 'Pedin sınırı');
            add(P, 'generator', 'MS3326-3');
            tc.verifyEqual(numel(unique(list(P).id)), 2);
            t = toolInputs(ctx, 'design.accessories').list;
            tc.verifyEqual(t, list(P));
        end

        function testEditingACell(tc)
            ctx = StubContext();
            ctx.Result = tc.res;
            P = listPage(tc, ctx);
            edit(P, 1, 'T', '50,5');
            tc.verifyEqual(list(P).T(1), 50.5);
            tc.verifySubstring(P.Table.Data{1, 9}, 'senin değerin');
            edit(P, 1, 'T', 'elli');                    % no number: the old value stays
            tc.verifyEqual(list(P).T(1), 50.5);
            tc.verifyEqual(ctx.Status.tone, 'error');
            edit(P, 1, 'n_hi', '12.400');               % the range shown came from a ratio
            t = list(P);
            tc.verifyEqual(t.n_hi(1), 12400);
            tc.verifyEqual(t.n_lo(1), 12023 * 0.99, 'RelTol', 1e-6);
            edit(P, 1, 'pad', 'MS3327-5');
            tc.verifyEqual(list(P).pad(1), "MS3327-5");
            edit(P, 1, 'side', 'Öne');
            tc.verifyEqual(list(P).side(1), "front");
            edit(P, 2, 'use', false);
            tc.verifyFalse(list(P).use(2));
            own = find(list(P).on == "engine", 1);      % the engine's own gearbox stays with it
            edit(P, own, 'use', true);
            tc.verifyFalse(list(P).use(own));
            n = height(list(P));
            remove(P, 2);
            tc.verifyEqual(height(list(P)), n - 1);
            restore(P);
            tc.verifyEqual(list(P), gbd.agb.defaults('study_t700'));
            tc.verifyEmpty(ctx.Errors);
        end

        function testListSurvivesTheProjectFile(tc)
            % what the page keeps goes through a project file and comes back the same
            ctx = StubContext();
            ctx.Result = tc.res;
            P = listPage(tc, ctx);
            edit(P, 1, 'T', 50.5);
            add(P, 'hydraulic_pump', 'MS3326-2');
            tools = containers.Map();
            tools('design.accessories') = struct('inputs', toolInputs(ctx, 'design.accessories'));
            tools('design.agb') = struct('inputs', struct('takeoff', 'mid', 'rotation', 'ccw', 'tunnel_mm', 80, ...
                'R_max_mm', NaN, 'longer', 1));
            json = gbd.project.encode(struct('language', 'tr', 'design', struct('inputs', struct()), 'tools', tools));
            back = gbd.project.decode(json, 'tr');
            t = gbd.agb.listOf(back.tools('design.accessories').inputs, 'study_t700');
            tc.verifyEqual(t, list(P));
            [a, b] = deal(gbd.agb.list(t, tc.res), gbd.agb.list(list(P), tc.res));
            tc.verifyTrue(isequaln(a, b));
            Q = boxPage(tc, ctx);
            setInputs(Q, back.tools('design.agb').inputs);
            tc.verifyEqual({Q.TakeoffDrop.Value, Q.RotationDrop.Value, Q.TunnelField.Value, Q.RadiusField.Value, ...
                Q.LongerBox.Value}, {'mid', 'ccw', '80', '', true});
        end

        function testOldProjectOfTheStudy(tc)
            % a project without an accessory list: the list of the engine, the reducer as it was
            ctx = StubContext();
            ctx.Result = tc.res;
            P = listPage(tc, ctx);
            setInputs(P, []);
            tc.verifyEqual(list(P), gbd.agb.defaults('study_t700'));
            tc.verifyEqual(ctx.Result.R.best, tc.res.R.best);
        end

        function testWarningOpensItsRow(tc)
            ctx = StubContext();
            ctx.Result = tc.res;
            P = listPage(tc, ctx);
            edit(P, 2, 'T', NaN);
            [~, W] = gbd.agb.list(list(P), tc.res);
            k = find(strcmp({W.field}, 'overspeed_governor'), 1);
            tc.assertNotEmpty(k);
            click(P.Warnings, k);
            tc.verifySubstring(P.SourceLabel.Text, 'Aşırı devir regülatörü');
            tc.verifyEqual(P.Table.StyleConfigurations.TargetIndex{end}, 2);
        end

        % ------------------------------------------------------------ the accessory gearbox

        function testReducerShowsBeforeTheAccessoryGearboxIsReady(tc)
            % the page asks for the reducer first; with one it can calculate, and shows nothing
            % of a box until it is there
            ctx = StubContext();
            P = boxPage(tc, ctx);
            tc.verifyEqual(char(P.RunButton.Enable), 'off');
            tc.verifySubstring(P.StateLabel.Text, 'Önce');
            ctx.Result = tc.res;
            designChanged(P);
            tc.verifyEqual(char(P.RunButton.Enable), 'on');
            tc.verifyEmpty(result(P));
            tc.verifyEqual(P.Headline.Text, '');
            tc.verifyEqual(P.TakeoffDrop.ItemsData, {'auto', 'in', 'mid'});
            ctx.Stale = true;
            designChanged(P);
            tc.verifyEqual(char(P.RunButton.Enable), 'off');
        end

        function testCalculate(tc)
            % the button hands the design, the list and the choices over and shows the result
            [P, ctx, seen] = calculated(tc);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyEqual(seen('acc'), {'generator', 'overspeed_governor', 'prop_control', 'oil_pump'});
            o = seen('opt');
            tc.verifyEqual(o.takeoff, 'mid');
            tc.verifyEqual(o.tunnel_mm, 75);
            tc.verifyFalse(isfield(o, 'R_max_mm'));
            tc.verifySubstring(P.Headline.Text, [gbd.ui.fmt(tc.B.drawn.total, 'tr', 'Significant', 3) ' kg']);
            % its size, and that the drawn mass of the reducer held nothing for the accessories
            tc.verifySubstring(P.Facts.Text, ['yüksekliği ' gbd.ui.fmt(round(tc.B.size.height), 'tr') ' mm']);
            tc.verifyEqual(tc.B.mass.allowance, 0);
            tc.verifySubstring(P.Facts.Text, 'aksesuarlar için bir pay yoktu');
            tc.verifyEqual(size(P.Tables.accessories.Data, 1), numel(tc.B.duties));
            tc.verifyEqual(size(P.Tables.gears.Data, 1), numel(tc.B.meshes));
            tc.verifyEqual(size(P.Tables.checks.Data, 1), numel(tc.B.checks));
            tc.verifyEqual(size(P.Tables.tried.Data, 1), 2);
            tc.verifyEqual(count(P.Steps.Body, '<details>'), numel(tc.B.trace));
            tc.verifyEqual(numel(regexp(P.Steps.Body, '<section [^>]*lang="tr"')), numel(tc.B.trace));   % GİRDİLER
            tc.verifyEqual(ctx.Status.tone, 'info');
            tc.verifyEqual(toolResult(ctx, 'design.agb').B.mass, tc.B.mass);
            tc.verifyEmpty(P.StateLabel.Text);
        end

        function testCancelKeepsTheReducer(tc)
            % a stop between two plans: the result before then stays, the design too
            [P, ctx] = calculated(tc);
            before = result(P);
            P.RunFcn = @gbd.agb.run;
            P.StopFcn = @() true;
            calculate(P);
            tc.verifyTrue(isequaln(result(P), before));
            tc.verifySubstring(ctx.Status.text, 'durduruldu');
            tc.verifyEmpty(ctx.Errors);
            tc.verifyEqual(char(P.RunButton.Enable), 'on');
            tc.verifyTrue(isequaln(ctx.Result, tc.res));
            P.RunFcn = @broken;
            calculate(P);                               % an error goes to the shell
            tc.verifyEqual(ctx.Errors{1}.identifier, 'test:run');
            tc.verifyTrue(isequaln(result(P), before));
        end

        function testChangedAccessoryMakesTheResultStale(tc)
            [P, ctx] = calculated(tc);
            L = listPage(tc, ctx);
            edit(L, 1, 'T', 45);
            designChanged(P);
            tc.verifySubstring(P.StateLabel.Text, 'eski');
            restore(L);
            designChanged(P);
            tc.verifyEmpty(P.StateLabel.Text);
            choose(P, struct('rotation', 'cw'));
            tc.verifySubstring(P.StateLabel.Text, 'eski');
        end

        function testNotFoundSaysWhy(tc)
            % no train: the reason and the next step, and no empty tables
            ctx = StubContext();
            ctx.Result = tc.res;
            P = boxPage(tc, ctx);
            acc = gbd.agb.list(gbd.agb.defaults('study_t700'), tc.res);
            [acc.active] = deal(false);
            b = gbd.agb.run(tc.res, acc);
            P.RunFcn = @(varargin) b;
            calculate(P);
            tc.verifySubstring(P.Headline.Text, 'bulunamadı');
            tc.verifySubstring(P.Message.Text, 'Aksesuarlar sayfasında');
            tc.verifyEqual(char(P.Tables.gears.Component.Visible), 'off');
            tc.verifyEqual(ctx.Status.tone, 'error');
        end

        function testDrawingShowsEveryGearAndPad(tc)
            fig = figure('Visible', 'off');
            tc.addTeardown(@delete, fig);
            ax = axes(fig);
            Y = gbd.agb.site(tc.res);
            for lang = {'tr', 'en'}
                h = gbd.agb.drawFront(ax, tc.B, Y, lang{1});
                tc.verifyNumElements(h.gears, numel(tc.B.W.gears));
                tc.verifyNumElements(h.shafts, numel(tc.B.W.shafts));
                tc.verifyNumElements(h.accessories, numel(tc.B.duties));
                tc.verifyNumElements(h.keep, 1);
                t = findall(ax, 'Type', 'text');
                for a = tc.B.duties
                    tc.verifyTrue(any(contains({t.String}, a.(['name_' lang{1}]))), a.id);
                end
                % every gear at its place and size
                for k = 1:numel(tc.B.W.gears)
                    g = tc.B.W.gears(k);
                    c = tc.B.W.shafts(g.shaft).xy;
                    r = hypot(h.gears(k).XData - c(1), h.gears(k).YData - c(2));
                    tc.verifyEqual(r, g.z * g.mn / 2 * ones(size(r)), 'RelTol', 1e-9);
                end
                % the housing encloses every gear
                for g = tc.B.W.gears
                    c = tc.B.W.shafts(g.shaft).xy;
                    R = g.z * g.mn / 2;
                    th = 0:0.3:6;
                    tc.verifyTrue(all(inpolygon(c(1) + R * cos(th), c(2) + R * sin(th), h.housing.XData, h.housing.YData)));
                end
                s = gbd.agb.drawSection(ax, tc.B, lang{1});
                tc.verifyNumElements(s.gears, numel(tc.B.W.gears));
                tc.verifyNumElements(s.shafts, numel(tc.B.W.shafts));
                tc.verifyNumElements(s.bearings, 2 * sum([tc.B.shafts.own]));
                tc.verifyNumElements(ax.YTickLabel, numel(tc.B.W.shafts));
            end
        end

        function testAnEngineHasToBeChosenFirst(tc)
            % a new window has no engine: both pages open, and the list says what to do first
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            openTool(app, 'design.accessories');
            P = toolPage(app, 'design.accessories');
            tc.verifyEqual(height(list(P)), 0);
            for lang = {'tr', 'en'}
                setLanguage(app, lang{1});
                tc.verifyEqual(P.CountLabel.Text, gbd.ui.str('accessorypage_no_engine', lang{1}));
            end
            openTool(app, 'design.agb');
            tc.verifyEmpty(app.LastError);
            enterStudy(app);
            openTool(app, 'design.accessories');
            tc.verifyEqual(list(P), gbd.agb.defaults('study_t700'));
            tc.verifySubstring(P.CountLabel.Text, 'kW');
            for engine = {'', []}
                tc.verifyEqual(height(gbd.agb.defaults(engine{1})), 0);
            end
        end

        function testInTheWindow(tc)
            % both pages in the window: the box stands beside the design, the torsion chain sees
            % it, and the project keeps the list and the choices
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'p.rgbproj.json');
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            enterStudy(app);
            openTool(app, 'design.accessories');
            tc.verifyEqual(list(toolPage(app, 'design.accessories')), gbd.agb.defaults('study_t700'));
            openTool(app, 'design.agb');
            P = toolPage(app, 'design.agb');
            tc.verifyEqual(char(P.RunButton.Enable), 'off');
            r = tc.res;
            app.RunFcn = @(reg) setfield(r, 'revision', reg.revision()); %#ok<SFLD>
            compute(app);
            openTool(app, 'design.agb');
            tc.verifyEqual(char(P.RunButton.Enable), 'on');
            app.UIFigure.Position(3) = 1024;            % a small screen shows the button whole
            drawnow;
            at = getpixelposition(P.RunButton, true);
            tc.verifyLessThanOrEqual(at(1) + at(3), 1010);
            b = tc.B;
            P.RunFcn = @(varargin) b;
            calculate(P);
            tc.verifyEqual(designResult(app).agb.mass, tc.B.mass);
            tc.verifyEqual(resultHash(designResult(app).R), resultHash(tc.res.R));
            c = gbd.calc.torsion.designChain(designResult(app));
            tc.verifyTrue(any(strcmp(c.rotors.name, 'agb_drive')));
            compute(app);                               % the same design again keeps its box
            tc.verifyEqual(designResult(app).agb.mass, tc.B.mass);
            tc.verifyEmpty(P.StateLabel.Text);
            choose(P, struct('rotation', 'cw'));
            edit(toolPage(app, 'design.accessories'), 1, 'T', 44);
            saveProject(app, file);
            other = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, other);
            openProject(other, file);
            tc.verifyEqual(list(toolPage(other, 'design.accessories')).T(1), 44);
            tc.verifyEqual(toolPage(other, 'design.agb').RotationDrop.Value, 'cw');
            tc.verifyEmpty(result(toolPage(other, 'design.agb')));
            tc.verifyEmpty(app.LastError);
        end

        function testTheReducerAgainWithTheBox(tc)
            % a box that moves the propeller until its shaft is too thin offers the step itself: the
            % distance goes in with its origin, the reducer and the box are calculated again, and one
            % line says what changed. Without the box the distance is gone too. A reducer without a
            % design brings the distance before back
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            enterStudy(app);
            enterInputs(app, struct('overhang_mm', NaN), '');
            r = tc.res;
            app.RunFcn = @(reg) designOf(r, reg, Inf);
            compute(app);
            openTool(app, 'design.agb');
            P = toolPage(app, 'design.agb');
            good = tc.B;
            P.RunFcn = @(res, varargin) thinShaft(good, res, 100);
            calculate(P);
            tc.verifyEqual(char(P.AgainButton.Visible), 'on');
            tc.verifySubstring(P.Message.Text, P.AgainButton.Text);
            calculateAgain(P);
            tc.verifyEmpty(app.LastError);
            tc.verifyTrue(result(P).ok);
            tc.verifyEqual(designResult(app).params.overhang_mm, 100);
            tc.verifyTrue(gbd.agb.heldByBox(designResult(app)));
            [~, push] = gbd.agb.heldByBox(designResult(app));
            tc.verifyEqual(push, [12 40]);
            tc.verifyEqual(designResult(app).agb.again.mm, [63 100]);
            tc.verifySubstring(P.Facts.Text, '63 mm iken 100 mm');
            tc.verifyEqual({char(P.AgainButton.Visible), char(P.RemoveButton.Visible)}, {'off', 'on'});
            tc.verifyEqual(char(P.SizeButton.Visible), 'off', 'the housing was not sized before');
            remove(P);
            tc.verifyEmpty(designResult(app).agb);
            tc.verifyEmpty(result(P));
            tc.verifyTrue(designStale(app));
            compute(app);
            tc.verifyTrue(isnan(designResult(app).params.overhang_mm));
            tc.verifyEqual(char(P.RemoveButton.Visible), 'off');

            % one the user entered, with a sized housing: the walls of the new design are those of the rules again, the
            % page says so and leads to the page that sizes them
            app.RunFcn = @(reg) designOf(sizedAt(r, reg, 60), reg, Inf);
            enterInputs(app, struct('overhang_mm', 60), 'el hesabı');
            compute(app);
            calculate(P);
            tc.verifyEqual(char(P.SizeButton.Visible), 'off');
            calculateAgain(P);
            tc.verifyEqual(designResult(app).params.overhang_mm, 100);
            tc.verifyEqual(char(P.SizeButton.Visible), 'on');
            tc.verifySubstring(P.Facts.Text, 'Gövdeyi bir daha boyutlandır');
            remove(P);                                      % comes back with its source
            compute(app);
            tc.verifyEqual(designResult(app).params.overhang_mm, 60);
            tc.verifyEqual(char(designResult(app).sources.overhang_mm), 'el hesabı');
            enterInputs(app, struct('overhang_mm', NaN), '');
            compute(app);

            app.RunFcn = @(reg) designOf(r, reg, 90);       % no design beyond 90 mm
            calculate(P);
            calculateAgain(P);
            tc.verifyTrue(designResult(app).ok);
            tc.verifyTrue(isnan(designResult(app).params.overhang_mm));
            tc.verifyFalse(designStale(app));
            tc.verifyFalse(result(P).ok);
            tc.verifyEqual(char(P.AgainButton.Visible), 'on');
            tc.verifyEmpty(app.LastError);
        end

        function testRelabel(tc)
            [P, ctx] = calculated(tc);
            L = listPage(tc, ctx);
            ctx.Lang = 'en';
            relabel(P);
            relabel(L);
            tc.verifySubstring(P.Headline.Text, 'gears and');
            tc.verifyEqual(P.RunButton.Text, 'Calculate the accessory gearbox');
            tc.verifyEqual(P.Tables.checks.ColumnName, {'Check', 'State', 'Explanation'});
            tc.verifyEqual(L.Table.ColumnName{2}, 'Accessory');
            all_ = strjoin([visibleTexts(P.Root), visibleTexts(L.Root)], newline);
            all_ = regexprep(all_, 'https?://\S+', '');
            tc.verifyEmpty(regexp(all_, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'));
        end

        function testNoRawIds(tc)
            for lang = {'tr', 'en'}
                [P, ctx] = calculated(tc, lang{1});
                L = listPage(tc, ctx);
                for t = [visibleTexts(P.Root), visibleTexts(L.Root)]
                    tc.verifyEmpty(notationLeaks(t{1}), t{1});
                    tc.verifyFalse(contains(t{1}, {'%s', '%d', 'NaN'}), t{1});
                end
            end
        end
    end

    methods
        function P = listPage(tc, ctx)
            fig = uifigure('Visible', 'off', 'Position', [50 50 1200 900]);
            tc.addTeardown(@delete, fig);
            P = gbd.tools.design.AccessoriesPage(uipanel(fig, 'Position', [1 1 1200 900]), ctx);
        end

        function P = boxPage(tc, ctx)
            fig = uifigure('Visible', 'off', 'Position', [50 50 1200 900]);
            tc.addTeardown(@delete, fig);
            P = gbd.tools.design.AgbPage(uipanel(fig, 'Position', [1 1 1200 900]), ctx);
        end

        function [P, ctx, seen] = calculated(tc, lang)
            % The page of the box after its button, with the box of the class.
            ctx = StubContext();
            if nargin > 1
                ctx.Lang = lang;
            end
            ctx.Result = tc.res;
            P = boxPage(tc, ctx);
            choose(P, struct('takeoff', 'mid', 'tunnel_mm', 75));
            seen = containers.Map();
            P.RunFcn = @(res, acc, opt) handed(seen, acc, opt, tc.B);
            calculate(P);
        end
    end
end

function r = sizedAt(r, reg, mm)
% The result r with a sized housing where the distance to the propeller is mm.
if isequal(reg.toStruct().overhang_mm, mm)
    r = gbd.calc.housingfea.withWalls(r, 6 * ones(1, 9));
end
end

function r = designOf(r, reg, most)
% The result r as a run of the inputs reg gives it; no design with a distance beyond most.
r.params = reg.toStruct();
for f = reshape(fieldnames(r.params), 1, [])
    r.sources.(f{1}) = reg.source(f{1});
end
r.revision = reg.revision();
r.ok = ~(r.params.overhang_mm > most);
end

function b = thinShaft(b, res, ask)
% The box b, with a propeller shaft that is too thin for it below the distance ask.
if ~(res.params.overhang_mm >= ask)
    b.ok = false;
    [b.msg_tr, b.msg_en] = deal(sprintf(gbd.ui.str('agb_msg_reducer_overhang', 'tr'), '', '100'), ...
        sprintf(gbd.ui.str('agb_msg_reducer_overhang', 'en'), '', '100'));
    b.coupling.next_why = 'overhang';
    b.coupling.overhang = struct('in', 63, 'far', 97, 'given', false, 'held', false, 'ask', ask, ...
        'push', [12 40], 'known', [0 0]);
end
end

function b = broken(varargin) %#ok<STOUT>
error('test:run', 'broken');
end

function b = handed(seen, acc, opt, b)
% What the page handed over, noted in seen.
seen('acc') = {acc([acc.active]).id};
seen('opt') = opt; %#ok<NASGU> a handle: the caller reads it
end
