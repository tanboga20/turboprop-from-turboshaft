classdef GoalMeasureTest < matlab.unittest.TestCase
%GOALMEASURETEST What a goal measures, and that its bound is one.
%   The stages gbd.goal.grid rates at once are compared with the legacy functions one by one,
%   the bounds with the designs they stand for.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        function testGridIsTheLegacySizing(tc, code)
            % 150 variants of each stage: the grid passes what gbd.arch.stage.variant passes,
            % with its width, reserve, planet life, mass and losses; the life with tilt,
            % clearance and oil is not in the grid and can only refuse more
            [X, points] = spaceOf(code);
            legacy = rmfield(X.in, intersect(fieldnames(X.in), {'roller'}));
            rng(3);
            for j = 1:numel(X.stages)
                st = X.stages{j};
                st.share = 0.9;
                st = rmfield(st, intersect(fieldnames(st), {'shafts'}));    % the stage alone
                G = gbd.goal.grid(X.in, st);
                tc.verifyGreaterThan(nnz(G.ok), 100);
                near = find(abs(G.k - 1) < 0.15);       % around the limit, where it matters
                pick = [near(randi(numel(near), 1, 75)); reshape(randi(numel(G.ok), 1, 75), [], 1)];
                [both, passed] = deal(0);
                for i = reshape(pick, 1, [])
                    [r, q] = ind2sub(size(G.ok), i);
                    k = find(X.P(:, j) == r, 1);
                    if isempty(k)
                        continue
                    end
                    p = points(X.in, X.teeth(k));
                    v = struct('mn', G.mn(q), 'psi', G.psi(q), 'KHb', NaN);
                    s = gbd.arch.stage.variant(p(j).t, p(j).T, p(j).n, legacy, v, p(j).n_lo);
                    at = sprintf('%s stage %d set %d m %g psi %g k %.4f', code, j, r, v.mn, v.psi, G.k(i));
                    tc.verifyEqual(~isempty(s), G.ok(i), at);
                    [whole, why] = gbd.arch.stage.variant(p(j).t, p(j).T, p(j).n, X.in, v, p(j).n_lo);
                    if ~isempty(whole)
                        tc.verifyNotEmpty(s, at);
                    elseif ~isempty(s)
                        tc.verifyEqual(why.reading.name, 'L_nm', at);
                    end
                    if isempty(s)
                        continue
                    end
                    passed = passed + 1;
                    both = both + 1;
                    tc.verifyEqual(s.b, G.b(i), at);
                    if isfield(s, 'r_sp')
                        tc.verifyEqual(s.r_sp.v, G.v(r, min(q, end)), 'RelTol', 1e-9, at);
                        tc.verifyEqual(s.brg.L10_mission, G.L10(i), 'RelTol', 1e-9, at);
                        in = X.in;
                        mass = rgb_mass('sun', in, s.ds, s.b) + p(j).t.N * s.m_planet ...
                            + rgb_mass('ring', in, s.dr, s.m, s.b) ...
                            + rgb_mass('carrier', in, s.ds, s.dp, s.brg.d_pin, p(j).t.N, s.b);
                    else
                        tc.verifyEqual(s.r.v, G.v(r, min(q, end)), 'RelTol', 1e-9, at);
                        mass = st.pinions * rgb_mass('pinion', X.in, s.g.d1, s.b) ...
                            + st.gears * rgb_mass('gear2', X.in, s.g.d2, s.b);
                    end
                    tc.verifyEqual(mass, G.mass(i), 'RelTol', 1e-9, at);
                end
                tc.verifyGreaterThan(passed, 30, code);
            end
        end

        function testFastMeasureIsABound(tc, code)
            % 200 designs of the search and as many of other modules and widths: no design is
            % lighter, smaller or loses less than its stages say, and none has a larger reserve
            % or a longer life
            res = designCase(code);
            [X, points, build] = spaceOf(code);
            [G, x] = gridsOf(X, code, res.params);
            rng(5);
            n = 0;
            slack = Inf;
            P_MC = 1000 * res.params.P_MC_kW;
            P_prop = gbd.goal.propLoss(X.in, P_MC / X.in.P, gbd.calc.shared.oil('mil23699', 115).nu);
            for trial = 1:4000
                k = randi(size(X.P, 1));
                q = zeros(1, 2);
                for j = 1:numel(G)
                    ok = find(G{j}.ok(X.P(k, j), :));
                    if isempty(ok), break, end
                    q(j) = ok(randi(numel(ok)));
                end
                if any(q(1:numel(G)) == 0), continue, end
                t = X.teeth(k);
                p = points(X.in, t);
                [s, O] = deal(cell(1, numel(G)));
                st = struct('mn', {}, 'psi', {}, 'KHb', {});
                for j = 1:numel(G)
                    st(j) = struct('mn', G{j}.mn(q(j)), 'psi', G{j}.psi(q(j)), 'KHb', X.in.f.KHb);
                    s{j} = gbd.arch.stage.variant(p(j).t, p(j).T, p(j).n, X.in, st(j), p(j).n_lo);
                    O{j} = pickOf(G{j}, X.P(k, j), q(j));
                end
                if any(cellfun(@isempty, s)), continue, end
                L = build(X.in, t, s, NaN);
                if isempty(L), continue, end
                y = x;
                [y.d_mid, y.u] = deal(x.d_mid(k), x.u(k));
                B = gbd.goal.bound(code, X.in, y, O, true);
                loose = gbd.goal.bound(code, X.in, y, O, false);
                at = sprintf('%s set %d', code, k);
                tol = 1 + 1e-9;
                tc.verifyLessThanOrEqual(B.mass, L.mass.total * tol, at);
                tc.verifyFalse(B.refused, at);
                tc.verifyLessThanOrEqual(loose.mass, B.mass * tol, at);
                tc.verifyLessThanOrEqual([B.D_z, B.L_g], [L.env.D_z, L.env.L_g] * tol, at);
                if ~isnan(L.key.offset)
                    tc.verifyLessThanOrEqual(B.offset, L.key.offset * tol, at);
                end
                slack = min(slack, B.mass / L.mass.total);
                r = gbd.goal.asResult(res.params, code, X.in, L, st);
                % the life of a planet bearing with tilt, clearance and oil can only lower it
                [k_, first] = gbd.goal.reserve('design', r);
                most = min(cellfun(@(o) o.k, O));
                if strcmp(first.quantity, 'L_nm')
                    tc.verifyLessThan(k_, most, at);
                    tc.verifyGreaterThanOrEqual(k_, 1 / tol, at);
                else
                    tc.verifyEqual(k_, most, 'RelTol', 1e-9, at);
                end
                if mod(n, 5) == 0                        % the losses and the life take longer
                    M = gbd.goal.measures(r, {'efficiency', 'overhaul'});
                    loss = 100 * (sum(cellfun(@(o) o.loss, O)) + P_prop) / P_MC;
                    tc.verifyLessThanOrEqual(loss, M.efficiency.value * tol, at);
                    tc.verifyGreaterThan(loss, 0.4 * M.efficiency.value, at);
                    if any(strcmp(code, {'M1', 'M2', 'M4'}))
                        tc.verifyGreaterThan(loss, 0.98 * M.efficiency.value, at);
                    end
                    pct = gbd.maint.reliability().proposed;
                    tc.verifyLessThanOrEqual(M.overhaul.value, gbd.goal.lifeCeiling(r, pct) * tol, at);
                end
                n = n + 1;
                if n == 200, break, end
            end
            tc.verifyEqual(n, 200);
            fprintf('GoalMeasureTest: %s, the mass bound is at least %.3f of the mass\n', code, slack);
            if any(strcmp(code, {'M1', 'M2', 'M4'}))     % every shaft follows from the stages
                tc.verifyGreaterThan(slack, 1 - 1e-9);
            end
        end

        function testLoadMarginByScalingTheTorque(tc, code)
            % the torque times the reserve: the first criterion of the gears and planet bearings
            % is exactly at its limit
            res = designCase(code);
            [k, first] = gbd.goal.reserve('design', res);
            tc.verifyGreaterThanOrEqual(k, 1);
            P = gbd.arch.parts(res);
            worst = Inf;
            for m = P.meshes
                for s = {m.f, 1; m.f_st, m.K_st}.'
                    r = iso6336_lite(m.ref.g, k * s{2} * m.T1, m.n1, s{1});
                    worst = min([worst, r.S_H / m.SH_min, r.S_F1 / m.SF_min, r.S_F2 / m.SF_min]);
                end
            end
            for s = P.planetary
                x = planet_stage(s.zs, s.zp, s.zr, s.N, s.m, s.b, k * s.Ts, s.ns, s.in);
                b = gbd.arch.stage.rollerLife(x, s, s.in).brg;
                worst = min([worst, b.L10_mission / s.in.L10_req, b.s0 / s.in.s0_min, b.L_nm / s.in.L10_req]);
            end
            tc.verifyEqual(worst, 1, 'AbsTol', 1e-3, first.quantity);
        end

        function testMainBearingsAreThoseOfTheMaintenancePage(tc)
            for c = {'M1', 'M3', 'M4'}
                res = designCase(c{1});
                fast = gbd.goal.mainBearings(res);
                slow = gbd.maint.bearings(res);
                [~, i] = ismember({slow.position}, {fast.position});
                tc.verifyTrue(all(i > 0), c{1});
                tc.verifyEqual({fast(i).designation}, {slow.designation}, c{1});
                a = gbd.maint.life(res, fast);
                b = gbd.maint.life(res, slow);
                tc.verifyEqual(a.L10_h, b.L10_h, 'RelTol', 1e-12);
            end
        end

        function testMeasuresAreThoseOfTheirPages(tc)
            res = designCase('M1');
            M = gbd.goal.measures(res, {'mass', 'efficiency', 'size', 'margin', 'overhaul'});
            D = gbd.calc.efficiency.designLosses(res);
            tc.verifyEqual(M.mass.value, res.R.best.mass.total);
            tc.verifyEqual(M.efficiency.value, 100 * (1 - D.eta), 'RelTol', 1e-12);
            tc.verifyEqual(M.size.value, res.R.best.env.D_z);
            tc.verifyEqual(sum([M.mass.items.value]), M.mass.value, 'RelTol', 1e-12);
            tc.verifyEqual(sum([M.efficiency.items.value]), M.efficiency.value, 'RelTol', 1e-12);
            tc.verifyEqual(sum([M.overhaul.items.value]), 1, 'RelTol', 1e-9);
            m = gbd.goal.measures(res, {'size'}, struct('size', 'length'));
            tc.verifyEqual(m.size.value, res.R.best.env.L_g);
            tc.verifyEqual(gbd.goal.measures(designCase('M4'), {'size'}, struct('size', 'offset')).size.value, 0);
            tc.verifyError(@() gbd.goal.measures(res, {'beauty'}), 'gbd:goal:unknown');
        end

        function testMixByHand(tc)
            % half the loss, 10 % heavier, twice the life, weights 0.5, 0.3, 0.2
            ref = struct('mass', 80, 'efficiency', 1, 'overhaul', 1000, 'quiet', 3);
            M = struct('mass', 88, 'efficiency', 0.5, 'overhaul', 2000, 'quiet', 1);
            [v, p] = gbd.goal.mix(M, ref, struct('mass', 1, 'efficiency', 0.6, 'overhaul', 0.4));
            tc.verifyEqual(v, 0.5 * 10 - 0.3 * 50 - 0.2 * 50, 'RelTol', 1e-12);
            tc.verifyEqual({p.id}, {'mass', 'efficiency', 'overhaul'});
            tc.verifyEqual([p.weight], [0.5 0.3 0.2], 'AbsTol', 1e-12);
            tc.verifyEqual(sum([p.value]), v, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.goal.mix(ref, ref, gbd.goal.weights('operating').w), NaN);   % no cost known
            tc.verifyEqual(gbd.goal.mix(M, ref, struct('quiet', 1)), -5, 'AbsTol', 1e-12);
            tc.verifyTrue(isnan(gbd.goal.mix(M, ref, struct('mass', 0))));
        end

        function testInputsAndSpec(tc)
            S = gbd.lib.studyCase();
            q = gbd.goal.spec(S);
            tc.verifyEqual({q.goal, q.mass_pct, q.eta_min}, {'mass', 50, NaN});
            [S.objective, S.goal_mix, S.goal_w_mass, S.goal_w_quiet, S.goal_mass_mode] = deal('mix', 'own', 2, 0, 'free');
            q = gbd.goal.spec(S);
            tc.verifyEqual(q.weights, struct('mass', 2));
            tc.verifyEqual(q.mass_pct, Inf);
            tc.verifyEqual(gbd.goal.spec(struct()).goal, 'mass');     % a script of an earlier version
            tc.verifyEqual(gbd.goal.spec(S, 'goal', 'size', 'size', 'length').size, 'length');
            tc.verifyError(@() gbd.goal.spec(S, 'speed', 1), 'gbd:goal:spec');
            % own weights without one: the run does not start and says why
            reg = studyRegistry();
            reg.set('objective', 'mix');
            reg.set('goal_mix', 'own');
            m = reg.missing();
            tc.verifyTrue(any(strcmp({m.id}, 'goal_w_mass') & [m.blocks]));
            reg.set('goal_w_mass', 1);
            m = reg.missing();
            tc.verifyFalse(any(strcmp({m.id}, 'goal_w_mass')));
        end
    end
end

function [X, points, build] = spaceOf(code)
% The space of the design case of an architecture.
res = designCase(code);
c = res.catalog(strcmp({res.catalog.code}, code));
X = c.space(res.params);
[points, build] = deal(c.points, c.build);
end

function [G, x] = gridsOf(X, code, S)
G = cell(1, numel(X.stages));
for j = 1:numel(G)
    st = X.stages{j};
    st.share = 1000 * S.P_MC_kW / X.in.P;
    G{j} = gbd.goal.grid(X.in, st, struct('v_max', st.v_max));
end
x = gbd.goal.shaftFloor(code, X.in, X.u);
end

function o = pickOf(G, r, q)
% One variant of one stage set.
o = struct('mn', G.mn(q));
for f = {'mass', 'b', 'D', 't_c', 'a', 'da1', 'da2', 'loss', 'd_in', 'd_mid', 'ds', 'k', 'L10'}
    if isfield(G, f{1})
        o.(f{1}) = G.(f{1})(r, q);
    end
end
end
