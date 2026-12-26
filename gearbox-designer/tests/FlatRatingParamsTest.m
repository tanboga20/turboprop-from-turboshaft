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
        Study             % the study's run, designCase('M1')
    end

    methods (TestClassSetup)
        function runStudy(tc)
            tc.Study = designCase('M1');
            tc.assertTrue(tc.Study.ok, tc.Study.message);
        end
    end

    methods (Test)
        function testNaNKeepsEverything(tc)
            % every number of the study's trace and of its parameters known before, and the mass.
            % The last digits of a double differ between two processors (4.4e-12 of u_a), so a
            % number is compared to 1e-9 of itself and every name and unit as it is written
            file = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'study_numbers.json');
            F = traceFixture('read', file);
            run = F(strcmp({F.id}, 'run.params'));
            ids = {run.inputs.name};
            out = fullfile(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder, 'n.json');
            traceFixture('write', out, studyNumbers(tc.Study, ids));
            [now, before] = deal(fileread(out, 'Encoding', 'UTF-8'), fileread(file, 'Encoding', 'UTF-8'));
            number = '(?<=": )-?\d[\d.eE+-]*(?=[,}])';
            tc.verifyEqual(splitlines(string(regexprep(now, number, '#'))), splitlines(string(regexprep(before, number, '#'))));
            tc.verifyEqual(str2double(regexp(now, number, 'match')), str2double(regexp(before, number, 'match')), 'RelTol', 1e-9, 'AbsTol', 1e-12);
            tc.verifyEqual(gbd.arch.massOf(tc.Study.R.best), studyPins().drawn, 'AbsTol', 1e-6);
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
            tc.verifySubstring(c.msg_tr, 'uçağa yetmez');
            tc.verifySubstring(c.msg_tr, '522 kW');
            tc.verifySubstring(c.msg_en, 'not enough for the aircraft');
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

        function testShortByLittleReadsShort(tc)
            % 1289.58 kW against the 1289.55 kW the CT7 gives on an ISA+20 °C day: the
            % reason gives the engine's power rounded down, as its advice does, so the two
            % numbers of the message never read equal (to nearest both are 1.289,6)
            reg = ct7Registry(tc);
            reg.set('dT_hot_C', 20);
            reg.set('P_req_kW', 1289.58);
            c = conflictOn(reg, 'P_req_kW');
            tc.assertNotEmpty(c);
            tc.assertLessThan(c.hi, 1289.58);
            tc.assertEqual(gbd.ui.fmt(c.hi, 'tr'), gbd.ui.fmt(1289.58, 'tr'));
            verifySays(tc, c.msg_tr, {'kW', gbd.ui.fmt(c.hi, 'tr', 'Round', 'down')});
            verifySays(tc, c.msg_en, {'kW', gbd.ui.fmt(c.hi, 'en', 'Round', 'down')});
            tc.verifyFalse(contains(c.msg_tr, ['en çok ' gbd.ui.fmt(c.hi, 'tr') ' kW']));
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
            tc.verifySubstring(c.msg_tr, 'uçağa yetmez');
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
            % study's trace, without a torque limit, with one above the flat-rated take-off
            % torque (it sets the design torque) and with one below it (the
            % take-off torque sets it); the note says which, with both numbers
            T = tc.Study.trace;
            T_TO = tc.Study.params.T_TO_Nm;                % the study's, without a rating
            for limit = [NaN 1.2 0.9]
                reg = studyRegistry();
                if ~isnan(limit)
                    reg.set('T_lim_Nm', limit * T_TO);
                end
                reg.set('flat_pct', 10);
                S = reg.toStruct();
                in = gbd.arch.baseInputs(S);
                E = gbd.arch.sharedEntries(S, in);
                tc.verifyEqual(E(1).id, 'derived.flat');                    % the rating first
                e = gbd.arch.sharedEntries('stages', entryOf(E, 'derived.torque'), ...
                    T(startsWith({T.id}, 'stage')));
                tc.verifyEqual(rowOf(e, 'r_flat'), 10);
                tc.verifyEqual(rowOf(e, 'P_rated'), 0.9 * tc.P_study, 'RelTol', 1e-12);
                tc.verifyEqual(rowOf(e, 'T_TO'), 0.9 * T_TO, 'RelTol', 1e-12);
                tc.verifyEqual(rowOf(e, 'T_design'), S.T_design_Nm);
                tc.verifySubstring(e.note_tr, 'Flat rating uygulandı');
                tc.verifySubstring(e.note_en, 'A flat rating applies');
                tc.verifyFalse(contains(e.note_tr, 'dişli kutusunu boyutlandıran güç P_rated'));
                tc.verifyFalse(contains(e.note_en, 'the power that sizes the gearbox P_rated'));
                tc.verifySubstring(e.formula_tex, 'P_{rated}');
                % the binding sentence, built here from the numbers of the rule
                % T_design = max(T_TO, T_lim,rated) and P_design = T_design ω_out/1000
                w = 2 * pi * S.n_out_rpm / 60;
                switch limit
                    case 1.2                                   % 1.08 T_TO above 0.9 T_TO
                        tc.verifyEqual(rowOf(e, 'T_lim,rated'), 1.08 * T_TO, 'RelTol', 1e-12);
                        tc.verifyEqual(S.T_design_Nm, S.T_lim_rated_Nm);
                        expect = bindsLimit(1.08 * T_TO, 0.9 * T_TO, 0.9 * tc.P_study, 1.08 * T_TO * w / 1000);
                    case 0.9                                   % 0.81 T_TO below 0.9 T_TO
                        tc.verifyEqual(rowOf(e, 'T_lim,rated'), 0.81 * T_TO, 'RelTol', 1e-12);
                        tc.verifyEqual(S.T_design_Nm, S.T_TO_Nm);
                        expect = bindsTakeoff(0.9 * T_TO, 0.81 * T_TO, 0.9 * T_TO * w / 1000);
                    otherwise
                        tc.verifyEqual(S.T_design_Nm, S.T_TO_Nm);
                        expect = bindsTakeoff(0.9 * T_TO, NaN, 0.9 * T_TO * w / 1000);
                end
                for lang = {'tr', 'en'}
                    tc.verifySubstring(e.(['note_' lang{1}]), expect.(lang{1}));
                    tc.verifyTrue(any(contains(E(1).(['guide_' lang{1}]).meaning, expect.(lang{1}))), ...
                        strjoin(E(1).(['guide_' lang{1}]).meaning, ' | '));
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

        function testRecommendedRatingNamesTheBindingLimit(tc)
            % the CT7 for 895 kW on an ISA+20 °C day at its recommended rating: the
            % flat-rated torque limit,
            % 692 (1 − r/100) N·m (EASA TCDS IM.E.010 PDF p. 20), is above the take-off
            % torque of 895 kW at 22 000 rpm, so it sets the design torque and the gearbox
            % is sized with more power than 895 kW; the trace says so with both numbers
            reg = ct7Registry(tc);
            reg.set('P_req_kW', 895);
            reg.set('dT_hot_C', 20);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertEqual(F.R.status, 'recommended');
            reg.set('flat_pct', F.R.pct_rec);
            S = reg.toStruct();
            w = 2 * pi * tc.n_ct7 / 60;
            T_lim = tc.T_lim_ct7 * (1 - F.R.pct_rec / 100);
            T_TO = 1000 * 895 / w;
            tc.assertGreaterThan(T_lim, T_TO);
            tc.verifyEqual(S.T_design_Nm, T_lim, 'RelTol', 1e-12);
            E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
            expect = bindsLimit(T_lim, T_TO, 895, T_lim * w / 1000);
            verifySays(tc, expect.tr, {'T_lim,rated', 'T_TO', 'P_rated', 'P_design', 474.59, 'N·m', ...
                388.48, 895, 'kW', 1093.4, 'tasarım', 'tork'});
            t = entryOf(E, 'derived.torque');
            for lang = {'tr', 'en'}
                tc.verifySubstring(t.(['note_' lang{1}]), expect.(lang{1}));
                tc.verifyTrue(any(contains(E(1).(['guide_' lang{1}]).meaning, expect.(lang{1}))), ...
                    strjoin(E(1).(['guide_' lang{1}]).meaning, ' | '));
            end
            tc.verifyEqual(valueOf(t.outputs, 'P_design'), T_lim * w / 1000, 'RelTol', 1e-12);
        end
    end
