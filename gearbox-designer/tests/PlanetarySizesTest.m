classdef PlanetarySizesTest < matlab.unittest.TestCase
    % Many planetary stages sized at once are those sized one by one: the formulas of
    % gbd.arch.stage.planetarySizes leave out no module that passes.

    properties (TestParameter)
        arch = {'M1', 'M2', 'M4'}
        run = {'as asked', 'hot planets', 'one load', 'basic life'}
    end

    methods (Test)
        function testSameStagesAsOneByOne(tc, arch, run)
            in = inputs(arch);
            switch run
                case 'hot planets'
                    in.roller.tight_K = 24;
                    in.roller.T_C = 155;
                case 'one load'
                    in.mission = [1 1];
                case 'basic life'
                    in = rmfield(in, 'roller');
            end
            sets = gbd.arch.stage.planetarySets(struct('zs', 17:5:67, 'zp', 17:7:80), [2.6 9], in.N_list, in.tip_clear_min);
            Ts = in.T_PT * (1 + mod(1:numel(sets), 5));
            ns = in.n_PT ./ (1 + mod(1:numel(sets), 3));
            [S, tried] = gbd.arch.stage.planetarySizes(sets, Ts, ns, in);
            one = arrayfun(@(t, T, n) {oneByOne(t, T, n, in)}, sets, Ts, ns);
            tc.verifyEqual(S, one);
            none = cellfun(@isempty, S);
            tc.verifyGreaterThan(numel(sets), 30);
            tc.verifyGreaterThan(nnz(none), 0);
            tc.verifyGreaterThan(numel(unique(cellfun(@(s) s.m, S(~none)))), 3);
            % the first step is sharp: without the slices nearly every module it leaves passes
            if ~isfield(in, 'roller')
                tc.verifyLessThanOrEqual(nnz(tried), nnz(~none) + 1);
            end
        end

        function testPlainPlanetsAsOneByOne(tc)
            % with plain planet bearings the modules whose gears or whose pressure fail are left out, and no other one
            in = gbd.arch.baseInputs(plainStudy());
            tc.assertTrue(gbd.arch.stage.isPlain(in));
            sets = gbd.arch.stage.planetarySets(struct('zs', 17:6:59, 'zp', 17:8:73), [2.6 9], in.N_list, in.tip_clear_min);
            Ts = in.T_PT * (1 + mod(1:numel(sets), 5));
            ns = in.n_PT ./ (1 + mod(1:numel(sets), 3));
            [S, tried] = gbd.arch.stage.planetarySizes(sets, Ts, ns, in);
            one = arrayfun(@(t, T, n) {gbd.arch.stage.plainPlanetarySize(t, T, n, in)}, sets, Ts, ns);
            tc.verifyEqual(S, one);
            none = cellfun(@isempty, S);
            tc.verifyGreaterThan(numel(sets), 20);
            tc.verifyGreaterThan(nnz(~none), 5);
            tc.verifyLessThan(nnz(tried), numel(tried) / 2);
        end

        function testTheSecondSearchStartsFromTheFirst(tc)
            % The stages of the first search are kept: hot planets ask only for the rollers again,
            % and a change of any other input for everything.
            in = inputs('M1');
            sets = gbd.arch.stage.planetarySets(struct('zs', 20:4:60, 'zp', 20:6:80), [2.6 7], in.N_list, in.tip_clear_min);
            sized = @(in) gbd.arch.stage.planetarySizes(sets, 2 * in.T_PT, in.n_PT / 2, in);
            clear planetarySizes
            cold = sized(in);
            hot = in;
            hot.roller.tight_K = 30;
            hot.roller.T_C = 160;
            kept = sized(hot);
            thin = in;
            thin.psi2 = 0.8 * in.psi2;
            changed = sized(thin);
            tc.verifyEqual(sized(in), cold);
            tc.verifyNotEqual(kept, cold);
            clear planetarySizes
            tc.verifyEqual(kept, sized(hot));
            tc.verifyEqual(changed, sized(thin));
        end
    end
end

function S = plainStudy()
% The values of the PT6A, whose planets run on plain bearings.
reg = gbd.params.Registry();
gbd.lib.applyExample(reg, 'pt6a_1971');
S = reg.toStruct();
end

function in = inputs(arch)
in = designCase(arch).R.in;
end

function s = oneByOne(t, Ts, ns, in)
% The first module that passes, each one rated by itself.
for m = in.modules
    if m * t.gap < in.post_gap_min
        continue
    end
    b = ceil(in.psi2 * min(t.zs * m, t.zp * m));
    s = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, m, b, Ts, ns, in);
    if s.gears_ok && s.bearing_ok && isfield(in, 'roller')
        s = gbd.arch.stage.rollerLife(s, t, in);
    end
    if s.gears_ok && s.bearing_ok
        return
    end
end
s = [];
end
