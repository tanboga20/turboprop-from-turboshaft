classdef GoalMeasureTest < matlab.unittest.TestCase
%GOALMEASURETEST What a goal measures, and that its bound is one.
%   The stages gbd.goal.grid rates at once are compared with the legacy functions one by one,
%   the bounds with the designs they stand for.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        function testAStageHasNothingOfTheMetalsOfShaftAndHousing(tc, code)
            % its size is kept across a change of them (gbd.arch.stage.variant), not of the ring's
            [X, points] = spaceOf(code);
            other = gbd.mat.put(X.in, struct('shaft', 'TI64', 'housing', 'WE43'));
            tc.assertNotEqual([other.shaft_su, other.rho_al], [X.in.shaft_su, X.in.rho_al]);
            stiff = other;
            stiff.K_over = 1.1 * X.in.K_over;
            for j = 1:numel(X.stages)
                st = X.stages{j};
                st.share = 0.9;
                G = gbd.goal.grid(X.in, rmfield(st, intersect(fieldnames(st), {'shafts'})));
                [q, k] = find(G.ok(X.P(:, j), :).');
                for i = 1:min(numel(k), 400)        % the life with tilt and oil may still refuse one
                    p = points(X.in, X.teeth(k(i)));
                    sized = @(in) gbd.arch.stage.variant(p(j).t, p(j).T, p(j).n, in, ...
                        struct('mn', G.mn(q(i)), 'psi', G.psi(q(i)), 'KHb', NaN), p(j).n_lo);
                    [s, why] = sized(X.in);
                    if ~isempty(s), break, end
                end
                tc.assertNotEmpty(s, code);
                tc.verifyEmpty(why);
                tc.verifyEqual(sized(other), s, code);
                tc.verifyEqual(sized(X.in), s, code);
                tc.verifyNotEqual(sized(stiff), s, code);
            end
        end

        function testGridIsTheLegacySizing(tc, code)
            % 225 variants of each stage, a third of them around the limit and a third that
            % pass: the grid passes what gbd.arch.stage.variant passes, with its width, reserve,
            % planet life and noise; its mass is compared with whole designs in
            % testFastMeasureIsABound; the life with tilt, clearance and oil is not in the
            % grid and can only refuse more
            [X, points] = spaceOf(code);
            legacy = rmfield(X.in, intersect(fieldnames(X.in), {'roller'}));
            rng(3);
            for j = 1:numel(X.stages)
                st = X.stages{j};
                st.share = 0.9;
                st = rmfield(st, intersect(fieldnames(st), {'shafts'}));    % the stage alone
                G = gbd.goal.grid(X.in, st);
                tc.verifyGreaterThan(nnz(G.ok), 100);
                op = gbd.calc.noise.point(X.in, 0.9 * X.in.P);
                loud = gbd.goal.stageNoise(X.in, st, G, op);
                tc.verifyEqual(isfinite(loud), G.ok, code);
                used = ismember((1:size(G.ok, 1))', X.P(:, j)) & true(size(G.ok));    % by a tooth set
                near = find(used & abs(G.k - 1) < 0.15);        % around the limit, where it matters
                pass = find(used & G.ok);
                any_ = find(used);
                pick = [near(randi(numel(near), 1, 75)); any_(randi(numel(any_), 1, 75)); ...
                    pass(randi(numel(pass), 1, 75))];
                passed = 0;
                for i = reshape(pick, 1, [])
                    [r, q] = ind2sub(size(G.ok), i);
                    k = find(X.P(:, j) == r, 1);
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
                    tc.verifyEqual(s.b, G.b(i), at);
                    if isfield(s, 'r_sp')
                        tc.verifyEqual(s.r_sp.v, G.v(r, min(q, end)), 'RelTol', 1e-9, at);
                        tc.verifyEqual(s.brg.L10_mission, G.L10(i), 'RelTol', 1e-9, at);
                    else
                        tc.verifyEqual(s.r.v, G.v(r, min(q, end)), 'RelTol', 1e-9, at);
                    end
                    tc.verifyEqual(10 * log10(loud(i)), indexOf(st, s, p(j).t, op), 'AbsTol', 1e-6, at);
                end
                tc.verifyGreaterThan(passed, 30, code);
            end
        end

        function testFastMeasureIsABound(tc, code)
            % 200 designs of the search and as many of other modules and widths: no design is
            % lighter, smaller or loses less than its stages say, and none has a larger reserve
            % or a longer life; its noise is that of its stages. Where the stages give every shaft
            % (M1, M2, M4) the bound is the mass of the design with the least bolts in its housing
            % joint. The bound from the least values of all variants of a tooth set is below
            % that of each of them
            res = designCase(code);
            [X, points, build] = spaceOf(code);
            [G, x] = gridsOf(X, code, res.params);
            rng(5);
            [n, exact] = deal(0);
            slack = Inf;
            P_MC = 1000 * res.params.P_MC_kW;
            P_prop = gbd.goal.propLoss(X.in, P_MC / X.in.P, gbd.calc.shared.oil('mil23699', 115).nu);
            for trial = 1:8000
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
                [y.d_mid, y.u, y.phase] = deal(x.d_mid(k), x.u(k), x.phase(k, :));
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
                if any(strcmp(code, {'M1', 'M2', 'M4'}))
                    tc.verifyEqual(B.mass, gbd.arch.layout.drawnMass(code, L, X.in, 0).total, 'RelTol', 1e-9, at);
                end
                for j = 1:numel(G)
                    O{j} = leastOf(G{j}, X.P(k, j));
                end
                tc.verifyLessThanOrEqual(gbd.goal.bound(code, X.in, y, O, false).mass, B.mass * tol, at);
                for j = 1:numel(G)
                    O{j} = pickOf(G{j}, X.P(k, j), q(j));
                end
                y = B.y;                                 % how far its shafts bend
                if isfield(G{1}, 'y')
                    y = G{1}.y(X.P(k, 1), q(1));
                end
                real = 0;
                for v = gbd.calc.shaft.designSets(gbd.goal.asResult(res.params, code, X.in, L, st))
                    v_ = v.values;
                    if strcmp(v_.shaft_model, 'simply_supported')
                        real = max(real, gbd.calc.shaft.deflection(v_.shaft_model, v_.do_mm, v_.di_mm, v_.L_mm, ...
                            v_.Fr_N, v_.x_mm, [], v_.E_MPa).y_load);
                    end
                end
                tc.verifyLessThanOrEqual(y, real * tol, at);
                if ~strcmp(code, 'M3')
                    tc.verifyEqual(y, real, 'RelTol', 1e-9, at);
                end
                exact = exact + (y >= real * (1 - 1e-9));
                r = gbd.goal.asResult(res.params, code, X.in, L, st);
                tc.verifyEqual(10 * log10(sum(cellfun(@(o) o.noise, O))), ...
                    gbd.goal.measures(r, {'quiet'}).quiet.value, 'AbsTol', 1e-6, at);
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
                    loss = 100 * (sum(cellfun(@(o) o.loss, O)) + B.loss + P_prop) / P_MC;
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
            tc.verifyGreaterThan(exact, 0.95 * n);  % M3: its offset is known but for a hair (nextMesh)
            fprintf('GoalMeasureTest: %s, the mass bound is at least %.3f of the mass, the bending exact for %d of %d\n', ...
                code, slack, exact, n);
        end

        function testNoSizingMakesADesignLighterThanItsBound(tc, code)
            % Ten designs with their shafts sized for every condition: some get lighter than they
            % were built, none lighter than the bound with the lightest shafts its loads allow and
            % none with less losses than its bound
            res = designCase(code);
            [X, points, build] = spaceOf(code);
            rng(7);
            [n, lighter] = deal(0);
            [slack, worst] = deal(Inf, 0);
            P_MC = 1000 * res.params.P_MC_kW;
            [G, x0] = gridsOf(X, code, res.params, true);
            [H, prop] = deal(G, []);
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
                s = cell(1, numel(G));
                st = struct('mn', {}, 'psi', {}, 'KHb', {});
                for j = 1:numel(G)
                    st(j) = struct('mn', G{j}.mn(q(j)), 'psi', G{j}.psi(q(j)), 'KHb', X.in.f.KHb);
                    s{j} = gbd.arch.stage.variant(p(j).t, p(j).T, p(j).n, X.in, st(j), p(j).n_lo);
                end
                if any(cellfun(@isempty, s)), continue, end
                L = build(X.in, t, s, NaN);
                if isempty(L), continue, end
                r = gbd.size.candidate(code, res.params, X.in, L, st);
                best = r.R.best;
                Y = X;
                if any(strcmp(code, {'M1', 'M2', 'M4'}))    % no gear loads this shaft
                    Y.in.sized.prop = [best.prop.sh.d_o, best.prop.sh.d_i];
                    if ~isequal(prop, Y.in.sized.prop)
                        prop = Y.in.sized.prop;
                        [H, x0] = gridsOf(Y, code, res.params, true);
                    end
                end
                x = x0;
                [x.d_mid, x.u, x.phase, x.lean] = deal(x.d_mid(k), x.u(k), x.phase(k, :), true);
                O = cell(1, numel(G));
                for j = 1:numel(G)
                    O{j} = pickOf(H{j}, X.P(k, j), q(j));
                end
                B = gbd.goal.bound(code, Y.in, x, O, true);
                at = sprintf('%s set %d m %s', code, k, mat2str([st.mn]));
                tol = 1 + 1e-9;
                tc.verifyLessThanOrEqual(B.mass, best.mass.total * tol, at);
                tc.verifyLessThanOrEqual([B.D_z, B.L_g], [best.env.D_z, best.env.L_g] * tol, at);
                if ~isnan(best.key.offset)
                    tc.verifyLessThanOrEqual(B.offset, best.key.offset * tol, at);
                end
                P_prop = gbd.goal.propLoss(X.in, P_MC / X.in.P, gbd.calc.shared.oil('mil23699', 115).nu, true);
                loss = 100 * (sum(cellfun(@(o) o.loss, O)) + B.loss + P_prop) / P_MC;
                tc.verifyLessThanOrEqual(loss, gbd.goal.measures(r, {'efficiency'}).efficiency.value * tol, at);
                lighter = lighter + (best.mass.total < L.mass.total * (1 - 1e-9));
                [slack, worst] = deal(min(slack, B.mass / best.mass.total), max(worst, B.mass / best.mass.total));
                n = n + 1;
                if n == 10, break, end
            end
            tc.verifyEqual(n, 10);
            tc.verifyGreaterThan(slack, 0.8, code);
            fprintf('GoalMeasureTest: %s, %d of %d designs lighter once sized, their bound %.3f to %.3f of the mass\n', ...
                code, lighter, n, slack, worst);
        end

        function testTheQuickBoundsAreBelowTheFullOnes(tc, code)
            % the search asks two quicker bounds first: that of the least shafts, and that of all widths
            % of one module in each stage. Neither may be above the full bound of a variant, and what
            % they refuse no variant may be allowed to have
            S = designCase(code).params;
            X = spaceOf(code);
            rng(3);
            [n, refused] = deal(0);
            [quick, wide] = deal(zeros(1, 0));
            for lean = [true false]
                [G, x0] = gridsOf(X, code, S, lean);
                [sets, single, all_] = deal(zeros(0, 1), zeros(0, 1), cell(0, numel(G)));
                for trial = 1:150
                    k = randi(size(X.P, 1));
                    [full, least] = deal(cell(1, numel(G)));
                    for j = 1:numel(G)
                        r = X.P(k, j);
                        ok = find(G{j}.ok(r, :));
                        if isempty(ok), break, end
                        q = ok(randi(numel(ok)));
                        full{j} = pickOf(G{j}, r, q);
                        one = G{j};
                        one.ok = one.ok & one.mn == one.mn(q);
                        least{j} = leastOf(one, r);
                        for f = {'M_in', 'M_mid', 'Ft', 'ds'}
                            if isfield(one, f{1})
                                least{j}.(f{1}) = min(one.(f{1})(r, one.ok(r, :)));
                            end
                        end
                    end
                    if any(cellfun(@isempty, least)), continue, end
                    x = x0;
                    [x.d_mid, x.u, x.phase, x.lean] = deal(x.d_mid(k), x.u(k), x.phase(k, :), lean);
                    a = gbd.goal.bound(code, X.in, x, full, true);
                    x.quick = true;
                    b = gbd.goal.bound(code, X.in, x, full, true);
                    [x.one_module, x.phase] = deal(true, NaN(1, 2));
                    c = gbd.goal.bound(code, X.in, x, least, false);
                    at = sprintf('%s set %d m %s lean %d', code, k, mat2str(cellfun(@(o) o.mn, full)), lean);
                    tol = 1 + 1e-9;
                    tc.verifyLessThanOrEqual(b.mass, a.mass * tol, at);
                    tc.verifyLessThanOrEqual(c.mass, a.mass * tol, at);
                    tc.verifyLessThanOrEqual([c.D_z, c.L_g], [a.D_z, a.L_g] * tol, at);
                    if ~isnan(a.offset)
                        tc.verifyLessThanOrEqual(c.offset, a.offset * tol, at);
                    end
                    if c.refused
                        tc.verifyTrue(a.refused, at);
                    end
                    [sets(end + 1, 1), single(end + 1, 1), all_(end + 1, :)] = deal(k, c.mass, least); %#ok<AGROW>
                    refused = refused + a.refused;
                    n = n + 1;
                    if isfinite(a.mass)
                        wide(end + 1) = c.mass / a.mass; %#ok<AGROW>
                        if lean
                            quick(end + 1) = b.mass / a.mass; %#ok<AGROW>
                        end
                    end
                end
                x = x0;                             % the search asks for all of them at once
                [x.d_mid, x.u, x.phase, x.lean, x.quick, x.one_module] = deal(x.d_mid(sets), x.u(sets), NaN(1, 2), lean, true, true);
                O = cell(1, numel(G));
                for j = 1:numel(G)
                    O{j} = table2struct(struct2table([all_{:, j}]), 'ToScalar', true);
                end
                tc.verifyEqual(gbd.goal.bound(code, X.in, x, O, false).mass, single, 'RelTol', 1e-9);
            end
            tc.verifyGreaterThan(numel(wide), 60);
            fprintf('GoalMeasureTest: %s, %d variants (%d refused), the quick bound %.3f to %.3f of the full one, that of a module %.3f to %.3f\n', ...
                code, n, refused, min(quick), max(quick), min(wide), max(wide));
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

        function testCostCountsWhatHasAPrice(tc)
            % with the general price list the priced lines of the made parts, and the note names
            % the rest; with a price for everything the cost of the made parts on their page
            res = designCase('M4');
            t = tic;
            m = gbd.goal.measures(res, {'cost'}).cost;
            fprintf('GoalMeasureTest: the cost of a design takes %.1f s\n', toc(t));
            Q = gbd.prod.plan(gbd.cad.partPlan(res), [], res);
            tc.verifyTrue(isnan(Q.total.cost));
            made = Q.items(~arrayfun(@(q) strcmp(q.part.make_buy, 'buy'), Q.items));
            lines = arrayfun(@(q) sum([q.cost.lines(~isnan([q.cost.lines.price])).cost]) * max([q.part.qty, 1]), made);
            tc.verifyEqual(m.value, sum(lines), 'RelTol', 1e-12);
            tc.verifyEqual({m.items.key}, arrayfun(@(q) q.part.id, made, 'UniformOutput', false));
            tc.verifySubstring(m.note_en, gbd.ui.str('goal_cost_material', 'en'));
            item = unique({Q.total.missing.item}, 'stable').';
            list = table(string(item), repmat(100, numel(item), 1), repmat("test", numel(item), 1), ...
                'VariableNames', {'item', 'price', 'source'});
            full = struct('rates', list);
            Q = gbd.prod.plan(gbd.cad.partPlan(res), full, res);
            made = Q.items(~arrayfun(@(q) strcmp(q.part.make_buy, 'buy'), Q.items));
            m = gbd.goal.measures(res, {'cost'}, struct('prod', full)).cost;
            tc.verifyEqual(m.value, sum(arrayfun(@(q) q.cost.cost * max([q.part.qty, 1]), made)), 'RelTol', 1e-12);
            tc.verifyEqual(m.note_tr, gbd.ui.str('goal_cost_all', 'tr'));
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
            m = gbd.goal.measures(res, {'quiet', 'margin'});
            tc.verifyEqual(sum([m.quiet.items.value]), 1, 'RelTol', 1e-12);
            tc.verifyEqual({m.quiet.items.key}, {gbd.arch.parts(res).meshes.key});
            tc.verifyFalse(any(contains(m.margin.items.name_en, {'_', ','})), m.margin.items.name_en);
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

function I = indexOf(st, s, t, op)
% The noise index of a design made of one stage; M3 as two equal ones, half of their power.
if isfield(s, 'r_sp')
    I = gbd.calc.noise.index('M4', struct('t', t, 's', s), op);
elseif st.paths == 1
    I = gbd.calc.noise.index('M0', struct('s', s), op);
else
    I = gbd.calc.noise.index('M3', struct('s1', s, 's2', s), op) - 10 * log10(2);
end
end

function [G, x] = gridsOf(X, code, S, sized)
G = cell(1, numel(X.stages));
for j = 1:numel(G)
    st = X.stages{j};
    [st.share, st.sized] = deal(1000 * S.P_MC_kW / X.in.P, nargin > 3 && sized);
    G{j} = gbd.goal.grid(X.in, st, struct('v_max', st.v_max));
    G{j}.noise = gbd.goal.stageNoise(X.in, st, G{j}, gbd.calc.noise.point(X.in, 1000 * S.P_MC_kW));
end
x = gbd.goal.shaftFloor(code, X.in, X.u);
if isfield(X, 'phase')
    x.phase = X.phase;
end
x.oil = struct('nu', gbd.calc.shared.oil('mil23699', 115).nu, 'share', 1000 * S.P_MC_kW / X.in.P);
end

function o = pickOf(G, r, q)
% One variant of one stage set.
o = struct('mn', G.mn(q));
for f = {'mass', 'b', 'D', 't_c', 'a', 'da1', 'da2', 'loss', 'd_in', 'd_mid', 'ds', 'd_sun', 'bore1', ...
        'bore2', 'M_in', 'M_mid', 'Ft', 'k', 'L10', 'noise'}
    if isfield(G, f{1})
        o.(f{1}) = G.(f{1})(r, q);
    end
end
end

function o = leastOf(G, r)
% The least value of each field over the variants of one stage set that can stand.
o = struct('mn', min(G.mn(G.ok(r, :))));
for f = {'mass', 'b', 'D', 't_c', 'a', 'da1', 'da2', 'd_in', 'd_mid', 'd_sun', 'bore1', 'bore2'}
    if isfield(G, f{1})
        o.(f{1}) = min(G.(f{1})(r, G.ok(r, :)));
    end
end
end
