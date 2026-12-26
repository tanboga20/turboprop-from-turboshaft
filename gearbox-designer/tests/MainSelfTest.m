classdef MainSelfTest < matlab.unittest.TestCase
%MAINSELFTEST The entry point of the trial executable, GearboxDesignerMain, run in MATLAB.
%   The class setup computes the study once through the script path,
%   ref = designCase('M1'), counts the open figures and runs the self-test
%   of the executable in this MATLAB session, GearboxDesignerMain('--selftest', f), f a
%   JSON file in a temporary folder. The tests check the study inputs of
%   gbd.lib.studyCase (the 39 non-derived inputs in definition order, the three optional
%   ones not given, the helical first stage, the values studyRegistry holds), the JSON
%   file and the struct the call returned (MATLAB not closed, every one of the eight
%   checks passed, the shell's and a calculator's among them, the tools of the menu
%   those of the catalog, no figure left open) and the usage errors. No executable is needed: ExeSmokeTest runs
%   the built one.

    properties
        Ref     % designCase('M1')
        Shown   % the same design settled at its temperatures, as "Hesapla" shows it
        Open    % figures open before the self-test
        File    % the JSON file of the self-test
        J       % what GearboxDesignerMain('--selftest', File) returned
    end

    methods (TestClassSetup)
        function runSelftest(tc)
            tc.Ref = designCase('M1');
            tc.Shown = gbd.size.settle(tc.Ref);
            tc.Open = numel(findall(groot, 'Type', 'figure'));
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            tc.File = fullfile(folder, 'selftest.json');
            tc.J = GearboxDesignerMain('--selftest', tc.File);
        end
    end

    methods (Test)
        function testStudyCase(tc)
            % the non-derived inputs in definition order, every one of them, the three optional
            % ones not given
            % (and the flat rating ones, FlatRatingParamsTest),
            % the study's architecture M1 forced with its helical first stage and no
            % propeller rotation asked for; the run passes with the values of studyRegistry
            S = gbd.lib.studyCase();
            defs = gbd.params.definitions();
            tc.verifyEqual(fieldnames(S)', {defs(~strcmp({defs.kind}, 'derived')).id});
            tc.verifyEqual(S.T_lim_Nm, NaN);
            tc.verifyEqual(S.M_tip_static_max, NaN);
            tc.verifyEqual(S.offset_min_mm, NaN);
            tc.verifyEqual(S.architecture, 'M1');
            tc.verifyEqual(S.stage1_tooth, 'helical');
            tc.verifyEqual(S.prop_rotation, 'any');
            tc.assertTrue(tc.Ref.ok, tc.Ref.message_en);
            tc.verifyEqual(tc.Ref.params, studyRegistry().toStruct());
        end

        function testSelftestJson(tc)
            % the call returned (MATLAB was not closed); the file holds the study's
            % results and this MATLAB's root, the struct returned is the one written
            tc.assertTrue(isstruct(tc.J), 'GearboxDesignerMain returned no struct');
            F = verifySelftestJson(tc, tc.File, tc.Shown);
            tc.verifyEqual(F.matlabroot, matlabroot);
            tc.verifyEqual(fieldnames(tc.J), fieldnames(F));
            tc.verifyTrue(tc.J.ok, tc.J.message);
            tc.verifyEqual(numel(findall(groot, 'Type', 'figure')), tc.Open);
        end

        function testUsageErrors(tc)
            % --selftest without a file, an unknown argument (a string), one argument too many
            f = tc.File;
            tc.verifyError(@() GearboxDesignerMain('--selftest'), 'gbd:main:usage');
            tc.verifyError(@() GearboxDesignerMain("--bogus", f), 'gbd:main:usage');
            tc.verifyError(@() GearboxDesignerMain('--selftest', f, 'x'), 'gbd:main:usage');
        end
    end
end

function F = verifySelftestJson(tc, file, ref)
% The JSON file of a self-test: its fields in order, every one of the eight checks
% passed, the results of the study (ref: designCase('M1'), settled): its mass and
% [1860 2830 416] valid designs, the number of the FEA results and the tools of the menu: those of the catalog in menu order, the 3-D view
% and at least one calculator among them.
F = jsondecode(fileread(file, 'Encoding', 'UTF-8'));
tc.assertEqual(fieldnames(F)', {'ok', 'best_mass_kg', 'n_designs', 'fea_results', ...
    'tools', 'checks', 'matlabroot', 'message'});
tc.verifyTrue(F.ok, F.message);
tc.verifyEmpty(F.message);
tc.assertTrue(ref.ok, ref.message_en);
tc.verifyEqual(F.best_mass_kg, gbd.arch.massOf(ref.R.best), 'AbsTol', 1e-9);
tc.verifyEqual(F.best_mass_kg, studyPins().settled, 'AbsTol', 1e-6);
n = reshape(F.n_designs, 1, []);                    % jsondecode makes a number array a column
tc.verifyEqual(n, [1860 2830 416]);
tc.verifyEqual(n, ref.R.n_designs);
tc.verifyEqual(F.fea_results, height(gbd.fea.library('results')));
tc.assertClass(F.tools, 'cell');                    % jsondecode makes a text array a cellstr
tools = reshape(F.tools, 1, []);
tc.verifyTrue(any(strcmp(tools, 'design.view')), 'the menu lacks the 3-D view');
tc.verifyTrue(any(startsWith(tools, 'calc.')), 'the menu lacks a calculator');
T = gbd.tools.catalog();
tc.verifyEqual(tools, {T.id});
tc.assertEqual(fieldnames(F.checks)', {'window', 'study', 'compute', 'formula', 'fea', ...
    'report', 'shell', 'tool'});
for c = fieldnames(F.checks)'
    tc.verifyTrue(F.checks.(c{1}), c{1});
end
end