end

function s = bindsLimit(T_lim, T_TO, P_rated, P_design)
% What the trace says, in both languages, when the flat-rated torque limit T_lim
% [N·m] sets the design torque above the take-off torque T_TO [N·m].
n = @(x, lang) gbd.ui.fmtShort(x, lang);
s.tr = sprintf(['Tasarım torkunu motorun kısılmış tork sınırı belirler (T_lim,rated = %s N·m). Kısılmış güçten ' ...
    'gelen kalkış torku daha küçüktür (T_TO = %s N·m). Bu yüzden dişli kutusu, kısılmış güçten (P_rated = %s kW) ' ...
    'daha büyük bir güçle boyutlandırılır: P_design = %s kW.'], n(T_lim, 'tr'), n(T_TO, 'tr'), n(P_rated, 'tr'), ...
    n(P_design, 'tr'));
s.en = sprintf(['The design torque is the reduced torque limit of the engine (T_lim,rated = %s N·m). The take-off ' ...
    'torque from the reduced power is smaller (T_TO = %s N·m). The gearbox is therefore sized for more than the ' ...
    'reduced power (P_rated = %s kW): P_design = %s kW.'], n(T_lim, 'en'), n(T_TO, 'en'), n(P_rated, 'en'), ...
    n(P_design, 'en'));
