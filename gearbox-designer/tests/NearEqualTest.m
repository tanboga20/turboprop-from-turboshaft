classdef NearEqualTest < matlab.unittest.TestCase
    %NEAREQUALTEST The designs of nearly equal mass: which ones they are (gbd.goal.near), what is said
    %   of each (gbd.goal.nearEqual, nearText), the page Arrangements (ArchPage) and its report. The
    %   designs are those the searches of the design cases found (designCase); only where a rule asks
    %   for a tie or for two arrangements of one mass are their masses entered here.

    methods (Test)
        function testTheListOfASearch(tc)
            res = designCase('M1');
            [N, D] = deal(res.near, res.R.designs);
            m = arrayfun(@drawnOf, D);
            holds = true(1, numel(D));
            holds(res.R.weighed.failed) = false;
            tc.assertGreaterThan(nnz(holds & ~isnan(m)), 0);
            tc.verifyEqual(N.least, min(m(holds)));
            tc.verifyEqual(N.least, gbd.arch.massOf(res.R.best), 'RelTol', 1e-12);     % the design shown
            z = arrayfun(@teethOf, D, 'UniformOutput', false);
            light = holds & m <= 1.03 * N.least;
            near = N.designs([N.designs.mass] <= 1.03 * N.least);
            listed = [arrayfun(@(d) teethOf(d.L), near, 'UniformOutput', false), cellfun(@(n) counts(n), N.rest, 'UniformOutput', false)];
            tc.verifyEqual(sort(listed), unique(z(light)));         % each set of teeth once
            tc.verifyLessThanOrEqual(numel(N.designs), 12);
            tc.verifyLessThanOrEqual([N.designs.mass], 1.06 * N.least);     % for the case that lighter ones do not last
            tc.verifyFalse(any([N.designs.extra]));
            tc.verifyEqual(N.limit_pct, 3);
            tc.verifyTrue(issorted([N.designs.mass]));
            for n = unique(arrayfun(@(d) d.t.N, D(light)))          % every planet count is in it
                tc.verifyTrue(any(arrayfun(@(d) d.L.t.N == n, N.designs)), sprintf('N = %d', n));
            end
            guess = arrayfun(@(d) d.mass.total, D);                 % what was seen and not weighed is counted
            may = arrayfun(@(d) all(d.key.v <= d.key.v_max), D);
            tc.verifyEqual(N.open, numel(setdiff(z(may & isnan(m) & holds & guess <= 1.03 * N.least), z(holds & ~isnan(m)))));
        end

        function testOneDesignAlone(tc)
            res = alone(designCase('M1'));
            N = gbd.goal.nearEqual(res);
            tc.verifySize(N.rows, [1 1]);
            tc.verifyEqual([N.more, N.open, N.short.planet, N.short.place, N.short.steel, numel(N.short.checks)], zeros(1, 6));
            tc.verifyEqual([N.rows.pct], 0);
            T = gbd.goal.nearText(N);
            tc.verifyFalse(T.table);
            tc.verifyEqual(T.lead, gbd.calc.shared.say('near_one', 3));
            tc.verifyEmpty(T.notes);
            P = page(tc, res);
            shown(P, true);
            tc.verifySubstring(P.Near.Body, T.lead{1});
            tc.verifyFalse(contains(P.Near.Body, '<table'));
            [B, D] = gbd.report.pages.architectures(res);
            tc.verifySubstring(gbd.report.doc.html(B, 'en'), gbd.ui.esc(T.lead{2}));
            tc.verifyFalse(any(strcmp({D.id}, 'arch_near')));
        end

        function testATieHasOneOrder(tc)
            [c, S] = weighedCase('M1', @(j) 100);
            a = gbd.goal.near(c, S);
            c.R.designs = flip(c.R.designs);
            b = gbd.goal.near(c, S);
            tc.assertGreaterThan(numel(a.designs), 1);
            tc.verifyEqual({b.designs.choice}, {a.designs.choice});
            tc.verifyEqual(b.rest, a.rest);
            tc.verifyEqual([a.designs.mass], 100 * ones(1, numel(a.designs)));
        end

        function testEveryArrangementHasItsPlace(tc)
            % twelve lighter designs of one arrangement do not push the other one out
            [c, S] = weighedCase('M1', @(j) 100 + 0.0001 * j);
            c(2) = weighedCase('M4', @(j) 101.9 + 0.0001 * j);
            N = gbd.goal.near(c, S);
            tc.verifySize(N.designs, [1 12]);
            tc.verifyTrue(any(strcmp({N.designs.arch}, 'M4')));
            tc.verifyEqual(N.designs(1).arch, 'M1');
            tc.verifyNumElements(N.rest, numel(c(1).R.designs) + numel(c(2).R.designs) - 12);
        end

        function testOnlyWeighedDesignsThatHoldAreInIt(tc)
            [c, S] = weighedCase('M1', @(j) 100 + 0.01 * j);
            tc.verifyEqual(gbd.goal.near(c, S).least, 100.01);
            c.R.weighed.failed(1) = true;                           % weighed, and it does not hold
            tc.verifyEqual(gbd.goal.near(c, S).least, 100.02);
            c.R.designs(2).key.v = 2 * c.R.designs(2).key.v_max;    % too fast at the pitch line
            N = gbd.goal.near(c, S);
            tc.verifyEqual([N.least, N.open], [100.03, 0]);
            c.R.designs(3).mass.drawn = NaN;                        % seen, not weighed
            c.R.designs(3).mass.total = 90;
            N = gbd.goal.near(c, S);
            tc.verifyEqual([N.least, N.open], [100.04, 1]);
        end

        function testTheValuesAreThoseOfTheOtherPages(tc)
            res = several();
            N = gbd.goal.nearEqual(res);
            tc.verifyEqual(N.why, {'', ''});
            tc.verifyEqual(find([N.rows.is_shown]), 1);
            tc.verifyFalse(N.moved);
            [r, q] = deal(N.rows(1), gbd.calc.shared.oneDesign(res));
            tc.verifyEqual(r.mass, gbd.arch.massOf(res.R.best), 'RelTol', 1e-12);
            tc.verifyEqual(r.efficiency.value, 100 - gbd.goal.measures(q, {'efficiency'}).efficiency.value, 'RelTol', 1e-12);
            tc.verifyEqual(r.margin.value, gbd.goal.reserve('design', q), 'RelTol', 1e-9);
            tc.verifyNotEmpty(r.margin.of{1});
            L = vertcat(gbd.size.planetLives(q).life);              % the life each bearing is judged by
            h = L(:, 1);
            for b = gbd.calc.bearing.designSets(q)
                [~, h(end + 1)] = gbd.size.leastBore(b.values, b.values.d_mm, q.R.in); %#ok<AGROW>
            end
            tc.verifyEqual(r.life.value, min(h), 'RelTol', 1e-9);
            tc.verifyGreaterThanOrEqual(r.life.value, N.asked);
            tc.verifyEqual(N.asked, res.params.L10_req_h);
            tc.verifyNotEmpty(r.life.of{1});
            [~, S] = gbd.cad.bom(gbd.cad.partPlan(q), [], 'en');    % the whole plan has the parts of the quick one
            tc.verifyEqual(r.parts.value, S.pieces);
            for k = 2:numel(N.rows)                                 % the others: as when they are chosen
                own = gbd.run(res.params, 'Choice', N.rows(k).choice);
                tc.verifyEqual(N.rows(k).mass, gbd.arch.massOf(own.R.best), 'RelTol', 1e-9);
                tc.verifyEqual(N.rows(k).margin.value, gbd.goal.reserve('design', gbd.calc.shared.oneDesign(own)), 'RelTol', 1e-9);
            end
        end

        function testAMissingValueSaysWhy(tc)
            old = rmfield(designCase('M1'), 'near');                % a result kept by an older version
            N = gbd.goal.nearEqual(old);
            tc.verifyEmpty(N.rows);
            tc.verifyEqual(gbd.goal.nearText(N).lead, gbd.calc.shared.say('near_not_kept'));
            tc.verifyEqual(gbd.goal.nearEqual([]).why, gbd.calc.shared.say('near_no_design'));
            old = designCase('M1');                                 % a search that weighed nothing
            c = old.candidates(strcmp({old.candidates.code}, 'M1'));
            for k = 1:numel(c.R.designs)
                c.R.designs(k).mass.drawn = NaN;
            end
            old.near = gbd.goal.near(gbd.goal.near(c, old.params), old);
            tc.verifyEmpty(old.near.designs);
            tc.verifyEqual(gbd.goal.nearEqual(old).why, gbd.calc.shared.say('near_not_weighed'));
            N = gbd.goal.nearEqual(several());
            N.rows(2).parts = struct('value', NaN, 'of', {{'', ''}}, 'why', {gbd.calc.shared.say('near_parts_undrawn')}, 'state', '');
            N.rows(3).parts = N.rows(2).parts;
            [N.open, N.more] = deal(7, 4);
            T = gbd.goal.nearText(N);
            tc.verifyNumElements(T.gaps, 1);
            tc.verifyTrue(any(cellfun(@(t) isequal(t, gbd.calc.shared.say('near_open', 7)), T.notes)));
            tc.verifyTrue(any(cellfun(@(t) isequal(t, gbd.calc.shared.say('near_more', 4)), T.notes)));
            for r = N.rows([2 3])                                   % the rows of one reason in one text
                tc.verifySubstring(T.gaps{1}{1}, r.teeth{1});
            end
            tc.verifyFalse(contains(T.gaps{1}{1}, N.rows(1).teeth{1}));
            tc.verifySubstring(T.gaps{1}{1}, gbd.ui.str('near_parts_undrawn', 'tr'));
        end

        function testAChosenDesignKeepsTheList(tc)
            res = several();
            tc.assertGreaterThan(numel(res.near.designs), 1);
            own = gbd.run(res.params, 'Choice', res.near.designs(2).choice);
            tc.verifyEmpty(own.near);
            tc.verifyEqual(gbd.goal.nearEqual(own).why, gbd.calc.shared.say('near_not_kept'));
            own.near = gbd.goal.near(res.near, own);
            tc.verifyEqual(own.near, res.near);                     % one of the list: the list as it was
            N = gbd.goal.nearEqual(own);
            tc.verifyEqual(find([N.rows.is_shown]), 2);
            tc.verifyFalse(N.moved);                                % not the temperatures, the user

            D = res.R.designs;                                      % one that is heavier than the limit
            [~, k] = max(arrayfun(@(d) d.mass.total, D));
            tc.assertGreaterThan(D(k).mass.total, 1.04 * res.near.least);
            far = gbd.run(res.params, 'Choice', gbd.arch.choice(res, D(k), 'mass'));
            far.near = gbd.goal.near(own.near, far);
            tc.verifyNumElements(far.near.designs, numel(res.near.designs) + 1);
            N = gbd.goal.nearEqual(far);
            tc.verifyEqual(nnz([N.rows.pct] <= 3) + N.more + N.short.planet + N.short.place + N.short.steel + sum([N.short.checks.n]), ...
                nnz([res.near.designs.mass] <= 1.03 * res.near.least) + numel(res.near.rest));
            tc.verifyTrue(N.rows(end).is_shown);
            tc.verifyEqual(N.rows(end).mass, gbd.arch.massOf(far.R.best), 'RelTol', 1e-12);
            tc.verifyGreaterThan(N.rows(end).pct, 3);
            tc.verifySubstring(gbd.goal.nearText(N).notes{1}{1}, extractBefore(gbd.ui.str('near_outside', 'tr'), '%'));
            tc.verifyEqual(gbd.goal.near(far.near, own), res.near); % the next choice takes its place

            wide = res.near.designs(2).choice;                      % the teeth of the list with another width
            wide.stage(1).psi = 1.05 * wide.stage(1).psi;
            wide = gbd.run(res.params, 'Choice', wide);
            tc.assertTrue(wide.ok);
            wide.near = gbd.goal.near(res.near, wide);
            tc.verifyNumElements(wide.near.designs, numel(res.near.designs) + 1);
            N = gbd.goal.nearEqual(wide);
            tc.verifyNumElements(N.rows, numel(gbd.goal.nearEqual(res).rows));  % one row for one set of teeth
            tc.verifyEqual(N.rows([N.rows.is_shown]).mass, gbd.arch.massOf(wide.R.best), 'RelTol', 1e-12);
        end

        function testSettlingKeepsTheList(tc)
            for code = {'M0', 'M1'}
                res = designCase(code{1});
                list = res.near.designs;
                res = gbd.size.settle(res);
                five = res.near.designs(~[res.near.designs.extra]);
                tc.verifyEqual({five.choice}, {list.choice});       % one basis, whatever the shafts became
                tc.verifyEqual([five.mass], [list.mass]);
                N = gbd.goal.nearEqual(res);
                tc.verifyEqual(nnz([N.rows.is_shown]), 1, code{1});
                tc.verifyEqual(N.settled, gbd.arch.massOf(res.R.best));
                tc.verifyEqual(N.moved, ~N.rows(1).is_shown);
                packed = gbd.results.unpack(gbd.results.pack('k', res, [], 1));
                tc.verifyEqual(gbd.goal.nearEqual(packed).rows, N.rows);    % and storing it too
            end
        end

        function testTheResultKeepsTheTable(tc)
            res = several();
            N = gbd.goal.nearEqual(res);
            tc.verifyFalse(gbd.goal.hasNear(res));
            said = {};
            nothingKept();
            full = gbd.goal.withNear(res, @(varargin) hear(varargin{:}));
            tc.verifyTrue(gbd.goal.hasNear(full));
            tc.verifyTrue(isequaln(gbd.goal.nearEqual(full), N));
            tc.verifyEqual(unique(cellfun(@(x) x{1}, said, 'UniformOutput', false)), {'near_table'});
            tc.verifyGreaterThanOrEqual(numel(said), numel(N.rows) + 1);
            for lang = {'tr', 'en'}                                 % the words of the progress window
                w = gbd.ui.progressText(said{end}{:}, lang{1});
                tc.verifySubstring(w, sprintf(' %d', said{end}{2}));
                tc.verifySubstring(w, extractBefore(gbd.ui.str('near_progress', lang{1}), '%d'));
            end
            said = {};
            tc.verifyTrue(isequaln(gbd.goal.withNear(full, @(varargin) hear(varargin{:})), full));
            tc.verifyEmpty(said);                                   % it is there: nothing is calculated
            tc.verifyTrue(gbd.goal.hasNear(gbd.results.unpack(gbd.results.pack('k', full, [], 1))));
            nothingKept();
            tc.verifyError(@() gbd.goal.withNear(res, @(varargin) error('gbd:app:stopped', 'Stop.')), 'gbd:app:stopped');

            own = gbd.run(res.params, 'Choice', N.rows(2).choice);  % another design: another table
            own.near = gbd.goal.near(full.near, own);
            tc.verifyFalse(gbd.goal.hasNear(own));
            tc.verifyEqual(find([gbd.goal.nearEqual(gbd.goal.withNear(own)).rows.is_shown]), 2);
            warm = full;                                            % and the same one with its temperatures
            warm.R.best.mass.drawn = warm.R.best.mass.drawn + 1;
            tc.verifyFalse(gbd.goal.hasNear(warm));
            for x = {[], own.near.designs([]), struct('ok', false)}
                tc.verifyTrue(gbd.goal.hasNear(x{1}));              % nothing to work out
            end

            function hear(varargin)
                said{end + 1} = varargin;
            end
        end

        function testOpeningThePageRunsNoDesign(tc)
            % for a result with the table nothing is worked out, for an older one the page first says that it
            % is calculating; no design is searched or run anew in either case
            res = several();
            wide = res.near.designs(1).choice;                      % the teeth of the list with another width
            wide.stage(1).psi = 1.05 * wide.stage(1).psi;
            wide = gbd.run(res.params, 'Choice', wide);
            tc.assertTrue(wide.ok);
            wide.near = gbd.goal.near(res.near, wide);
            tc.assertTrue(wide.near.designs(end).extra);
            wait = gbd.ui.esc(gbd.ui.str('near_wait', 'tr'));
            tc.addTeardown(@() profile('off'));
            for full = [false true]
                if full
                    wide = gbd.goal.withNear(wide);
                end
                nothingKept();
                P = page(tc, wide);
                bodies = {};
                heard = addlistener(P.Near, 'Body', 'PostSet', @(~, ~) hear());
                profile('on');
                shown(P, true);
                profile('off');
                files = {profile('info').FunctionTable.FileName};
                delete(heard);
                tc.assertTrue(any(endsWith(files, 'nearEqual.m')));
                tc.verifyFalse(any(endsWith(files, fullfile('+gbd', 'run.m'))));
                tc.verifyEqual(any(endsWith(files, 'candidate.m')), ~full);
                tc.verifyEqual(contains(bodies, wait), [true(1, ~full), false]);
                tc.verifySubstring(bodies{end}, '<table');
                tc.verifyFalse(contains(P.Near.Body, 'NaN'));
                bodies = {};
                heard = addlistener(P.Near, 'Body', 'PostSet', @(~, ~) hear());
                render(P, wide, true);                              % the page keeps what it worked out
                delete(heard);
                tc.verifyFalse(any(contains(bodies, wait)));
            end

            function hear()
                bodies{end + 1} = P.Near.Body;
            end
        end

        function testTheDesignLeftForItsTemperaturesIsNamed(tc)
            % the settling took another one, as the first got too heavy with its temperatures
            res = several();
            res.R.sized.running = gbd.size.running(res);
            N = gbd.goal.nearEqual(res);
            tc.assertGreaterThan(numel(N.rows), 1);
            d = N.rows(find(~[N.rows.is_shown], 1)).choice;
            res.R.sized.teeth = struct('cause', 'hot_mass', 'value', 70, 'limit', 91.26, ...
                'from', struct('arch', d.arch, 'teeth', d.teeth, 'stage', d.stage, 'mass', 91.26), 'to', [], 'proven', false);
            N = gbd.goal.nearEqual(res);
            tc.verifyEqual(N.rows(N.left.row).choice, d);
            tc.verifyEqual(N.left.mass, 91.26);
            en = cellfun(@(x) x{2}, gbd.goal.nearText(N).notes, 'UniformOutput', false);
            want = gbd.calc.shared.say('near_left', N.rows(N.left.row).teeth, {'91,3', '91.3'});
            tc.verifyTrue(ismember(want{2}, en), strjoin(en, ' | '));
        end

        function testADesignThatDoesNotLastIsLeftOut(tc)
            % planet bearings 60 degrees warmer than they run, with all the oil there is
            res = several();
            many = numel(gbd.goal.nearEqual(res).rows);
            tc.assertGreaterThan(many, 1);
            res.R.sized.running = gbd.size.running(res);
            for k = find(cellfun(@isempty, {res.R.sized.running.class}))
                res.R.sized.running(k).T = res.R.sized.running(k).T + 60;
                res.R.sized.brg_oil.(res.R.sized.running(k).key) = 2;
            end
            N = gbd.goal.nearEqual(res);
            tc.verifySize(N.rows, [1 1]);                           % the design shown has its row all the same
            tc.verifyTrue(N.rows.is_shown);
            tc.verifyEqual([N.rows.life.state, N.rows.life.of], [{'short'}, gbd.calc.shared.say('maint_part_planet_roller', '2')]);
            tc.verifyLessThan(N.rows.life.value, N.asked);
            tc.verifyGreaterThanOrEqual(N.short.planet, many - 1);
            tc.verifyEqual(N.short.place, 0);
            T = gbd.goal.nearText(N);
            tc.verifyEqual(T.lead, gbd.calc.shared.say('near_only'));
            tc.verifyEqual(T.notes(1:2), {gbd.calc.shared.say('near_short_planet', N.short.planet), gbd.calc.shared.say('near_short_shown')});
            P = page(tc, res);
            shown(P, true);
            tc.verifySubstring(P.Near.Body, T.lead{1});
        end

        function testADesignThatFailsAConditionWarmIsLeftOut(tc)
            % T56-A-1. The running temperatures ask for another gear steel. With it the design with 39 and 134
            % teeth uses 0.86 of what the material below its hardened layer carries, and 0.8 is the limit.
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 't56_a1');
            res = gbd.size.settle(gbd.run(reg));
            tc.assertTrue(res.ok, res.message_en);
            N = gbd.goal.nearEqual(res);
            tc.verifyTrue(ismember('flank_fracture', {N.short.checks.id}));
            teeth = arrayfun(@(r) r.teeth{2}, N.rows, 'UniformOutput', false);
            tc.verifyFalse(any(contains(teeth, '134')), strjoin(teeth, '; '));
            T = gbd.goal.nearText(N);
            tc.verifyTrue(any(cellfun(@(t) contains(t{2}, 'do not meet a condition at their running temperatures'), T.notes)));
        end

        function testTheTextCountsWhatFailsWarm(tc)
            % designs that left the table by their steel and by conditions: one note each, with number and name
            N = gbd.goal.nearEqual(several());
            before = numel(gbd.goal.nearText(N).notes);
            N.short.steel = 2;
            N.short.checks = struct('id', {'flank_fracture', 'pitting'}, 'n', {1, 3});
            K = gbd.audit.criteria([]);
            name = @(id) {K(strcmp({K.id}, id)).name_tr, K(strcmp({K.id}, id)).name_en};
            want = {gbd.calc.shared.say('near_short_steel', 2), ...
                gbd.calc.shared.say('near_short_check', 1, name('flank_fracture')), ...
                gbd.calc.shared.say('near_short_check', 3, name('pitting'))};
            T = gbd.goal.nearText(N);
            tc.verifyEqual(T.notes(1:3), want);
            tc.verifyNumElements(T.notes, before + 3);
            N.rows = N.rows([N.rows.is_shown]);
            N.left = [];
            T = gbd.goal.nearText(N);
            tc.verifyEqual(T.lead, gbd.calc.shared.say('near_only'));
            tc.verifyEqual(T.notes(1:3), want);
        end

        function testALifeNearTheLimitIsMarked(tc)
            N = gbd.goal.nearEqual(several());
            T = gbd.goal.nearText(N);
            tc.verifyEqual(T.asked, gbd.calc.shared.say('near_asked', {gbd.ui.fmt(N.asked, 'tr', 'Decimals', 0), gbd.ui.fmt(N.asked, 'en', 'Decimals', 0)}));
            tc.verifyFalse(any(cellfun(@(t) isequal(t, gbd.calc.shared.say('near_edge')), T.notes)));
            N.rows(2).life.state = 'edge';
            T = gbd.goal.nearText(N);
            tc.verifyEqual(T.marks(1:2), {{'', ''}, gbd.calc.shared.say('near_mark_edge')});
            tc.verifyTrue(any(cellfun(@(t) isequal(t, gbd.calc.shared.say('near_edge')), T.notes)));
        end

        function testTheEstimateSaysWhatTheWholeCalculationSays(tc)
            % the planet bearings of the other designs of the list, against gbd.size.withRunning
            res = several();
            res = gbd.size.settle(res);
            tc.assertNotEmpty(res.R.sized.running);
            seen = 0;
            for d = res.near.designs(~[res.near.designs.extra])
                st = [];
                if isfield(d.L, 'stage')
                    st = d.L.stage;
                end
                q = gbd.size.candidate(d.arch, res.params, d.in, d.L, st);
                tc.assertTrue(q.ok);
                has = @(x) min(arrayfun(@(p) p.life(1) / p.life(2), gbd.size.planetLives(x)));
                [guess, is] = deal(has(gbd.size.atHeatOf(q, res)), has(gbd.size.withRunning(q)));
                tc.verifyTrue(is >= 1 || guess < 1.07, d.name);     % the limits of gbd.goal.nearEqual
                tc.verifyTrue(is < 1 || guess >= 0.97, d.name);
                seen = seen + 1;
                if seen == 2
                    break
                end
            end
            tc.verifyGreaterThan(seen, 0);
            cold = rmfield(res.R.sized, 'running');
            res.R.sized = cold;
            tc.verifyEqual(gbd.size.atHeatOf(q, res), q);           % nothing known: nothing guessed
        end

        function testTheLeastBoreOfAPlace(tc)
            q = gbd.calc.shared.oneDesign(designCase('M1'));
            b = gbd.calc.bearing.designSets(q);
            v = b(find(arrayfun(@(x) strcmp(x.values.brg_type, 'cyl_roller') && x.values.Fr0_N > 0, b), 1)).values;
            [d, life] = gbd.size.leastBore(v, v.d_mm, q.R.in);
            tc.verifyEqual(d, v.d_mm);
            tc.verifyGreaterThanOrEqual(life, v.L10req_h);
            for k = 1:200
                v.L10req_h = 1.1 * v.L10req_h;
                [d, longer, own] = gbd.size.leastBore(v, v.d_mm, q.R.in);
                if ~isequal(d, v.d_mm)
                    break
                end
            end
            tc.verifyGreaterThan(d, v.d_mm);
            tc.verifyGreaterThanOrEqual(longer, v.L10req_h);
            tc.verifyLessThan(own, v.L10req_h);
            for x = v.d_mm:q.R.in.shaft_step:d - q.R.in.shaft_step  % none of the smaller ones
                w = v;
                w.d_mm = x;
                tc.verifyEqual(gbd.calc.bearing.choose(w).result, 'none');
            end
            v.L10req_h = 1e12;
            [d, longer] = gbd.size.leastBore(v, v.d_mm, q.R.in);
            tc.verifyEqual([d, longer], [NaN NaN]);
        end

        function testThePageShowsAndChooses(tc)
            res = several();
            [P, ctx] = page(tc, res);
            tc.verifyEmpty(P.Near.Body);                            % worked out when the page is open
            shown(P, true);
            N = gbd.goal.nearEqual(res);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                body = P.Near.Body;
                tc.verifyEqual(count(body, '<tr'), numel(N.rows) + 1);
                tc.verifySubstring(body, gbd.goal.nearText(N).asked{1 + strcmp(lang{1}, 'en')});
                tc.verifyEqual(count(body, 'data-click="choose:'), numel(N.rows) - 1);
                tc.verifySubstring(body, gbd.ui.str('near_shown', lang{1}));
                tc.verifySubstring(body, gbd.ui.esc(gbd.ui.str('near_choose_note', lang{1})));
                tc.verifyFalse(contains(body, 'NaN'));
            end
            k = find(~[N.rows.is_shown], 1);
            press(P, sprintf('choose:%d', k));
            tc.verifyEqual(ctx.Asked{end}, N.rows(k).choice);
            render(P, res, true);                                   % other inputs: nothing to choose
            tc.verifyFalse(contains(P.Near.Body, 'data-click'));
            render(P, [], false);
            tc.verifyEmpty(P.Near.Body);
        end

        function testTheReportHasTheTable(tc)
            res = several();
            [B, D] = gbd.report.pages.architectures(res);
            gbd.report.doc.validate(B);
            d = D(strcmp({D.id}, 'arch_near'));
            tc.assertNumElements(d, 1);
            N = gbd.goal.nearEqual(res);
            tc.verifyEqual(height(d.T), numel(N.rows));
            for lang = {'tr', 'en'}
                html = gbd.report.doc.html(B, lang{1});
                tc.verifyEqual(count(html, ['>' gbd.ui.str('near_title', lang{1}) '<']), 1);
                tc.verifySubstring(html, gbd.ui.str('near_shown', lang{1}));
                tc.verifyFalse(contains(regexprep(html, 'data:image[^"]*', ''), 'NaN'));
            end
        end

        function testTheFullReportHasItToo(tc)
            res = several();
            N = gbd.goal.nearEqual(res);
            res.trace = res.trace([]);                              % the section, without the pictures of every step
            for lang = {'tr', 'en'}
                folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
                gbd.report.writeHtml(res, folder, lang{1});
                html = fileread(fullfile(folder, 'index.html'));
                s = regexp(html, '<section class="card" id="near-equal">.*?</section>', 'match', 'once');
                tc.verifyEqual(count(s, '<tr'), numel(N.rows) + 1);
                tc.verifySubstring(s, gbd.ui.esc(gbd.goal.nearText(N).lead{1 + strcmp(lang{1}, 'en')}));
                tc.verifyFalse(contains(s, 'NaN'));
            end
        end
    end
