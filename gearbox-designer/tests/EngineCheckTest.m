classdef EngineCheckTest < matlab.unittest.TestCase
%ENGINECHECKTEST Every engine joins the library only with a design that passes the full check.
%   The benchmark engines (gbd.lib.engines('benchmark')) have their own long tests. Each of the
%   others goes the way of the user here: its example, the design with its temperatures, the
%   housing sized as a whole, then the full check with the finite elements. No criterion may fail.
%   What is left open is printed. An engine takes up to an hour: on the test machines each
%   gets a machine of its own (EngineCheckTest:1/4 and so on).

    properties (TestParameter)
        engine = others()
    end

    methods (Test)
        function testTheFullCheckHasNoFailure(tc, engine)
            t = tic;
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, engine);
            res = gbd.run(reg);
            tc.assertTrue(res.ok, string(res.message));
            res = gbd.size.settle(res);
            tc.assertTrue(res.ok, string(res.message));
            kg = gbd.arch.massOf(res.R.best);
            fprintf('%s: %s, %.2f kg settled, %.0f s\n', engine, gbd.arch.parts(res).arch, kg, toc(t));
            bearings(res);
            S = gbd.tools.cad.sizedDesign(res, struct('coupling', 'auto', 'mount', 'auto'));
            res = gbd.tools.cad.withDetail(res, S);
            fprintf('%s: %.2f kg sized, held %d, %.0f s\n', engine, gbd.arch.massOf(res.R.best), S.held, toc(t));
            for k = 1:height(S.limits)
                fprintf('  sizing: %s %s %s %.4g %s, limit %g\n', S.limits.id{k}, S.limits.a{k}, S.limits.b{k}, S.limits.after(k), S.limits.unit{k}, S.limits.limit(k));
            end
            bearings(gbd.size.withRunning(res));
            A = gbd.audit.run(res, struct('tier', 'final'));
            state = {A.rows.state};
            for r = A.rows(ismember({A.rows.id}, {'mesh_tilt', 'teeth_tilted'}))
                fprintf('  check: %s %.5g\n', r.id, r.value);
            end
            for r = A.rows(~ismember(state, {'pass', 'cured', 'info'}))
                fprintf('  %s | %s | %s\n', r.state, r.id, r.reason_en);
            end
            fprintf('%s: %d rows, %d pass, %d cured, %d fail, %d not evaluated, %.0f s\n', engine, numel(state), ...
                nnz(strcmp(state, 'pass')), nnz(strcmp(state, 'cured')), nnz(strcmp(state, 'fail')), ...
                nnz(strcmp(state, 'not_evaluated')), toc(t));
            tc.verifyTrue(S.held, 'the sizing of the housing leaves a limit that does not hold');
            tc.verifyEqual(strjoin({A.rows(strcmp(state, 'fail')).id}, ', '), '');
            tc.verifyTrue(A.complete);
            readableReasons(tc, A);
        end
    end
end

function ids = others()
% The engines that are no benchmark, from the smallest to the largest.
E = sortrows(gbd.lib.engines(), 'P_TO_kW');
ids = reshape(cellstr(E.id(E.benchmark ~= 1 | isnan(E.benchmark))), 1, []);
end

function bearings(res)
for x = res.R.sized.running
    fprintf('  %s: %s -> %s, smallest %.1f, taken %.1f, largest in the mission %.1f um\n', x.key, x.from, x.class, ...
        x.S(2), x.needed, x.gap);
end
end