end

function s = bindsTakeoff(T_TO, T_lim, P_design)
% What the trace says, in both languages, when the take-off torque T_TO [N·m] sets the
% design torque: the flat-rated torque limit T_lim [N·m] not above it, or not given (NaN).
n = @(x, lang) gbd.ui.fmtShort(x, lang);
if isnan(T_lim)
    s.tr = sprintf(['Motorun tork sınırı girilmedi. Bu yüzden tasarım torku, kısılmış güçten gelen kalkış ' ...
        'torkudur (T_TO = %s N·m). Dişli kutusu kısılmış güçle boyutlandırılır: P_design = P_rated = %s kW.'], ...
        n(T_TO, 'tr'), n(P_design, 'tr'));
    s.en = sprintf(['No torque limit was entered for the engine. The design torque is therefore the take-off torque ' ...
        'from the reduced power (T_TO = %s N·m). The gearbox is sized for the reduced power: P_design = P_rated = ' ...
        '%s kW.'], n(T_TO, 'en'), n(P_design, 'en'));
else
    s.tr = sprintf(['Tasarım torkunu, kısılmış güçten gelen kalkış torku belirler (T_TO = %s N·m). Motorun kısılmış ' ...
        'tork sınırı bundan büyük değildir (T_lim,rated = %s N·m). Dişli kutusu kısılmış güçle boyutlandırılır: ' ...
        'P_design = P_rated = %s kW.'], n(T_TO, 'tr'), n(T_lim, 'tr'), n(P_design, 'tr'));
    s.en = sprintf(['The design torque is the take-off torque from the reduced power (T_TO = %s N·m). The reduced ' ...
        'torque limit of the engine is not above it (T_lim,rated = %s N·m). The gearbox is sized for the reduced ' ...
        'power: P_design = P_rated = %s kW.'], n(T_TO, 'en'), n(T_lim, 'en'), n(P_design, 'en'));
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
