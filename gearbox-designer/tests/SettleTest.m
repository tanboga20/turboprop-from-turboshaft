classdef SettleTest < matlab.unittest.TestCase
    % The design "Hesapla" shows: its shafts, bearings and oil at its running temperatures, and the
    % lightest of those the search weighed when these temperatures are known (gbd.size.settle).

    properties (TestParameter)
        engine = {'pt6a_1971', 'ct7_9', 'm601e', 'study_t700', 't56_a1', 'twd10b'}
    end

    methods (Test)
        function testNothingIsLeftToChange(tc, engine)
            % the design holds at its temperatures; asked again, nothing is marched a second
            % time. The marches are counted: a time also depends on what the session knew before.
            first = searched(engine);
            res = gbd.size.settle(first);
            R = res.R.sized.running;
            tc.verifyNotEmpty(R);
            for x = R
                tc.verifyTrue(all(isfinite(x.hot)), [engine ' ' x.key]);
            end
            tc.verifyEmpty(gbd.size.toothFault(res));
            % the page of the arrangements still compares it with the others the search weighed
            weighed = @(r) {r.candidates(ismember({r.candidates.status}, {'ranked', 'failed'})).code};
            tc.verifyEqual(weighed(res), weighed(first), engine);
            settledList(tc, res, engine);
            listed = res.near.designs(~[res.near.designs.extra]);     % those nearly as light: as the search found them
            tc.verifyEqual({listed.choice}, {first.near.designs.choice}, engine);
            tc.verifyEqual([listed.mass], [first.near.designs.mass], engine);
            L = vertcat(gbd.size.planetLives(res).life);
            if ~isempty(L)                                  % no life for a plain bearing
                tc.verifyGreaterThanOrEqual(L(:, 1), L(:, 2));
            end
            % the liners are chosen for the housing at its own hottest seat, and hold there
            heat = gbd.size.linerHeat(R);
            for x = setdiff(res.R.sized.liner_T, heat, 'rows').'
                % T56: with the liners of one step of 5 °C the housing gets just warm enough for the next,
                % and with those of the next it does not, so they are chosen for both
                same = heat(ismember(heat(:, 1:2), x(1:2).', 'rows'), 3:8);
                tc.verifyTrue(any(all(abs(same - x(3:8).') <= 5, 2)), engine);
            end
            tc.verifyEmpty(setdiff(heat, res.R.sized.liner_T, 'rows'), engine);
            liners = gbd.cad.partPlan(res).layout.liners;
            tc.verifyNotEmpty(liners);
            tc.log(1, sprintf('%s: searched %.3f kg, settled %.3f kg; liners%s', engine, gbd.arch.massOf(first.R.best), ...
                gbd.arch.massOf(res.R.best), sprintf(', %.1f um left and %.0f of %.0f MPa', ...
                [[liners.hold_um]; [liners.sigma_MPa]; [liners.limit_MPa]])));
            chosen = gbd.cad.rule('liner_T_hot');
            if ~isempty(heat)
                chosen = [chosen, reshape(res.R.sized.liner_T(:, 3:4), 1, [])];
            end
            for s = liners
                tc.verifyTrue(s.ok, [engine ' ' s.part]);
                tc.verifyGreaterThanOrEqual(s.hold_um, gbd.cad.rule('liner_hold'), [engine ' ' s.part]);
                tc.verifyLessThanOrEqual(s.sigma_MPa, s.limit_MPa, [engine ' ' s.part]);
                % at the worst corner, or where the casting does not take so tight a liner at the middle one
                tc.verifyTrue(any(s.T_hot_C == chosen), [engine ' ' s.part]);
            end
            tc.verifyTrue(any(strcmp(linerState(res), {'pass', 'unsure'})), engine);
            % and they hold round the bearings of the catalogue, as the full check looks at them: two outer
            % rings of unlike size in one liner ask more of the housing than two of the same
            b = rmfield(gbd.maint.bearings(res), 'own');
            real = gbd.cad.partPlan(res, struct('sweep', false, 'bearings', b));
            tc.verifyTrue(all([real.layout.liners.ok]), engine);
            tc.verifyFalse(any(strcmp({real.findings.code}, 'liner_loose')), engine);
            % the shaft was calculated with the distance its chosen bearings have in the model
            A = gbd.audit.run(res, struct('only', {{'bearing_places'}}));
            tc.verifyEqual({A.rows.state}, {'pass'}, [engine ' ' A.rows.reason_en]);
            profile('on');
            stop = onCleanup(@() profile('off'));
            again = gbd.size.settle(res);
            tc.verifyEqual(marches(tc), 0);
            clear stop
            tc.verifyEqual(gbd.arch.massOf(again.R.best), gbd.arch.massOf(res.R.best), 'AbsTol', 1e-9);
            tc.verifyEqual([again.candidates.rank], [res.candidates.rank], engine);
            tc.verifyEqual(again.R.sized.running, R);
        end

        function testTheCompleteProofGoesOnWhenTheDesignGrows(tc)
            % The other arrangement was compared with the lightest design before that needed more room between
            % its bearings. The complete proof goes on there, else its button would be offered again.
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'm601e');
            reg.set('goal_proof', 'complete');
            first = gbd.run(reg);
            old = gbd.arch.select.proofOf(first);
            tc.assertTrue(old.proven);
            least = struct('arch', first.arch, 'span', first.R.in.prop_span + [30 0]);
            grown = gbd.run(first.params, 'LeastBore', least, 'Known', first.candidates);
            new = gbd.arch.select.proofOf(grown);
            tc.assertGreaterThan(new.kg, old.kg);
            tc.verifyTrue(new.proven);
            % "Hesapla" takes the other arrangement as it was
            quick = first.params;
            quick.goal_proof = 'part';
            r = gbd.run(quick, 'LeastBore', least, 'Known', first.candidates);
            k = strcmp({r.candidates.status}, 'ranked') & ~strcmp({r.candidates.code}, first.arch);
            tc.assertTrue(any(k));
            tc.verifyEqual([r.candidates(k).mass], [first.candidates(k).mass]);
            tc.verifyFalse(gbd.arch.select.proofOf(r).proven);
        end

        function testEveryPageNamesTheSameMass(tc)
            % "Hesapla", the sensitivity and the validation take the mass of the running design.
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'pt6a_1971');
            res = gbd.size.run(reg);
            m = gbd.arch.massOf(res.R.best);
            tc.verifyEqual(gbd.sens.run(reg, {}).base.mass, m, 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.sens.run(res, {}).base.mass, m, 'AbsTol', 1e-9);
        end
    end
end

function s = linerState(res)
% What the page of the temperatures says about the liners of a design, 'unsure' where only the worst corner
% fails.
in = gbd.calc.defaults(gbd.calc.thermal.spec());
v = gbd.calc.thermal.designSets(res);
for f = reshape(fieldnames(v(1).values), 1, [])
    in.(f{1}) = v(1).values.(f{1});
end
out = gbd.calc.thermal.compute(in);
s = out.checks(strcmp({out.checks.id}, 'liner')).state;
if any(strcmp(out.unsure, 'liner'))
    s = 'unsure';
end
end

function n = marches(tc)
% How often the running profiler saw the temperatures of a gearbox calculated over a mission.
seen = profile('info').FunctionTable;
file = which('gbd.therm.march');
tc.assertNotEmpty(file);
n = sum([0, seen(strcmp({seen.FileName}, file)).NumCalls]);
end

function res = searched(engine)
% The example of an engine as the search finds it, before its temperatures are known.
persistent kept
if ~isfield(kept, engine)
    reg = gbd.params.Registry();
    gbd.lib.applyExample(reg, engine);
    kept.(engine) = gbd.run(reg);
end
res = kept.(engine);
end