end

function nothingKept()
% What was worked out for the page before does not help.
[~] = gbd.calc.shared.remember('near_equal', tic, @() 0, 1);
end

function res = several()
% The result of M1 as if its search had weighed three more of the designs it found, each with its real mass.
persistent kept
if isempty(kept)
    kept = designCase('M1');
    c = find(strcmp({kept.candidates.code}, 'M1'));
    D = kept.candidates(c).R.designs;
    in = kept.candidates(c).R.in;
    in = rmfield(in, intersect(fieldnames(in), {'sized'}));
    [~, order] = sort(arrayfun(@(d) d.mass.total, D));
    have = arrayfun(@teethOf, D(~isnan(arrayfun(@drawnOf, D))), 'UniformOutput', false);
    more = 0;
    for k = order
        if any(strcmp(teethOf(D(k)), have)) || any(D(k).key.v > D(k).key.v_max)
            continue
        end
        st = [];
        if isfield(D, 'stage')
            st = D(k).stage;
        end
        q = gbd.size.candidate('M1', kept.params, in, D(k), st);
        have{end + 1} = teethOf(D(k)); %#ok<AGROW>
        if q.holds
            D(k).mass.drawn = gbd.cad.designMass(q, gbd.cad.partPlan(q, struct('weigh', true))).drawn;
            more = more + 1;
        end
        if more == 3
            break
        end
    end
    kept.candidates(c).R.designs = D;
    kept.near = gbd.goal.near(gbd.goal.near(kept.candidates, kept.params), kept);
