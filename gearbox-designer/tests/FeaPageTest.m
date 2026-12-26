classdef FeaPageTest < matlab.unittest.TestCase
%FEAPAGETEST The page FEA sonuçları (gbd.tools.design.FeaPage).
%   Every engine of the library and every gear layout with the results that come with the app;
%   the design that is open, with the results found by what they were calculated from; a
%   calculation made, kept, stopped and failed; the values handed to the page of the analysis;
%   the report and the tables. The torsion needs no toolbox and is the calculation made here.

    properties
        Res             % the design of the example PT6A
        Own             % a folder for the results of the user
    end

    methods (TestClassSetup)
        function design(tc)
            reg = gbd.params.Registry(gbd.params.definitions());
            gbd.lib.applyExample(reg, 'pt6a_1971');
            tc.Res = gbd.size.run(reg);             % as "Hesapla" gives it
            tc.assertTrue(tc.Res.ok);
        end
    end

    methods (TestMethodSetup)
        function folder(tc)
            tc.Own = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture()).Folder;
        end
    end

    methods (Test)
        function testWithoutADesignTheLibraryIsShown(tc)
            ctx = shell(tc, []);
            P = openPage(tc, ctx);
            stored = gbd.fea.library('results');         % every engine with stored results
            tc.verifyEqual(sort(P.EngineList.ItemsData(2:end)), sort(cellstr(unique(stored.engine)))');
            tc.verifyEqual(P.EngineList.ItemsData{1}, '');
            tc.verifyNotEmpty(P.Engine);
            tc.verifyEmpty(exportWhy(P));
            chooseEngine(P, '');                        % the open design: there is none
            tc.verifyEqual(P.Message.Text, gbd.ui.str('fea_no_design', 'tr'));
            tc.verifyEmpty(P.Layouts.Body);
            tc.verifyEmpty(P.Results.Body);
            tc.verifyEqual(exportWhy(P), 'fea_export_none');
            tc.verifyEmpty(document(P));
            tc.verifyEmpty(ctx.Errors);
        end

        function testEveryEngineAndLayoutOfTheLibrary(tc)
            ctx = shell(tc, []);
            P = openPage(tc, ctx);
            for id = P.EngineList.ItemsData(2:end)
                chooseEngine(P, id{1});
                [R, L] = gbd.fea.library(id{1});
                tc.verifyEqual(P.Arch, L([L.chosen]).arch, id{1});
                for l = L
                    what = [id{1} ' ' l.arch];
                    press(P.Layouts, ['layout:' l.arch]);
                    tc.verifyEqual(P.Arch, l.arch, what);
                    for lang = {'tr', 'en'}
                        ctx.Lang = lang{1};
                        relabel(P);
                        tc.verifySubstring(P.Layouts.Body, gbd.ui.str('fea_layout_chosen', lang{1}));
                        if ~l.ok                            % tried without success, or not tried at all: the page says which
                            title = {'fea_none_title', 'fea_left_title'};
                            title = title{1 + ~isempty(l.left)};
                            tc.verifySubstring(P.Results.Body, sprintf(gbd.ui.str(title, lang{1}), l.arch), what);
                            tc.verifyFalse(contains(P.Results.Body, 'class="acard"'), what);
                            tc.verifyEqual(exportWhy(P), 'fea_export_none', what);
                            continue
                        end
                        % an arrangement the app did not choose: whose results these are, what to do
                        told = @(id) contains(P.Results.Body, gbd.ui.str(id, lang{1}));
                        tc.verifyEqual(told('fea_unsettled'), ~l.chosen, what);
                        tc.verifyEqual([told('fea_unsettled_want'), told('fea_unsettled_load'), told('fea_unsettled_do')], ...
                            repmat(~l.chosen && ~l.compared, 1, 3), what);
                        n = numel(gbd.fea.analyses());
                        tc.verifyEqual(count(P.Results.Body, 'class="acard"'), n, what);
                        own = R(strcmp({R.arch}, l.arch));
                        tc.verifyEqual(count(P.Results.Body, 'data:image/png;base64'), ...
                            numel(unique({own(~cellfun(@isempty, {own.picture})).analysis})), what);
                        tc.verifyFalse(contains(P.Results.Body, gbd.ui.str('fea_missing', lang{1})), what);
                        tc.verifyFalse(contains(noPictures(P.Results.Body), 'NaN'), what);
                    end
                    ctx.Lang = 'tr';
                end
            end
            tc.verifyEmpty(ctx.Errors);
        end

        function testTheOpenDesignFindsItsResults(tc)
            ctx = shell(tc, tc.Res);
            P = openPage(tc, ctx);
            tc.verifyEqual(P.Engine, '');               % the open design comes first
            tc.verifyEqual(P.Arch, tc.Res.arch);
            tc.verifySubstring(P.EngineList.Items{1}, gbd.ui.str('fea_engine_open', 'tr'));
            % the example as it is in the library: its results are there without a calculation
            for A = gbd.fea.analyses()
                tc.verifyFalse(any(cellfun(@isempty, P.Found.(A.id))), A.id);
            end
            % a propeller with one blade more: the old result of the torsion is not shown
            ctx.Result.params.prop_blades = ctx.Result.params.prop_blades + 1;
            designChanged(P);
            tc.verifyEmpty(P.Found.torsion{1});
            tc.verifySubstring(P.Results.Body, gbd.ui.str('fea_missing', 'tr'));
            ctx.Stale = true;
            shown(P, true);
            tc.verifyEqual(P.Message.Text, gbd.ui.str('fea_stale', 'tr'));
            tc.verifyEmpty(ctx.Errors);
        end

        function testAnArrangementLeftOutByAChoice(tc)
            % the example PT6A asks for a coaxial gearbox: M1 and M3 were not tried, and only the
            % choice of the axis stands in their way. M0 and M4 cannot give its ratio at all
            L = gbd.fea.layoutsOf(tc.Res);
            of = @(L, arch) L(strcmp({L.arch}, arch)).left;
            tc.verifyEqual(cellfun(@(a) of(L, a), {'M0', 'M1', 'M2', 'M3', 'M4'}, 'UniformOutput', false), ...
                {'', 'choice', '', 'choice', ''});
            ctx = shell(tc, tc.Res);
            P = openPage(tc, ctx);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                T = @(id) gbd.ui.str(['fea_' id], lang{1});
                tc.verifyEqual(count(P.Layouts.Body, T('layout_left')), 2);
                tc.verifyEqual(count(P.Layouts.Body, T('layout_none')), 2);
                for arch = {'M1', 'M4'}
                    press(P.Layouts, ['layout:' arch{1}]);
                    tried = strcmp(arch{1}, 'M4');
                    tc.verifyEqual(contains(P.Results.Body, sprintf(T('none_title'), arch{1})), tried);
                    tc.verifyEqual(contains(P.Results.Body, sprintf(T('left_title'), arch{1})), ~tried);
                    tc.verifyEqual(contains(P.Results.Body, T('left_do')), ~tried);
                end
            end
            % with a design chosen for a goal the others are not tried either, and no choice of the
            % inputs would change that
            res = tc.Res;
            k = strcmp({res.candidates.code}, 'M3');
            res.candidates(k).status = 'not_requested';
            [res.candidates(k).reason_tr, res.candidates(k).reason_en] = deal( ...
                gbd.ui.str('goal_other_arrangement', 'tr'), gbd.ui.str('goal_other_arrangement', 'en'));
            tc.verifyEqual(of(gbd.fea.layoutsOf(res), 'M3'), 'goal');
        end

        function testACalculationIsMadeAndKept(tc)
            ctx = shell(tc, tc.Res, true);
            P = openPage(tc, ctx);
            tc.verifyEqual(exportWhy(P), 'fea_export_none');
            tc.verifySubstring(P.Results.Body, 'data-click="calc:torsion"');
            seen = 0;
            addlistener(P, 'ExportsChanged', @(~, ~) count1());
            press(P.Results, 'calc:torsion');
            tc.assertEmpty(ctx.Errors);
            tc.verifyNotEmpty(P.Found.torsion{1});
            tc.verifyGreaterThan(seen, 0);
            tc.verifyEqual(P.Message.Text, char(sayTr('fea_done', numel(P.Found.torsion))));
            tc.verifyEqual(P.Found.torsion{1}.from, 'own');
            tc.verifyEqual(contains(P.Results.Body, 'data:image/png;base64'), ~isempty(P.Found.torsion{1}.picture));
            tc.verifyEmpty(exportWhy(P));
            files = dir(fullfile(tc.Own, '**', '*.mat'));
            tc.verifyNumElements(files, 1);
            % kept: another page, of another session, finds it by its inputs
            other = openPage(tc, ctx);
            tc.verifyEqual(other.Found.torsion{1}.key, P.Found.torsion{1}.key);
            tc.verifyEqual(other.Found.torsion{1}.from, 'own');
            % the numbers are those of the page of the analysis
            c = P.Cases.torsion(1);
            out = gbd.calc.torsion.compute(c.in);
            tc.verifyEqual(P.Found.torsion{1}.out.headline.value, out.headline.value, 'RelTol', 1e-9);

            function count1()
                seen = seen + 1;
            end
        end

        function testStoppedAndFailed(tc)
            ctx = shell(tc, tc.Res, true);
            P = openPage(tc, ctx);
            P.StopFcn = @() true;
            calculate(P, 'torsion');
            tc.verifyEqual(P.Message.Text, char(sayTr('fea_stopped', 0)));
            tc.verifyTrue(all(cellfun(@isempty, P.Found.torsion)));
            P.StopFcn = @broken;
            calculate(P, 'torsion');
            tc.verifyNumElements(ctx.Errors, 1);
            tc.verifySubstring(P.Message.Text, 'something broke');
            P.StopFcn = @() false;                      % the page works again
            calculate(P, 'torsion');
            tc.verifyNotEmpty(P.Found.torsion{1});
        end

        function testWithoutTheToolbox(tc)
            % A computer without the PDE Toolbox: what cannot be calculated is said, not offered.
            t = gbd.calc.shared.toolbox('pde', false);
            tc.addTeardown(@() gbd.calc.shared.toolbox('pde', []));
            ctx = shell(tc, tc.Res, true);
            P = openPage(tc, ctx);
            tc.verifySubstring(P.Results.Body, sprintf(gbd.ui.str('fea_no_toolbox', 'tr'), t.name));
            tc.verifyFalse(contains(P.Results.Body, 'data-click="calc:toothfea"'));
            calculate(P, '');                           % what can be: the torsion
            tc.verifyNotEmpty(P.Found.torsion{1});
            tc.verifyEmpty(P.Found.toothfea{1});
        end

        function testTheAnalysisOpensWithTheValues(tc)
            ctx = shell(tc, []);
            P = openPage(tc, ctx);
            chooseEngine(P, 'ct7_9');
            C = gbd.tools.catalog();
            for A = gbd.fea.analyses()
                press(P.Results, ['open:' A.id]);
                tc.verifyEqual(ctx.Opened, A.tool);
                tc.verifyNotEmpty(ctx.Given.out, A.id);
                fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
                closer = onCleanup(@() delete(fig));
                Q = gbd.tools.CalcPage(uipanel(uigridlayout(fig, [1 1])), ctx, C(strcmp({C.id}, A.tool)));
                take(Q, ctx.Given);
                tc.verifyEqual(Q.In, ctx.Given.in, A.id);
                tc.verifyEqual(Q.Out, ctx.Given.out, A.id);
                tc.verifySubstring(Q.Message.Text, 'CT7', A.id);
                clear closer
            end
            tc.verifyEmpty(ctx.Errors);
        end

        function testACaseChosenIsShown(tc)
            ctx = shell(tc, []);
            P = openPage(tc, ctx);
            chooseEngine(P, 'study_t700');
            C = P.Cases.toothfea;
            tc.assertGreaterThan(numel(C), 1);
            for k = 1:numel(C)
                press(P.Results, sprintf('case:toothfea:%d', k));
                press(P.Results, 'open:toothfea');
                tc.verifyEqual(ctx.Given.in, C(k).in);
            end
        end

        function testReportAndTables(tc)
            ctx = shell(tc, []);
            P = openPage(tc, ctx);
            for id = P.EngineList.ItemsData(2:end)
                chooseEngine(P, id{1});
                B = document(P);
                D = datasets(P);
                tc.assertNotEmpty(B, id{1});
                tc.assertNotEmpty(D, id{1});
                for lang = {'tr', 'en'}
                    name = gbd.ui.choiceName('engine_id', id{1}, lang{1});
                    html = gbd.report.doc.html(B, lang{1});
                    tc.verifySubstring(html, strtok(name), id{1});
                    tc.verifyFalse(contains(noPictures(html), 'NaN'), id{1});
                end
            end
        end
    end
end

% ================================================================ local functions

function html = noPictures(html)
% The page without its pictures, whose letters can spell anything.
html = regexprep(html, 'base64,[^"'']*', '');
end

function tf = broken() %#ok<STOUT>
error('gbd:test:broken', 'something broke');
end

function ctx = shell(tc, res, empty)
% The stand-in shell with the design res; with empty, without the results of the app.
ctx = StubContext();
ctx.Result = res;
library = '';
if nargin > 2 && empty
    library = fullfile(tc.Own, 'none');
    mkdir(library);
end
ctx.FeaFolders = {fullfile(tc.Own, 'fea'), library};
end

function P = openPage(tc, ctx)
fig = uifigure('Visible', 'off', 'Position', [60 60 1440 900]);
tc.addTeardown(@() delete(fig));
P = gbd.tools.design.FeaPage(uipanel(uigridlayout(fig, [1 1], 'Padding', 0), 'BorderType', 'none'), ctx);
end

function press(part, name)
% A click on a part of the page's text, as the browser reports it.
part.Component.HTMLEventReceivedFcn(part.Component, struct('HTMLEventName', 'click', 'HTMLEventData', name));
end

function s = sayTr(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
s = t{1};
end
