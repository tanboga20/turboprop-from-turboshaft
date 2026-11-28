classdef M1Test < matlab.unittest.TestCase
%M1TEST The M1 adapter: search without files, input mapping, screening and trace.
%   The first five tests are those of the plan. The others cover the ratio limits of
%   the parameter model, the mapping onto the legacy inputs, a coaxial layout, the
%   trace of a failed run, sets without a valid design, malformed inputs and the
%   content of the study trace (shared study run of the class setup).

    properties (Constant)
        Ids = {'derived.torque', 'derived.ratio', 'derived.tip', 'arch.m1.screen', ...
            'teeth.rules', 'stage1', 'stage2', 'layout.shafts', 'layout.bearings', ...
            'layout.critical', 'mass', 'select'};
    end

    properties
        Study   % the study run through the adapter: R, ok, msg and the trace entries E
    end

    methods (TestClassSetup)
        function runStudy(tc)
            rec = gbd.trace.Recorder();
            [R, ok, msg] = gbd.arch.m1.run(studyRegistry().toStruct(), rec);
            tc.Study = struct('R', R, 'ok', ok, 'msg', msg, 'E', rec.entries());
        end
    end

    methods (Test)
        % ---- the plan's tests
        function testSearchEqualsLegacyRun(tc)
            useLegacyWorkFolder(tc);    % run_rgb_sizing runs test_rgb_sizing, which reads calc/tests/
            in = rgb_inputs(); R1 = run_rgb_sizing(fullfile(pwd, 'out'), in); R2 = rgb_search(in);
            tc.verifyEqual(R2.n_designs, R1.n_designs);
            tc.verifyEqual(R2.best.mass.total, R1.best.mass.total, 'AbsTol', 1e-12);
            % the same fields, sets, per-N selection and overall selection
            tc.verifyEqual(fieldnames(R2), fieldnames(R1));
            tc.verifyEqual(R2.n_sets, R1.n_sets);
            tc.verifyEqual(cellfun(@(L) L.mass.total, R2.best_N), ...
                cellfun(@(L) L.mass.total, R1.best_N), 'AbsTol', 1e-12);
            tc.verifyEqual(R2.best.t, R1.best.t);
        end

        function testStudyThroughAdapter(tc)
            rec = gbd.trace.Recorder(); [R, ok] = gbd.arch.m1.run(studyRegistry().toStruct(), rec);
            tc.verifyTrue(ok); tc.verifyEqual(R.n_designs, [2054 3158 521]);
            % Recorder.ids gives a column (TraceTest); the plan writes the ids as a row
            tc.verifyEqual(reshape(rec.ids(), 1, []), {'derived.torque','derived.ratio','derived.tip','arch.m1.screen','teeth.rules', ...
                'stage1','stage2','layout.shafts','layout.bearings','layout.critical','mass','select'});
        end

        function testDesignTorqueDrivesLegacyInputs(tc)
            S = studyRegistry().toStruct(); S.T_design_Nm = 450;    % toStruct değeri; adaptör bunu kullanır
            in = gbd.arch.m1.toLegacyInputs(S);
            tc.verifyEqual(in.T_PT, 450, 'AbsTol', 1e-12);
            tc.verifyEqual(in.P / 1e3, 1036.726, 'AbsTol', 1e-3);
            tc.verifyEqual(in.K_over, 1.375, 'AbsTol', 1e-12);
        end

        function testRatioOutsideM1Range(tc)                 % Review Focus 2
            S = studyRegistry().toStruct(); S.n_out_rpm = 12000; S.n_prop_rpm = 2000;   % i = 6
            [R, ok, msg] = gbd.arch.m1.run(S, gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifySubstring(msg, '6.93');
        end

        function testNoToothSetFound(tc)                     % Review Focus 2
            S = studyRegistry().toStruct(); S.planet_counts = 5; S.n_prop_rpm = 660;   % i = 33,3: beş planet sığmaz
            [~, ok, msg] = gbd.arch.m1.run(S, gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyNotEmpty(msg);
        end

        % ---- ratio limits and input mapping
        function testRatioRangeEqualsParameterModel(tc)
            % the propeller speed rule of gbd.params.definitions uses the same limits
            [lo, hi] = gbd.arch.m1.ratioRange(rgb_inputs());
            [~, ~, k] = gbd.params.definitions();
            tc.verifyEqual([lo, hi], [k.M1_ratio_min, k.M1_ratio_max]);
            tc.verifyEqual([lo, hi], [6.933, 37.156]);
        end

        function testStudyMapsOntoLegacyInputs(tc)
            % the study values give the verified step 1.3 inputs exactly
            in = gbd.arch.m1.toLegacyInputs(studyRegistry().toStruct());
            tc.verifyEqual(in, rgb_inputs());
        end

        function testParametersMappedOntoLegacyInputs(tc)
            S = studyRegistry().toStruct();
            S.T_design_Nm = 450;  S.K_transient = 1.5;  S.n_prop_rpm = 1500;
            S.prop_mass_kg = 80;  S.prop_Ip_kgm2 = 20;  S.M_gyro_Nm = 8000;  S.thrust_N = 10000;
            S.planet_counts = [3 5];  S.L10_req_h = 20000;  S.gear_steel = 'carb_1300';
            S.m_max_kg = 90;  S.SH_min = 1.3;  S.SF_min = 1.6;
            in = gbd.arch.m1.toLegacyInputs(S);
            base = rgb_inputs();
            tc.verifyEqual([in.n_PT, in.n_prop], [22000, 1500]);
            tc.verifyEqual(in.i_target, 22000 / 1500, 'RelTol', 1e-15);
            tc.verifyEqual(in.P, 450 * 22000 * 2 * pi / 60, 'RelTol', 1e-15);
            tc.verifyEqual(in.T_prop, 450 * 22000 / 1500, 'RelTol', 1e-12);
            tc.verifyEqual(in.K_over, 1.5);
            tc.verifyEqual([in.m_prop, in.Ip_prop, in.M_gyro, in.thrust], [80, 20, 8000, 10000]);
            tc.verifyEqual(in.thrust_spectrum(:, 1), base.thrust_spectrum(:, 1));
            tc.verifyEqual(in.thrust_spectrum(:, 2), [9e3; 1.5e3; 1e3], 'RelTol', 1e-15);
            tc.verifyEqual(in.N_list, [3 5]);
            tc.verifyEqual(in.Kgam, [1.00 1.19]);
            tc.verifyEqual([in.f.sHlim1, in.f.sHlim2], [1300, 1300]);
            tc.verifyEqual([in.L10_req, in.m_max, in.SH_min, in.SF_min], [20000, 90, 1.3, 1.6]);
            % every other value stays that of rgb_inputs
            tc.verifyEqual(in.f.sFlim1, base.f.sFlim1);
            tc.verifyEqual(in.ring_sHlim, base.ring_sHlim);
            tc.verifyEqual(in.modules, base.modules);
            tc.verifyEqual(in.select_band, base.select_band);
        end

        % ---- runs that stop, and malformed inputs
        function testCoaxialScreenedOut(tc)
            S = studyRegistry().toStruct(); S.axis_layout = 'coaxial';
            rec = gbd.trace.Recorder();
            [R, ok, msg] = gbd.arch.m1.run(S, rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R);
            tc.verifySubstring(msg, 'coaxial'); tc.verifySubstring(msg, '6.93');
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:4));
            c = entryOf(rec.entries(), 'arch.m1.screen').checks;
            tc.verifyEqual([c.pass], [true true false]);   % ratio range met, offset axis not
        end

        function testScreenFailureKeepsTraceSoFar(tc)     % Review Focus 2
            S = studyRegistry().toStruct(); S.n_out_rpm = 12000; S.n_prop_rpm = 2000;   % i = 6
            rec = gbd.trace.Recorder();
            [~, ~, msg] = gbd.arch.m1.run(S, rec);
            tc.verifySubstring(msg, '37.16'); tc.verifySubstring(msg, '6.00');
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:4));
            c = entryOf(rec.entries(), 'arch.m1.screen').checks;
            tc.verifyEqual([c.pass], [false true true]);   % below the smallest M1 ratio
        end

        function testNoToothSetTrace(tc)                  % Review Focus 2
            S = studyRegistry().toStruct(); S.planet_counts = 5; S.n_prop_rpm = 660;
            rec = gbd.trace.Recorder();
            [R, ok, msg] = gbd.arch.m1.run(S, rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifySubstring(msg, '6.93');
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:5));
            e = entryOf(rec.entries(), 'teeth.rules');
            tc.verifyEqual(valueOf(e.outputs, 'n_gap'), 0);
            tc.verifyFalse(all([e.checks.pass]));
        end

        function testSetsWithoutValidDesign(tc)           % Review Focus 2
            % a propeller inertia at the top of its range gives a gyroscopic moment no
            % propeller shaft up to 200 mm carries: tooth sets exist, valid designs do not
            reg = studyRegistry(); reg.set('prop_Ip_kgm2', 5000); reg.set('planet_counts', 3);
            tc.assertEmpty(reg.conflicts());
            rec = gbd.trace.Recorder();
            [R, ok, msg] = gbd.arch.m1.run(reg.toStruct(), rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifySubstring(msg, '6.93');
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:5));
            tc.verifyGreaterThan(valueOf(entryOf(rec.entries(), 'teeth.rules').outputs, 'n_gap'), 0);
        end

        function testMalformedInputsDoNotThrow(tc)
            [R, ok, msg] = gbd.arch.m1.run(struct('n_out_rpm', 22000), gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifyNotEmpty(msg);
            S = studyRegistry().toStruct(); S.gear_steel = 'unknown_steel';
            [R, ok, msg] = gbd.arch.m1.run(S, gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifySubstring(msg, 'gear_steel');
        end

        % ---- the study trace
        function testStudyTraceEntries(tc)
            tc.verifyTrue(tc.Study.ok);
            tc.verifyEmpty(tc.Study.msg);                  % every check passes
            E = tc.Study.E;
            tc.verifyEqual({E.id}, tc.Ids);
            for e = reshape(E, 1, [])
                tc.verifyNotEmpty(strtrim(e.formula_tex), e.id);
                tc.verifyNotEmpty(strtrim(e.reference), e.id);
                tc.verifyTrue(iscell(e.inputs.value) && iscell(e.outputs.value), e.id);
                tc.verifyGreaterThan(height(e.inputs), 0, e.id);
                tc.verifyGreaterThan(height(e.outputs), 0, e.id);
                tc.verifyTrue(all([e.checks.pass]), e.id);
            end
            tc.verifyNotEmpty(entryOf(E, 'stage1').checks);
            tc.verifyNotEmpty(entryOf(E, 'mass').checks);
        end

        function testStudyToothRuleCounts(tc)
            out = entryOf(tc.Study.E, 'teeth.rules').outputs;
            n = cellfun(@(id) valueOf(out, id), {'n_space', 'n_ratio', 'n_hunt_1', 'n_assembly', 'n_gap'});
            tc.verifyEqual(n, countRules(rgb_inputs()));     % independent, vectorized count
            tc.verifyEqual(n, [2954112 34086 19788 6774 6367]);
            perN = cellfun(@(N) valueOf(out, sprintf('n_sets,N=%d', N)), {3, 4, 5});
            tc.verifyEqual(perN, tc.Study.R.n_sets);
            tc.verifyEqual(sum(perN), 6367);
        end

        function testStudyTraceMatchesSelectedDesign(tc)
            E = tc.Study.E;
            L = tc.Study.R.best;
            base = rgb_inputs();
            tc.verifyEqual(valueOf(entryOf(E, 'derived.torque').outputs, 'T_design'), base.T_PT);
            tc.verifyEqual(valueOf(entryOf(E, 'derived.torque').outputs, 'P'), 895);
            tc.verifyEqual(valueOf(entryOf(E, 'derived.torque').outputs, 'T_prop'), base.T_prop);
            tc.verifyEqual(valueOf(entryOf(E, 'derived.ratio').outputs, 'i_target'), base.i_target);
            tc.verifyEqual(valueOf(entryOf(E, 'stage1').outputs, 'm_n'), L.s1.mn);
            tc.verifyEqual(valueOf(entryOf(E, 'stage1').outputs, 'S_H'), L.s1.r.S_H);
            tc.verifyEqual(valueOf(entryOf(E, 'stage2').outputs, 'm'), L.s2.m);
            tc.verifyEqual(valueOf(entryOf(E, 'stage2').outputs, 'S_H,sp'), L.s2.S_H_sp);
            tc.verifyEqual(valueOf(entryOf(E, 'layout.shafts').outputs, 'd_o,prop'), L.prop.sh.d_o);
            tc.verifyEqual(valueOf(entryOf(E, 'layout.bearings').outputs, 'L_10,mis'), L.s2.brg.L10_mission);
            tc.verifyEqual(valueOf(entryOf(E, 'layout.critical').outputs, 'n_crit,in'), L.inp.n_cr);
            tc.verifyEqual(valueOf(entryOf(E, 'mass').outputs, 'm_total'), L.mass.total);
            sel = entryOf(E, 'select').outputs;
            tc.verifyEqual(cellfun(@(id) valueOf(sel, id), {'N', 'z_1', 'z_2', 'z_s', 'z_p', 'z_r'}), ...
                [L.t.N, L.t.z1, L.t.z2, L.t.zs, L.t.zp, L.t.zr]);
            tc.verifyEqual(valueOf(sel, 'm_total'), L.mass.total);
            m = cellfun(@(D) D.mass.total, tc.Study.R.best_N);
            tc.verifyEqual(cellfun(@(N) valueOf(sel, sprintf('m_total,N=%d', N)), {3, 4, 5}), m);
            tc.verifyEqual(m, [80.8 79.1 78.7], 'AbsTol', 0.05);   % Phase 1 result
        end

        function testFormulasRenderWithLatex(tc)
            % the report draws every formula with MATLAB's own LaTeX interpreter
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            ax = axes(fig);
            for e = reshape(tc.Study.E, 1, [])
                lastwarn('');
                h = text(ax, 0, 0.5, ['$' e.formula_tex '$'], 'Interpreter', 'latex');
                drawnow;
                [~, id] = lastwarn;
                tc.verifyEmpty(id, e.id);
                tc.verifyGreaterThan(h.Extent(3), 0, e.id);
                delete(h);
            end
        end
    end
end

function useLegacyWorkFolder(tc)
% test_rgb_sizing, which run_rgb_sizing calls, reads calc/tests/step13_test_cases.csv
% relative to the working folder: work in a temporary folder that has it (removed after
% the test, with the files run_rgb_sizing writes).
root = fileparts(fileparts(mfilename('fullpath')));
f = tc.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
mkdir(fullfile(f.Folder, 'calc', 'tests'));
copyfile(fullfile(root, 'legacy', 'tests', 'step13_test_cases.csv'), fullfile(f.Folder, 'calc', 'tests'));
end

function e = entryOf(E, id)
% The trace entry with the given id.
e = E(strcmp({E.id}, id));
assert(isscalar(e), 'M1Test: no single trace entry %s', id);
end

function x = valueOf(T, name)
% The value of the row with the given name in an inputs or outputs table.
k = find(strcmp(T.name, name));
assert(isscalar(k), 'M1Test: no single row %s', name);
x = T.value{k};
end

function n = countRules(in)
% Sets in the search ranges, then those passing each tooth-count rule in turn (ratio
% window, first-stage hunting, assembly, planet tip gap), counted with array operations
% over (zs, zp) independently of tooth_sets and tooth_set_check.
[zs, zp] = ndgrid(in.zs_range, in.zp_range);
zr = zs + 2 * zp;
n = zeros(1, 5);
for z1 = in.z1_range
    for z2 = ceil(in.u1_range(1) * z1) : floor(in.u1_range(2) * z1)
        r1 = abs(z2 / z1 * (1 + zr ./ zs) / in.i_target - 1) <= in.i_tol;
        r2 = r1 & gcd(z1, z2) == 1;
        for N = in.N_list
            r3 = r2 & mod(zs + zr, N) == 0;
            r4 = r3 & (zs + zp) * sin(pi / N) - (zp + 2) >= in.tip_clear_min;
            n = n + [numel(zs), nnz(r1), nnz(r2), nnz(r3), nnz(r4)];
        end
    end
end
end
