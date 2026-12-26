classdef MassModelTest < matlab.unittest.TestCase
    %MASSMODELTEST The estimate of the search against the drawn parts, and the weighing.
    %   The search compares its designs with a closed form of the mass of the drawn parts
    %   (gbd.arch.layout.drawnMass). The tests hold it against the part plan group by group for
    %   every arrangement and for six engines of the library. No number of the closed form
    %   was fitted to these designs: its values are those of the drawing rules
    %   (data/cad/geometry.csv). The end of the search weighs the lightest designs by their
    %   drawn parts with their final shafts (gbd.arch.select.weigh).

    properties (TestParameter)
        arch = struct('M0', 'M0', 'M1', 'M1', 'M2', 'M2', 'M3', 'M3', 'M4', 'M4', 'M1p', 'M1p', 'M2p', 'M2p', 'M4p', 'M4p');
        engine = struct('study_t700', 'study_t700', 'pt6a_1971', 'pt6a_1971', 'ct7_9', 'ct7_9', 't56_a1', 't56_a1', ...
            'twd10b', 'twd10b', 'm601e', 'm601e');
    end

    methods (Test)
        function testArrangementAgreesWithItsDrawnParts(tc, arch)
            if endsWith(arch, 'p')
                res = plainCase(arch(1:2));
            else
                res = designCase(arch);
            end
            verifyGroups(tc, res);
            % the comparison of two designs has a word for each part of the mass
            for part = setdiff(fieldnames(res.R.best.mass)', {'prop_shaft', 'total', 'drawn'})
                tc.verifyNotEmpty(gbd.ui.str(['diffwords_mass_part_' part{1}], 'tr'));
            end
        end

        function testEngineAgreesAndTheLightestIsShown(tc, engine)
            % every arrangement that gives a design for the engine: the eight designs lightest by
            % the estimate and 45 up to 6 % heavier get their final shafts and are weighed, and none
            % whose shafts and bearings meet their conditions is lighter than the one shown. When an
            % arrangement before it is lighter, only the first eight are not: of the others the app
            % says that none is lighter than that arrangement. In M1, M2 and M4 the search lists the
            % designs with the final propeller shaft, which the sizing has to know. The proof of the
            % lightest design takes it that the drawn mass of a design, divided by its estimate, is
            % nearly the same within an arrangement
            S = gbd.accept.inputsOf(engine).toStruct();
            S.architecture = 'auto';
            res = gbd.run(S);
            tc.assertTrue(res.ok);
            verifyGroups(tc, res);
            with = res.candidates(~arrayfun(@(c) isempty(c.R), res.candidates));
            shown = NaN(1, numel(with));
            for k = 1:numel(with)
                c = with(k);
                in = c.R.in;
                if isfield(in, 'sized')
                    in = rmfield(in, 'sized');
                end
                [light, order] = sort(arrayfun(@(L) L.key.mass, c.R.designs));
                order = order(light <= 1.06 * light(1));
                D = c.R.designs(order(unique([1:min(8, end), round(linspace(1, numel(order), 45))])));
                light = arrayfun(@(L) L.key.mass, D);
                [drawn, estimate, proof] = deal(NaN(1, numel(D)));
                holds = false(1, numel(D));
                for i = 1:numel(D)
                    if any(strcmp(c.code, {'M1', 'M2', 'M4'}))
                        in.sized.prop = [D(i).prop.sh.d_o, D(i).prop.sh.d_i];
                    end
                    r = gbd.size.candidate(c.code, res.params, in, D(i));
                    holds(i) = r.holds;
                    drawn(i) = gbd.cad.designMass(r, gbd.cad.partPlan(r, struct('weigh', true))).drawn;
                    estimate(i) = r.R.best.mass.total;
                    [proof(i), spread] = gbd.arch.select.proofMass(c.code, r.R.best, r.R.in);
                end
                [shown(k), weighed] = gbd.arch.massOf(c.R.best);
                tc.verifyTrue(weighed, c.code);
                tc.verifyLessThanOrEqual(shown(k), min([drawn(holds & (1:numel(D)) <= 8), Inf]) + 1e-9, c.code);
                least = min(shown(k), c.R.weighed.proof.below);    % none lighter than it or than the arrangement before
                tc.verifyLessThanOrEqual(least, min([drawn(holds), Inf]) + 1e-9, c.code);
                share = drawn ./ proof;
                fprintf(['MassModelTest: %s %s, %d designs, drawn/estimate %.5f to %.5f, as the proof takes it %.5f to %.5f ' ...
                    '(first %.5f), thicker shafts add %.2f to %.2f kg\n'], engine, c.code, numel(D), min(drawn ./ estimate), ...
                    max(drawn ./ estimate), min(share), max(share), share(1), min(drawn - light), max(drawn - light));
                tc.verifyLessThanOrEqual(share(1) - min(share), 0.002, c.code);    % as the page says
                tc.verifyGreaterThanOrEqual(spread, 0.003);                       % what the proof takes
            end
            tc.verifyEqual(gbd.arch.massOf(res.R.best), min(shown), 'AbsTol', 1e-9);
            tc.verifyEqual([with.mass], shown);
        end

        function testBoltsOfTheJointAreThoseOfTheDrawing(tc)
            for code = {'M1', 'M4'}
                res = designCase(code{1});
                [m, x] = gbd.arch.layout.drawnMass(res.arch, res.R.best, res.R.in);
                [b, load] = gbd.cad.plan.jointBolt(res, gbd.cad.partPlan(res));
                tc.verifyEqual(x.joint.thread, b.thread, code{1});
                tc.verifyEqual([x.joint.FA, x.joint.T], [load.FA, load.T], 'RelTol', 0.02, code{1});
                tc.verifyEqual(m.total, res.R.best.mass.total, 'RelTol', 1e-12);
            end
        end

        function testWeighingPutsTheLightestDrawnDesignFirst(tc)
            % designs of two groups. The first by the estimate holds, so without a proof only it and the
            % first of the other group are weighed, and the lighter one of them is shown. prove names a
            % design of D and one that the search had passed over: that one is added and is the lightest,
            % and the first of its group stays weighed beside it
            m = [10, 10.11, 10.14, 10.2, 11];
            D = weightless(m);
            for k = 1:5
                D(k).t = struct('z1', 20 + k, 'N', 2 + (k > 2));
            end
            drawn = containers.Map([m 10.3], {12, 11.4, 11.6, 11.5, 11.7, 11.2});
            sel = struct('best', D(1), 'best_N', {{D(1), D(3)}}, 'keep', true(1, 5), 'why', '');
            by = struct('mass', @(L) deal(drawn(L.mass.total), struct('id', L.mass.total)), 'prove', []);
            [~, s, shown, W, group] = gbd.arch.select.weigh(D, [1 1 2 2 2], sel, 1, by);
            tc.verifyEqual([W.n, W.first, W.changed, shown], [2 1 1 3]);
            tc.verifyEqual([s.best_N{1}.mass.drawn, s.best_N{2}.mass.drawn], [12, 11.6]);
            tc.verifyEmpty(W.proof);
            tc.verifyEqual(group, [1 1 2 2 2]);
            other = weightless(10.3);
            other.t = struct('z1', 40, 'N', 3);
            P = struct('proven', true, 'kg', 11.2, 'left', 11.2, 'n', 4);
            by.prove = @(varargin) deal({other, D(2)}, P);
            [E, s, shown, W, group] = gbd.arch.select.weigh(D, [1 1 2 2 2], sel, 1, by);
            tc.verifyEqual([W.n, W.first, W.changed, shown], [4 1 1 6]);
            tc.verifyEqual(W.made.id, 10.3);
            tc.verifyEqual({W.proof, W.added, group}, {P, [0 1], [1 1 2 2 2 2]});
            tc.verifyEqual([s.best.mass.drawn, s.best_N{1}.mass.drawn, s.best_N{2}.mass.drawn], [11.2, 11.4, 11.2]);
            tc.verifyEqual([E([1 2 6]).mass], [E(1).mass, s.best_N{1}.mass, s.best.mass]);
            tc.verifyFalse(isfield(E(5).mass, 'drawn') && ~isempty(E(5).mass.drawn));
            % nothing kept: nothing weighed
            sel.keep(:) = false;
            [~, ~, ~, W] = gbd.arch.select.weigh(D, [1 1 2 2 2], sel, 1, @(L) error('t:t', 'not called'));
            tc.verifyEqual(W.n, 0);
        end

        function testADesignIsWeighedOnce(tc)
            % the weighing and the proof ask for the same designs: the second time a design comes, also
            % with its drawn mass in it, nothing is built and the answer is the same; another design is
            % weighed. The answers go with the run that made them
            res = designCase('M4');
            L = res.R.designs(1);
            L.mass = rmfield(L.mass, intersect(fieldnames(L.mass), {'drawn'}));
            in = rmfield(res.R.in, intersect(fieldnames(res.R.in), {'sized'}));
            calls = containers.Map('n', 0);
            by = weigherOf(res.params, in, calls);
            [m, made] = by.mass(L);
            n = calls('n');
            tc.verifyGreaterThan(n, 0);
            again = L;
            again.mass.drawn = m;
            [m2, made2] = by.mass(again);
            tc.verifyEqual(calls('n'), n);
            tc.verifyEqual(m2, m);
            tc.verifyEqual(made2, made);
            other = L;
            other.mass.total = L.mass.total + 1;
            by.mass(other);
            tc.verifyGreaterThan(calls('n'), n);
            n = calls('n');
            by = weigherOf(res.params, in, calls);
            by.mass(L);
            tc.verifyGreaterThan(calls('n'), n);
        end

        function testConditionsComeBeforeTheMass(tc)
            % the first two designs stay light only because one of their shafts cannot get the
            % diameter its bearings need. They neither win nor end the weighing, the first of a
            % group included; those that hold need 19 kg more, and the lightest of them is selected
            m = [100, 101, 118, 118.2, 118.9, 130];
            kg = containers.Map(m, {104, 105, 137.4, 137.1, 138.1, 149});
            D = weightless(m);
            sel = struct('best', D(1), 'best_N', {{D(1), D(2)}}, 'keep', true(1, 6), 'why', '');
            massOf = @(L) deal(kg(L.mass.total), struct('holds', L.mass.total > 110));
            [~, s, shown, W] = gbd.arch.select.weigh(D, [1 2 1 2 1 2], sel, 1, massOf);
            tc.verifyEqual([shown, W.passed, W.holds, W.changed], [4 2 1 1]);
            tc.verifyEqual([s.best_N{1}.mass.drawn, s.best_N{2}.mass.drawn], [137.4, 137.1]);
            % where no design holds the lightest is still shown, and W says that it does not hold
            massOf = @(L) deal(kg(L.mass.total), struct('holds', false));
            [~, s, shown, W] = gbd.arch.select.weigh(D, [1 2 1 2 1 2], sel, 1, massOf);
            tc.verifyEqual([shown, W.passed, W.holds], [1 0 0]);
            tc.verifyEqual(s.best.mass.drawn, 104);
            % a design known not to hold is left out without being sized
            [~, ~, shown, W] = gbd.arch.select.weigh(D, [1 2 1 2 1 2], sel, 1, @(varargin) leaveOut(kg, 110, varargin{:}));
            tc.verifyEqual([shown, W.passed, W.holds], [4 2 1]);
            % where every one is left out they are weighed all the same
            [~, ~, shown, W] = gbd.arch.select.weigh(D, [1 2 1 2 1 2], sel, 1, @(varargin) leaveOut(kg, 200, varargin{:}));
            tc.verifyEqual([shown, W.holds], [1 0]);
        end

        function testTheRunFindsWhatTheEstimatePassesOver(tc)
            % the CT7-9: the lightest design by its drawn parts is not in the list of the search, which
            % stops at the lightest estimate. The run weighs it all the same, and says how much lighter
            % a design could still be
            res = gbd.run(gbd.accept.inputsOf('ct7_9').toStruct());
            tc.assertTrue(res.ok);
            W = res.R.weighed;
            L = res.R.best;
            tc.verifyLessThan(gbd.arch.massOf(L), res.R.designs(W.first).mass.drawn);
            tc.verifyLessThanOrEqual(W.proof.left, W.proof.kg);
            tc.verifyEqual(W.proof.kg, gbd.arch.massOf(L), 'AbsTol', 1e-9);
            % the work is counted, so the second run, which knows the answer, says the same
            tc.verifyEqual(gbd.run(res.params).R.weighed.proof, W.proof);
        end

        function testAProofThatStopsEarlyNeverSaysTooMuch(tc)
            % the PT6A: without work the proof is open and its bound is not above the lightest design;
            % with all the work it needs it names the same design as the run. Beside a lighter design of
            % another arrangement it only says that none is below that, and calls nothing the lightest
            res = gbd.run(gbd.accept.inputsOf('pt6a_1971').toStruct());
            R = res.R;
            made = struct('L', R.best, 'sized', R.sized, 'holds', true);
            kg = gbd.arch.massOf(R.best);
            by = struct('mass', @(varargin) deal(kg, made), 'drawn', ...
                @(r) gbd.cad.designMass(r, gbd.cad.partPlan(r, struct('sweep', false))).drawn);
            first = R.designs(R.weighed.first);
            o = struct('first', false, 'work', 0, 'below', Inf, 'next', {{}}, 'worth', 0, 'pace', []);
            [near, P] = gbd.arch.select.prove(res.arch, res.params, R.in, first, by, o);
            tc.verifyEqual(near, {first});
            tc.verifyFalse(P.proven);
            tc.verifyLessThanOrEqual(P.left, kg);
            o.work = Inf;
            [near, P] = gbd.arch.select.prove(res.arch, res.params, R.in, first, by, o);
            tc.verifyEqual(near{1}, first);
            tc.verifyTrue(P.proven && P.within);
            tc.verifyEqual([P.kg, P.left], [kg, kg], 'RelTol', 1e-9);
            % those that hold within 3 % come back too, the lightest first
            m = cellfun(@(L) by.drawn(gbd.goal.asResult(res.params, res.arch, R.in, L, L.stage)), near(2:end));
            tc.verifyLessThanOrEqual(numel(near), 12);
            tc.verifyTrue(issorted([kg, m]) && all(m <= kg * 1.03));
            % a design has to be 1 % lighter to be looked for: less work, and it says what may be left
            o.worth = 0.01;
            [~, Q] = gbd.arch.select.prove(res.arch, res.params, R.in, first, by, o);
            tc.verifyEqual({Q.within, Q.proven, Q.kg}, {true, false, kg});
            tc.verifyGreaterThanOrEqual(Q.left, 0.99 * kg * (1 - 1e-9));
            tc.verifyLessThanOrEqual([Q.built, Q.work], [P.built, P.work]);
            o.worth = 0;
            o.below = kg - 1;
            [near, P] = gbd.arch.select.prove(res.arch, res.params, R.in, first, by, o);
            tc.verifyEqual(near{1}, first);
            tc.verifyFalse(P.proven);
            tc.verifyEqual([P.kg, P.left], [kg, kg - 1], 'RelTol', 1e-9);
        end

        function testTheOilSystemStandsBesideTheMass(tc)
            % the mass of a design is that of the gearbox without its oil system. The mass with it
            % is the sum over the parts of the plan with the oil system that sit on the gearbox
            res = designCase('M1');
            P = gbd.cad.partPlan(res, struct('lube', true));
            M = gbd.cad.designMass(res, P);
            tc.verifyEqual(M.drawn, gbd.arch.massOf(res.R.best), 'RelTol', 1e-12);
            tc.verifyEqual(sum([M.groups.drawn]), M.drawn, 'RelTol', 1e-12);
            on = [P.parts.group] ~= 6 & ~ismember({P.parts.id}, P.oil.beside);
            m = [P.parts(on).qty] .* [P.parts(on).mass_kg];
            hardware = [P.layout.hardware.qty] .* [P.layout.hardware.mass_kg];
            tc.verifyEqual(M.with_oil, sum(m, 'omitnan') + sum(hardware), 'RelTol', 1e-12);
            tc.verifyGreaterThan(M.with_oil, M.drawn);
            tc.verifyTrue(isnan(gbd.cad.designMass(res, gbd.cad.partPlan(res)).with_oil));
        end

        function testShownMassHasTheEstimateBesideIt(tc)
            res = gbd.run(gbd.accept.inputsOf('study_t700').toStruct());
            [m, drawn] = gbd.arch.massOf(res.R.best);
            tc.verifyTrue(drawn);
            tc.verifyEqual(m, gbd.cad.designMass(res, gbd.cad.partPlan(res)).drawn, 'RelTol', 1e-12);
            e = res.R.best.mass.total;
            for lang = {'tr', 'en'}
                M = gbd.report.shownMass(res, lang{1});
                tc.verifySubstring(M.mass, gbd.ui.fmt(m, lang{1}, 'Decimals', 2));
                tc.verifySubstring(M.estimate, gbd.ui.fmt(e, lang{1}, 'Decimals', 2));
                tc.verifySubstring(M.estimate, gbd.ui.fmt(abs(100 * (e / m - 1)), lang{1}, 'Decimals', 1));
                [~, rows] = gbd.report.summaryText(res, lang{1});
                tc.verifyTrue(any(strcmp(rows(:, 2), M.mass)) && any(strcmp(rows(:, 2), M.estimate)));
            end
        end
    end
end

function D = weightless(m)
% Designs that have only the estimates m [kg] of their masses.
D = arrayfun(@(x) struct('mass', struct('total', x), 'key', struct('mass', x, 'hunt', 1, 'ratio_err', 0)), m);
end

function by = weigherOf(S, in, calls)
% The weigher of a run of M4; calls('n') counts the designs built for it.
by = gbd.arch.select.weigher(gbd.arch.select.runOptions('test', 'Weigh', true), 'M4', S, in, @built);

    function N = built(x, L)
        calls('n') = calls('n') + 1;
        N = gbd.arch.m4.build(x, L.t, {L.s});
    end
end

function [m, made] = leaveOut(kg, least, L, roomy)
% The weighing of a design whose drawn mass is in the map kg. It holds from the estimate least on,
% and with roomy a lighter one is left out.
[m, made] = deal(NaN, []);
if nargin < 4 || ~roomy || L.mass.total >= least
    [m, made] = deal(kg(L.mass.total), struct('holds', L.mass.total >= least));
end
end

function verifyGroups(tc, res)
% Every group of parts within 5 % of its drawn parts, or within 0.1 kg where it weighs less than
% 2 kg, and the total within 1 %.
M = gbd.cad.designMass(res, gbd.cad.partPlan(res));
for g = M.groups
    tc.verifyLessThanOrEqual(abs(g.estimate - g.drawn), max(0.05 * g.drawn, 0.1), ...
        sprintf('%s %s: estimate %.2f kg, drawn %.2f kg', res.arch, g.id, g.estimate, g.drawn));
end
tc.verifyEqual(sum([M.groups.drawn]), M.drawn, 'RelTol', 1e-12);
tc.verifyEqual(sum([M.groups.estimate]), M.estimate, 'RelTol', 1e-9);
tc.verifyLessThan(abs(M.diff_pct), 1);
end
