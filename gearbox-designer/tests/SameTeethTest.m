classdef SameTeethTest < matlab.unittest.TestCase
%SAMETEETHTEST Designs with the tooth counts of a given one (gbd.sens.sameTeeth), by real searches.
%   Each case is an engine of the library or a design case of an arrangement no engine takes. What the fast
%   way of the sensitivity gives stands beside what the search over all teeth gives for the same inputs, and
%   both times are taken in one session. The fast one runs first, so that it profits from nothing the other
%   has calculated.

    properties (TestParameter)
        engine = {'study_t700', 'pt6a_1971', 'ct7_9', 't56_a1', 'twd10b', 'm601e', 'M0', 'M3'}
    end

    methods (Test)
        function testBesideTheSearch(tc, engine)
            base = gbd.size.run(inputsOf(engine));
            tc.assertTrue(base.ok, base.message_en);
            kg = gbd.arch.massOf(base.R.best);
            held = ~isempty(gbd.goal.held(base));
            % the inputs as they are: the design itself
            t = tic;
            f = gbd.sens.sameTeeth(base);
            [r, why] = f(registryOf(base));
            fast = toc(t);
            tc.assertNotEmpty(r, why);
            tc.log(1, sprintf('%s %s: %.3f kg, with the same teeth %.3f kg in %.1f s, held %d', engine, base.arch, kg, ...
                gbd.arch.massOf(r.R.best), fast, held));
            tc.verifyEqual(teeth(r), teeth(base));
            tc.verifyEqual([r.R.best.stage.mn], [base.R.best.stage.mn]);
            tc.verifyEqual([r.R.best.stage.psi], [base.R.best.stage.psi]);
            % The settling (gbd.size.settle) can end with another propeller shaft when it begins elsewhere: the
            % CT7-9 got 137.25 kg beside 137.53 kg, the seven other designs the same mass to the last digit.
            tc.verifyEqual(gbd.arch.massOf(r.R.best), kg, 'RelTol', 0.01);
            if held
                return                                      % its gears are held, no search is asked for
            end
            A = gbd.sens.run(base, {'SH_min'}, struct('way', 'teeth'));
            B = gbd.sens.run(base, {'SH_min'}, struct('way', 'search'));
            for k = 1:2
                [a, b] = deal(A.rows(k), B.rows(k));
                tc.log(1, sprintf('%s SH_min %.2f: %s %.3f kg (%s), searched %.3f kg (%s)', engine, a.value, a.way, ...
                    a.mass, a.teeth, b.mass, b.teeth));
                tc.verifyEqual(a.status, b.status);
                if strcmp(a.way, 'teeth')
                    tc.verifyEqual(a.teeth, base_(A).teeth);
                    % a search ends when nothing is left that is 1 % lighter
                    tc.verifyGreaterThanOrEqual(a.mass, 0.99 * b.mass);
                end
            end
            tc.log(1, sprintf('%s: %.1f s with the same teeth, %.1f s searched, for each change', engine, A.seconds, B.seconds));
            if all(strcmp({A.rows.way}, 'teeth'))
                tc.verifyLessThan(A.seconds, B.seconds);
            end
        end

        function testNoAnswerIsASearch(tc)
            % Another gear ratio and a fixed face width ratio have no design with these teeth.
            base = gbd.size.run(inputsOf('M4'));
            tc.assertTrue(base.ok, base.message_en);
            f = gbd.sens.sameTeeth(base);
            reg = registryOf(base);
            [r, why] = f(reg);
            tc.verifyNotEmpty(r, why);
            reg.set('n_prop_rpm', 0.9 * base.params.n_prop_rpm);
            tc.verifyEmpty(f(reg));
            reg = registryOf(base);
            reg.set('face_width_ratio', 0.8);
            tc.verifyEmpty(f(reg));
        end
    end
end

function b = base_(R)
b = R.base;
end

function s = teeth(res)
s = gbd.arch.byCode(res.catalog, res.arch).describe(res.R.best, 'en').teeth;
end

function src = inputsOf(name)
if startsWith(name, 'M')
    src = designCase(name).params;
    src.face_width_ratio = NaN;                     % a design case has one ratio, these runs look for the best one
    return
end
src = gbd.params.Registry();
gbd.lib.applyExample(src, name);
end

function reg = registryOf(res)
% The inputs of res with its arrangement, as the sensitivity enters them.
reg = gbd.params.Registry();
for d = gbd.params.definitions()
    if ~strcmp(d.kind, 'derived') && isfield(res.params, d.id)
        reg.set(d.id, res.params.(d.id), res.sources.(d.id));
    end
end
reg.set('architecture', res.arch);
end
