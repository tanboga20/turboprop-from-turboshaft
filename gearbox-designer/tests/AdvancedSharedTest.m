classdef AdvancedSharedTest < matlab.unittest.TestCase
%ADVANCEDSHAREDTEST The parts the advanced analysis tools share: the tooth stiffnesses of
%   ISO 6336-1 against the values the earlier project was tested with, the presence of the
%   optional toolboxes with the name of the one that is missing, and the group of the menu
%   in the catalog and in the window, where a calculator of the group works as one of the
%   calculation group does (page, search, project file, workbook).
%
%   Independent values: turboprop-from-turboshaft, calc/tests/step24_test_cases.csv (TC34
%   the transverse contact ratios, TC35 the stiffnesses), gear data of
%   calc/gear_detail/gd_inputs.m and gd_meshes.m.

    methods (Test)
        function testMeshStiffness(tc)
            % first stage 31/110, sun-planet 37/45 and planet-ring 37/119; the contact
            % ratios are those of the chamfered tips; every line load is above 100 N/mm
            s1 = pair(31, 110, 15, 52, false, 1.564197947);
            [s1.x1, s1.x2] = deal(0.20, -0.20);
            s1.C_R = 1 + log(0.2) / (5 * exp(3.5 / 5));     % web 8 mm of 52 (0.2 at least), rim 3.5 modules
            cases = {
                'first stage', s1,                                        291, 11.94704682, 17.00242129
                'sun-planet',  pair(37, 45, 0, 70, false, 1.640385687),   178, 13.64487825, 20.19836681
                'planet-ring', pair(37, 119, 0, 70, true, 1.705212918),   178, 15.16536873, 23.18647918};
            for k = 1:size(cases, 1)
                [name, g, w, c, c_ga] = cases{k, :};
                s = gbd.calc.shared.meshStiffness(g, w);
                tc.verifyEqual(s.c, c, 'RelTol', 1e-6, name);
                tc.verifyEqual(s.c_ga, c_ga, 'RelTol', 1e-6, name);
                tc.verifyEqual(s.c_gb, 0.85 * c_ga, 'RelTol', 1e-6, name);
                tc.verifyGreaterThan(s.c_th, s.c, name);
            end
        end

        function testMeshStiffnessDefaultsAndLowLoad(tc)
            f = @gbd.calc.shared.meshStiffness;
            g = pair(37, 45, 0, 70, false, 1.6);
            s = f(g, 200);
            % the defaults: no shift, a solid blank, the dedendum 1.25
            [h, h.x1, h.x2, h.C_R, h.hfP] = deal(g, 0, 0, 1, 1.25);
            tc.verifyEqual(f(h, 200), s);
            % the reduction below 100 N/mm, none from there on
            tc.verifyEqual(f(g, 100), s);
            low = f(g, 50);
            tc.verifyEqual(low.c, s.c * 0.5^0.25, 'RelTol', 1e-12);
            tc.verifyEqual(low.c_ga, s.c_ga * 0.5^0.25, 'RelTol', 1e-12);
            tc.verifyEqual(low.c_th, s.c_th);
            % the pair the other way round is the same pair, its shifts with it
            [h.x1, h.x2] = deal(0.3, -0.1);
            r = pair(45, 37, 0, 70, false, 1.6);
            [r.x1, r.x2] = deal(-0.1, 0.3);
            tc.verifyEqual(f(r, 200), f(h, 200));
            % the ring's shift does not enter
            i = pair(37, 119, 0, 70, true, 1.7);
            shifted = i;
            shifted.x2 = 0.4;
            tc.verifyEqual(f(shifted, 200), f(i, 200));
            % the geometry of the gear pair calculator is taken as it is
            G = gbd.calc.gearpair.geometry(struct('z1', 31, 'z2', 110, 'mn', 2, 'alpha_n', 20, 'beta', 15, ...
                'b', 52, 'x1', 0, 'x2', 0, 'internal', false, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, ...
                'aw', [], 'da1', [], 'da2', []));
            tc.verifyEqual(f(G, 200).c_ga, f(gear_geometry(31, 110, 2, 15, 52, false, 20), 200).c_ga, 'RelTol', 1e-12);
        end

        function testToolboxNamesWhatIsMissing(tc)
            f = @gbd.calc.shared.toolbox;
            tc.addTeardown(@release);
            t = f('pde', false);
            tc.verifyFalse(t.ok);
            tc.verifyEqual(t.name, 'Partial Differential Equation Toolbox');
            tc.verifySubstring(t.reason_tr, 'Partial Differential Equation Toolbox');
            tc.verifySubstring(t.reason_en, 'Partial Differential Equation Toolbox');
            tc.verifyNotEqual(t.reason_tr, t.reason_en);
            tc.verifyEqual(f('pde'), t, 'fixed until released');
            t = f('pde', true);
            tc.verifyTrue(t.ok);
            tc.verifyEqual({t.reason_tr, t.reason_en}, {'', ''});
            % the first of the products that is missing gives the name
            cases = {false, 'Simulink'; [true false false], 'Simscape'; [true true false], 'Simscape Driveline'
                [false true true], 'Simulink'};
            for k = 1:size(cases, 1)
                t = f('simscape', cases{k, 1});
                tc.verifyFalse(t.ok);
                tc.verifyEqual(t.name, cases{k, 2});
                tc.verifySubstring(t.reason_tr, [cases{k, 2} ' gerekir']);
                tc.verifySubstring(t.reason_en, [cases{k, 2} ' is required']);
            end
            tc.verifyTrue(f('simscape', true).ok);
            tc.verifyTrue(f('pde').ok, 'each id has its own answer');
            tc.verifyError(@() f('matlab'), 'gbd:calc:toolbox');
            tc.verifyError(@() f('simscape', [true false]), 'gbd:calc:toolbox');
        end

        function testToolboxFollowsTheInstallation(tc)
            % released, the answer is that of this computer: a product whose folder is taken
            % off the path is missing, without an error or a warning
            f = @gbd.calc.shared.toolbox;
            release();
            products = {'pde', 'femodel', 'PDE_Toolbox', 'Partial Differential Equation Toolbox'
                'simscape', 'sdl_lib', 'SimDriveline', 'Simscape Driveline'};
            for k = 1:size(products, 1)
                [id, file, feature, name] = products{k, :};
                t = tc.verifyWarningFree(@() f(id, []));
                there = ~isempty(which(file)) && license('test', feature);
                if ~there
                    tc.verifyFalse(t.ok, id);
                    continue
                end
                tc.assertTrue(t.ok, t.reason_en);
                tc.verifyEqual(t.name, name);
                before = path;
                back = onCleanup(@() path(before));
                while ~isempty(which(file))
                    rmpath(pathFolder(which(file)));
                end
                t = tc.verifyWarningFree(@() f(id));
                tc.verifyFalse(t.ok, id);
                tc.verifyEqual(t.name, name);
                clear back
                tc.verifyTrue(f(id).ok, id);
            end
        end

        function testCatalogGroup(tc)
            % the group stands after the calculations, with its four tools in order; a
            % tool is listed once its package is there
            T = gbd.tools.catalog('All');
            tc.verifyEqual(unique({T.group}, 'stable'), {'design', 'calc', 'advanced', 'cad', 'production', 'reports', 'help'});
            C = T(strcmp({T.group}, 'advanced'));
            tc.verifyEqual({C.id}, {'advanced.toothfea', 'advanced.carrierfea', 'advanced.housingfea', 'advanced.housingtherm', 'advanced.torsion'});
            tc.verifyEqual({gbd.ui.str('group_advanced', 'tr'), gbd.ui.str('group_advanced', 'en')}, ...
                {'İleri analiz', 'Advanced analysis'});
            listed = gbd.tools.catalog();
            there = arrayfun(@(e) ~isempty(which(func2str(e.calc))), C);
            tc.verifyEqual(ismember({C.id}, {listed.id}), there);
        end

        function testAToolOfTheGroupIsACalculator(tc)
            % a stand-in calculator of the group, given last: the menu shows its group
            % between the calculations and the CAD tools, the search finds it, its page
            % computes, the project keeps its inputs and computes it again, and the
            % workbook has its sheet
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            T = gbd.tools.catalog();
            e = stubcalc.entry();
            [e.id, e.group] = deal('advanced.stub', 'advanced');
            tools = [T(~strcmp({T.group}, 'advanced')), e];
            app = openWindow(tc, tools);
            groups = app.Menu.Children;
            tc.verifyEqual({groups.NodeData}, {'design', 'calc', 'advanced', 'cad', 'production', 'reports', 'help'});
            tc.verifyEqual(groups(3).Text, 'İleri analiz');
            tc.verifyEqual(toolIds(app, 'advanced'), {e.id});
            tc.verifyTrue(ismember(e.id, searchTools(app, 'Taslak mil')));
            openTool(app, e.id);
            P = toolPage(app, e.id);
            tc.verifyClass(P, 'gbd.tools.CalcPage');
            setInput(P, 'd_mm', 72);
            compute(P);
            out = toolResult(app, e.id);
            tc.assertNotEmpty(out);
            fig = uifigure('Visible', 'off');
            tc.addTeardown(@() delete(fig));
            excel = gbd.tools.reports.ExcelPage(uipanel(fig), app, 'Tools', tools);
            book = exportWorkbook(excel, folder);
            tc.assertNotEmpty(book, excel.Message.Text);
            tc.verifyTrue(ismember(e.title_tr, cellstr(sheetnames(book))));
            file = saveProject(app, fullfile(folder, 'stub'));
            other = openWindow(tc, tools);
            openProject(other, file);
            tc.verifyEqual(toolInputs(other, e.id).d_mm, 72);
            tc.verifyEqual(toolResult(other, e.id).headline, out.headline);
            tc.verifyEqual(currentTool(other), currentTool(app));
            tc.verifyEmpty(other.LastError);
        end
    end
end

function g = pair(z1, z2, beta_deg, b, internal, eps_alpha)
% A pair of module 2 mm and 20 degrees with the contact ratio given.
g = gear_geometry(z1, z2, 2, beta_deg, b, internal, 20);
g.eps_alpha = eps_alpha;
end

function release()
% The answers of the toolbox check are those of this computer again.
gbd.calc.shared.toolbox('pde', []);
gbd.calc.shared.toolbox('simscape', []);
end

function folder = pathFolder(file)
% The folder of the path a file is found by: that of its class folder for a class.
folder = fileparts(file);
[parent, name] = fileparts(folder);
if startsWith(name, '@')
    folder = parent;
end
end

function app = openWindow(tc, tools)
% A hidden window with the tools given, deleted after the test.
app = GearboxDesigner('Visible', 'off', 'Tools', tools);
tc.addTeardown(@delete, app);
end
