classdef FlatRatingParamsTest < matlab.unittest.TestCase
%FLATRATINGPARAMSTEST Flat rating in the parameter model: the inputs P_req_kW, dT_hot_C,
%   h_TO_m, T_corner_C and flat_pct of step 1, the flat-rated power and torque that size
%   the gearbox, and the rules that bound the rating (gbd.params.definitions).
%   Without a rating (flat_pct not given) every number of the study's run is the one it
%   had before these inputs (tests/fixtures/study_numbers.json, written by studyNumbers
%   before them); with one the take-off torque comes from the flat-rated power and the
%   design torque from the torque limit lowered by the same share. The rating is bounded
%   from below by the hottest day it must hold its power on (gbd.phys.flatRating) and
%   from above by the power the aircraft needs, which must itself be within what the
%   engine gives on that day; an engine change keeps the rating and judges it again. The
%   messages name no parameter id once made readable, the inputs keep their values
%   through a project file, and the first trace entry follows the flat-rated chain.

    properties (Constant)
        P_ct7 = 1305      % CT7-9B normal take-off power [kW], EASA TCDS IM.E.010 PDF p. 13
        T_lim_ct7 = 692   % its torque limit [N·m], EASA TCDS IM.E.010 PDF p. 20
        n_ct7 = 22000     % its output speed [rpm], EASA TCDS IM.E.010 PDF p. 19
        P_study = 895     % the study's take-off power [kW] (data/engines.csv, study_t700)
    end

    properties
        Study             % the study's run, gbd.run(gbd.lib.studyCase())
    end

    methods (TestClassSetup)
        function runStudy(tc)
            tc.Study = gbd.run(gbd.lib.studyCase());
            tc.assertTrue(tc.Study.ok, tc.Study.message);
        end
    end

    methods (Test)
        function testNaNKeepsEverything(tc)
            % every number of the study's trace and of its parameters known before, the
            % same double, and the mass
            file = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'study_numbers.json');
            F = traceFixture('read', file);
            run = F(strcmp({F.id}, 'run.params'));
            ids = {run.inputs.name};
            out = fullfile(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder, 'n.json');
            traceFixture('write', out, studyNumbers(tc.Study, ids));
            tc.verifyEqual(readLines(out), readLines(file));
            tc.verifyEqual(tc.Study.R.best.mass.total, 78.711783, 'AbsTol', 5e-7);
            % the new values: no rating, the engine's own power
            S = tc.Study.params;
            tc.verifyTrue(isnan(S.flat_pct));
            tc.verifyTrue(isequal(S.P_rated_kW, S.P_TO_kW));
            tc.verifyTrue(isnan(S.T_lim_rated_Nm));
            tc.verifyEqual(S.flat_pct_min, 0, 'AbsTol', 1e-12);
            tc.verifyTrue(isnan(S.flat_pct_max));
            tc.verifyFalse(any(contains(entryOf(tc.Study.trace, 'derived.torque').note_tr, 'Flat rating')));
            tc.verifyFalse(gbd.lib.differsFromStudy(S));
        end

        function testCT7FlatRatedTorque(tc)
            reg = ct7Registry(tc);
            reg.set('flat_pct', 100 * (1 - tc.P_study / tc.P_ct7));
            tc.verifyEqual(reg.value('T_corner_C'), 34);                 % from the library
            w = 2 * pi * tc.n_ct7 / 60;
            tc.verifyEqual(reg.value('P_rated_kW'), tc.P_study, 'RelTol', 1e-9);
            tc.verifyEqual(reg.value('T_TO_Nm'), 1000 * tc.P_study / w, 'RelTol', 1e-9);
            lim = tc.T_lim_ct7 * tc.P_study / tc.P_ct7;
            tc.verifyEqual(reg.value('T_lim_rated_Nm'), lim, 'RelTol', 1e-9);
            tc.verifyEqual(reg.value('T_design_Nm'), max(1000 * tc.P_study / w, lim), 'RelTol', 1e-9);
            tc.verifyEqual(reg.value('T_design_Nm'), lim, 'RelTol', 1e-9);   % the limit governs
            tc.verifyEqual(reg.value('T_MC_Nm'), 1000 * tc.P_study / w, 'RelTol', 1e-9);
            tc.verifyEqual(reg.value('T_prop_Nm'), ...
                1000 * tc.P_study / (2 * pi * reg.value('n_prop_rpm') / 60), 'RelTol', 1e-9);
            % the design torque reaches the sizing
            tc.verifyEqual(gbd.arch.baseInputs(reg.toStruct()).T_PT, reg.value('T_design_Nm'));
            tc.verifyTrue(gbd.lib.differsFromStudy(reg.toStruct()));
        end

        function testRangeEndsAreThoseOfTheModel(tc)
            reg = ct7Registry(tc);
            reg.set('P_req_kW', 900);
            reg.set('dT_hot_C', 40);
            reg.set('h_TO_m', 1000);
            R = gbd.phys.flatRating(tc.P_ct7, 34, 900, 40, 1000, NaN);
            tc.verifyEqual(reg.value('flat_pct_min'), R.pct_min, 'RelTol', 1e-12);
            tc.verifyEqual(reg.value('flat_pct_max'), R.pct_max, 'RelTol', 1e-12);
        end

        function testRuleTooSmall(tc)
            % a rating too small for the hottest day: the engine holds its power only up
            % to ISA+19 °C (34 °C), the day asked for is ISA+40 °C
            reg = ct7Registry(tc);
            reg.set('P_req_kW', 900);
            reg.set('dT_hot_C', 40);
            reg.set('flat_pct', 0);
            tc.verifyEqual(reg.value('flat_pct_min'), 100 * 0.011839 * 21, 'RelTol', 1e-9);
            tc.verifyEqual(reg.value('flat_pct_max'), 100 * (1 - 900 / tc.P_ct7), 'RelTol', 1e-12);
            c = conflictOn(reg, 'flat_pct');
            tc.assertNotEmpty(c);
            tc.verifySubstring(c.msg_tr, 'ISA+');
            tc.verifySubstring(c.msg_tr, 'ISA+19 °C');
            tc.verifySubstring(c.msg_tr, 'ISA+40 °C');
            tc.verifySubstring(c.msg_en, 'ISA+19 °C');
            tc.verifyEqual(c.lo, reg.value('flat_pct_min'), 'RelTol', 1e-12);
            verifyNoRawIds(tc, c);
            tc.verifyEmpty(conflictOn(reg, 'P_req_kW'));               % 900 kW within 980.6 kW
            tc.verifyFalse(reg.stepComplete(1));
            reg.set('flat_pct', 25);
            tc.verifyEmpty(conflictOn(reg, 'flat_pct'));
            tc.verifyTrue(reg.stepComplete(1));
        end

        function testRuleTooLarge(tc)
            reg = ct7Registry(tc);
            reg.set('P_req_kW', 1000);
            reg.set('flat_pct', 60);
            c = conflictOn(reg, 'flat_pct');
            tc.assertNotEmpty(c);
            tc.verifySubstring(c.msg_tr, 'altında kalır');
            tc.verifySubstring(c.msg_tr, '522 kW');
            tc.verifySubstring(c.msg_en, 'stays below');
            tc.verifyEqual(c.hi, 100 * (1 - 1000 / tc.P_ct7), 'RelTol', 1e-12);
            verifyNoRawIds(tc, c);
        end

        function testInsufficientEngine(tc)
            % the power the aircraft needs above what the engine gives on the hottest day
            reg = ct7Registry(tc);
            reg.set('dT_hot_C', 40);
            reg.set('P_req_kW', 1000);
            c = conflictOn(reg, 'P_req_kW');
            tc.assertNotEmpty(c);
            tc.verifyEqual(c.hi, tc.P_ct7 * (1 - 0.011839 * 21), 'RelTol', 1e-9);
            tc.verifyTrue(all(ismember({'P_TO_kW', 'dT_hot_C'}, c.with)), strjoin(c.with));
            tc.verifySubstring(c.msg_tr, 'ISA+40 °C');
            P = reg.explain('P_req_kW');
            tc.verifyTrue(any(strcmp({P.fixes.id}, 'dT_hot_C') & strcmp({P.fixes.direction}, 'down')));
            % the messages name no id once made readable
            verifyNoRawIds(tc, c);
            % an airfield above sea level is named with the day
            reg.set('h_TO_m', 1500);
            tc.verifySubstring(conflictOn(reg, 'P_req_kW').msg_tr, 'ISA+40 °C, 1.500 m');
        end

        function testRatingOnlyNeedsNoRequest(tc)
            % a rating given alone, without the power the aircraft needs, completes step 1
            reg = studyRegistry();
            reg.set('flat_pct', 10);
            tc.verifyEmpty(reg.conflicts());
            tc.verifyTrue(reg.stepComplete(1));
            tc.verifyTrue(isnan(reg.value('flat_pct_max')));
            tc.verifyEqual(reg.value('P_rated_kW'), 0.9 * tc.P_study, 'RelTol', 1e-12);
        end

        function testEngineChangeKeepsPct(tc)
            reg = ct7Registry(tc);
            reg.set('P_req_kW', 895);
            reg.set('flat_pct', 31);
            tc.verifyEmpty(conflictOn(reg, 'flat_pct'));
            tc.verifyEmpty(conflictOn(reg, 'P_req_kW'));
            gbd.lib.applyEngine(reg, 'study_t700');
            tc.verifyEqual(reg.value('flat_pct'), 31);
            tc.verifyEqual(reg.value('P_req_kW'), 895);
            tc.verifyTrue(isnan(reg.value('T_corner_C')));               % the study gives none
            tc.verifyEqual(reg.value('P_rated_kW'), tc.P_study * 0.69, 'RelTol', 1e-12);
            c = conflictOn(reg, 'flat_pct');
            tc.assertNotEmpty(c);
            tc.verifySubstring(c.msg_tr, 'altında kalır');
            gbd.lib.applyEngine(reg, 'ct7_9');
            tc.verifyEmpty(conflictOn(reg, 'flat_pct'));
            tc.verifyEqual(reg.value('T_corner_C'), 34);
        end

        function testProjectFileKeepsTheRating(tc)
            reg = ct7Registry(tc);
            reg.set('P_req_kW', 895);
            reg.set('dT_hot_C', 19);
            reg.set('h_TO_m', 250);
            reg.set('flat_pct', 100 * (1 - tc.P_study / tc.P_ct7));
            ids = {'P_req_kW', 'dT_hot_C', 'h_TO_m', 'T_corner_C', 'flat_pct'};
            inputs = struct();
            for id = ids
                inputs.(id{1}) = struct('value', reg.value(id{1}), 'source', char(reg.source(id{1})));
            end
            P = struct('schema', 'rgbproj', 'version', 1, 'units', 'SI-mm', 'language', 'tr', ...
                'design', struct('inputs', inputs), ...
                'tools', containers.Map('KeyType', 'char', 'ValueType', 'any'), ...
                'ui', struct('lastTool', 'design.trace'));
            [Q, notes] = gbd.project.decode(gbd.project.encode(P));
            tc.verifyEmpty(notes);
            for id = ids
                tc.verifyEqual(Q.design.inputs.(id{1}).value, reg.value(id{1}), 'RelTol', 1e-14, id{1});
                tc.verifyEqual(Q.design.inputs.(id{1}).source, char(reg.source(id{1})), id{1});
            end
        end

        function testTorqueEntryFollowsTheRating(tc)
            % the first trace entry with a rating: its rows, relations and texts, in the
            % study's trace, with and without a torque limit
            T = tc.Study.trace;
            for withLimit = [false true]
                reg = studyRegistry();
                if withLimit
                    reg.set('T_lim_Nm', 1.2 * tc.Study.params.T_TO_Nm);
                end
                reg.set('flat_pct', 10);
                S = reg.toStruct();
                E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
                tc.verifyEqual(E(1).id, 'derived.flat');                    % the rating first
                e = gbd.arch.sharedEntries('stages', entryOf(E, 'derived.torque'), ...
                    T(startsWith({T.id}, 'stage')));
                tc.verifyEqual(rowOf(e, 'r_flat'), 10);
                tc.verifyEqual(rowOf(e, 'P_rated'), 0.9 * tc.P_study, 'RelTol', 1e-12);
                tc.verifyEqual(rowOf(e, 'T_design'), S.T_design_Nm);
                tc.verifySubstring(e.note_tr, 'Flat rating uygulandı');
                tc.verifySubstring(e.note_en, 'A flat rating applies');
                tc.verifySubstring(e.formula_tex, 'P_{rated}');
                if withLimit
                    tc.verifyEqual(rowOf(e, 'T_lim,rated'), 1.08 * tc.Study.params.T_TO_Nm, 'RelTol', 1e-12);
                    tc.verifyEqual(S.T_design_Nm, S.T_lim_rated_Nm);
                else
                    tc.verifyEqual(S.T_design_Nm, S.T_TO_Nm);
                end
                U = T;
                U(strcmp({U.id}, 'derived.torque')) = e;
                U = [orderfields(E(1), U(1)); U(:)];                           % with derived.flat
                verifyGuide(tc, U);
                verifyTraceTexts(tc, [E(1), orderfields(e, E(1))]);
                tc.verifySubstring(e.reference_tr, 'max(P_rated/ω, T_lim,rated)');
                tc.verifyTrue(any(contains(e.guide_en.design, 'P_rated = P_TO·(1 − r_flat/100)')), ...
                    strjoin(e.guide_en.design, ' | '));
            end
        end
    end
end

function reg = ct7Registry(tc)
% The study's registry with the CT7-9B engine of the library (its corner temperature
% 34 °C), no rating and no request yet.
reg = studyRegistry();
gbd.lib.applyEngine(reg, 'ct7_9');
tc.assertEqual(reg.value('P_TO_kW'), tc.P_ct7);
end

function verifyNoRawIds(tc, c)
% The messages of the conflict c name no parameter id once made readable, in both
% languages.
for lang = {'tr', 'en'}
    txt = gbd.ui.readableText(c.(['msg_' lang{1}]), lang{1});
    tc.verifyEmpty(rawIds(txt, lang{1}), txt);
end
end

function c = conflictOn(reg, id)
% The conflict of input id ([] when it has none).
c = reg.conflicts();
c = c(strcmp({c.id}, id));
end

function x = rowOf(e, name)
% The value of the row name of the trace entry e: an output, else an input.
if any(strcmp(e.outputs.name, name))
    x = valueOf(e.outputs, name);
else
    x = valueOf(e.inputs, name);
end
end

function L = readLines(file)
% The lines of a text file.
L = splitlines(string(fileread(file, 'Encoding', 'UTF-8')));
end