end
res = kept;
end

function res = alone(res)
% The result as if its search had found the lightest design only.
c = res.candidates(strcmp({res.candidates.code}, res.arch));
m = arrayfun(@drawnOf, c.R.designs);
[~, k] = min(abs(m - res.near.least));
[c.R.designs, c.R.weighed.failed] = deal(c.R.designs(k), false);
res.near = gbd.goal.near(gbd.goal.near(c, res.params), res);
end

function [c, S] = weighedCase(code, massOf)
% The designs of a design case, each set of teeth once, as if design j had been weighed with massOf(j) kg.
res = designCase(code);
S = res.params;
c = res.candidates(strcmp({res.candidates.code}, code));
D = c.R.designs;
D = D(arrayfun(@(d) all(d.key.v <= d.key.v_max), D));
[~, k] = unique(arrayfun(@teethOf, D, 'UniformOutput', false));
D = D(k);
for j = 1:numel(D)
    D(j).mass.drawn = massOf(j);
end
[c.R.designs, c.R.weighed.failed] = deal(D, false(1, numel(D)));
end

function m = drawnOf(d)
% The mass of the drawn parts of a design; NaN when it was not weighed.
m = NaN;
if isfield(d.mass, 'drawn') && ~isempty(d.mass.drawn)
    m = d.mass.drawn;
end
end

function s = teethOf(d)
s = sprintf(' %04d', gbd.diff.teethOf(d));
end

function s = counts(name)
s = name(3:end);
end

function [P, ctx] = page(tc, res)
ctx = StubContext();
ctx.Result = res;
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
P = gbd.tools.design.ArchPage(uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none'), ctx);
render(P, res, false);
end
