classdef AuditRunTest < matlab.unittest.TestCase
%AUDITRUNTEST One design through every criterion (gbd.audit.run): a row for each, its number
%   that of the page behind it, and nothing passes that was not judged: an error, a missing
%   input, a mesh that did not converge, a value taken over from another design, a limit the
%   company did not give. The library engines through the fast check, the T700 through the
%   detailed one, and the time a candidate takes.

    methods (Test)
        function testEveryCriterionHasARow(tc)
            A = study();
            k = gbd.audit.criteria();
            tc.verifyEqual({A.rows.id}, {k.id});
            wholeRows(tc, A);
            tc.verifyTrue(A.complete);
            tc.verifyEqual(sum(cell2mat(struct2cell(A.counts))), numel(k));
            tc.verifyEmpty(A.unused, strjoin(A.unused, ', '));
            % what the fast check leaves for the detailed one says so, and what the app cannot do
            for j = find(strcmp({k.tier}, 'final'))
                tc.verifyTrue(any(strcmp(A.rows(j).cause, {'later', 'data', 'part'})), k(j).id);
                tc.verifyNotEqual(A.rows(j).state, 'pass', k(j).id);
            end
            none = strcmp({k.tier}, 'none');
            tc.verifyTrue(all(strcmp({A.rows(none).cause}, 'none')));
            tc.verifyEqual({A.rows(none).reason_tr}, {k(none).why_tr});
            tc.verifyEqual(A.ok, ~any(strcmp({A.rows.state}, 'fail') & [A.rows.blocking]));
        end

        function testSameNumbersAsThePages(tc)
            % every row that was judged: the value and the limit are those of a check its page
            % gives for the design, and no check of the criterion there is closer to its limit
            res = cachedRun(studyRegistry());
            A = study();
            k = gbd.audit.criteria();
            n = 0;
            for r = A.rows(ismember({A.rows.state}, {'pass', 'fail'}))
                e = entryAt(r.tool);
                from = k(strcmp({k.id}, r.id)).from;
                if isempty(e) || isempty(e.compute) || strcmp(e.id, 'production.heat') || any(startsWith(from, 'design.audit'))
                    continue
                end
                ids = extractAfter(from(startsWith(from, [r.tool ':'])), ':');
                c = pageChecks(res, e);
                c = c(ismember({c.id}, ids));
                hit = cellfun(@(v, l) same(v, r.value) && same(l, r.limit), {c.value}, {c.limit});
                tc.verifyTrue(any(hit), sprintf('%s: %g against %g', r.id, r.value, r.limit));
                if isfinite(r.margin) && isscalar(unique(extractBefore(from, ':')))
                    m = arrayfun(@reserve, c);
                    if strcmp(r.id, 'splines')          % the better of a key and a spline
                        continue
                    end
                    tc.verifyEqual(r.margin, min(m), 'AbsTol', 1e-12, r.id);
                end
                n = n + 1;
            end
            tc.verifyGreaterThan(n, 12);
            row = @(id) A.rows(strcmp({A.rows.id}, id));
            % the numbers of the search itself, and the period of the maintenance plan
            L = res.R.best;
            tc.verifyEqual(row('pitting').value, min([L.s1.r.S_H, L.s2.r_sp.S_H, L.s2.r_pr.S_H]), 'RelTol', 1e-9);
            brg = gbd.maint.bearings(res);
            o = gbd.maint.interval('overhaul', struct('brg', brg, 'life', gbd.maint.life(res, brg)));
            tc.verifyEqual(row('overhaul').value, o.value);
        end

        function testErrorIsNotAPass(tc)
            % a calculation that stops: its criteria are not evaluated and give its error, also
            % where another calculation passed; the rest stays as it was
            S = gbd.audit.sources();
            S(strcmp({S.id}, 'calc.planetary')).run = @broken;
            A = gbd.audit.run(cachedRun(studyRegistry()), struct('Sources', S, 'only', ...
                {{'pitting', 'planet_assembly', 'shaft_yield'}}));
            for id = {'pitting', 'planet_assembly'}
                r = A.rows(strcmp({A.rows.id}, id{1}));
                tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'error'}, id{1});
                tc.verifySubstring(r.reason_en, 'the planets broke');
                tc.verifySubstring(r.reason_tr, 'Planet kademesi');
            end
            tc.verifyEqual(A.rows(strcmp({A.rows.id}, 'shaft_yield')).state, 'pass');
            tc.verifyEqual({A.used(strcmp({A.used.id}, 'calc.planetary')).state}, {'error'});
            tc.verifyFalse(A.complete);                     % only three criteria
        end

        function testMissingDataIsNotAPass(tc)
            k = criterion({'calc.a:x', 'calc.b:y'}, {'calc.a:sure'});
            ok = @(tool, id) check(tool, id, 1, 'pass', 2, 1);
            all = [ok('calc.a', 'x'), ok('calc.a', 'sure'), ok('calc.b', 'y')];
            tools = [tool('calc.a', 'ran'), tool('calc.b', 'ran')];
            judge = @(checks, tools) gbd.audit.evaluate(k, struct('tier', 'final', 'checks', checks, 'tools', tools));
            r = judge(all, tools);
            tc.verifyEqual({r.state, r.value, r.margin, r.judged}, {'pass', 2, 1, 2});
            % a check that could not be judged
            open = all;
            open(3) = check('calc.b', 'y', 1, 'not_evaluated', NaN, NaN);
            r = judge(open, tools);
            tc.verifyEqual({r.state, r.cause, r.reason_en}, {'not_evaluated', 'data', 'why not'});
            % the check on the calculation itself did not pass, or is not there
            unsure = all;
            unsure(2) = check('calc.a', 'sure', 1, 'finding', 9, 8);
            r = judge(unsure, tools);
            tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'});
            r = judge(all([1 3]), tools);
            tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'});
            % one of its checks its calculation should give and did not
            k.from{end + 1} = 'calc.a:z';
            r = gbd.audit.evaluate(k, struct('tier', 'final', 'checks', all, 'tools', tools));
            tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'});
            k.optional = {'calc.a:z'};
            r = gbd.audit.evaluate(k, struct('tier', 'final', 'checks', all, 'tools', tools));
            tc.verifyEqual(r.state, 'pass', 'an optional one may be missing');
            % a calculation that is not there, was stopped, or gave no check
            for state = {'absent', 'stopped', 'error'}
                r = judge(all(1:2), [tools(1), tool('calc.b', state{1})]);
                tc.verifyEqual({r.state, r.cause}, {'not_evaluated', state{1}});
            end
            % a check that only the worst estimate fails: its value without a verdict
            c = gbd.calc.check('x', {'ad', 'name'}, 'finding', 120, 100, '%', {'kesin değil', 'not certain'});
            set = struct('k', 1, 'label_tr', 'parça', 'label_en', 'part');
            x = gbd.audit.result('calc.a', set, '', c, {'x'});
            tc.verifyEqual({x.state, x.value, x.reason_en}, {'not_evaluated', 120, 'not certain'});
            tc.verifyEqual(gbd.audit.result('calc.a', set, '', c, {'y'}).state, 'finding');
            r = judge(gbd.audit.result(), [tools(1), tool('calc.b', 'empty')]);
            tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'});
            % nothing in the design it applies to: said, and not passed
            r = judge(gbd.audit.result(), [tool('calc.a', 'empty'), tool('calc.b', 'empty')]);
            tc.verifyEqual({r.state, r.cause}, {'info', 'part'});
            r = judge(all(3), [tool('calc.a', 'empty'), tools(2)]);
            tc.verifyEqual(r.state, 'pass', 'the other kind of part is there');
            % a failed check decides, whatever else is missing
            bad = open;
            bad(1) = check('calc.a', 'x', 1, 'finding', 0.8, 1);
            r = judge(bad, tools);
            tc.verifyEqual({r.state, r.value, r.failed}, {'fail', 0.8, 1});
            tc.verifyEqual(r.margin, -0.2, 'AbsTol', 1e-12);
            tc.verifyEqual(r.distance, -0.2, 'AbsTol', 1e-12);
            % also one of a rough result, which says so
            bad(2) = unsure(2);
            r = judge(bad, tools);
            tc.verifyEqual({r.state, r.value}, {'fail', 0.8});
            tc.verifySubstring(r.reason_en, gbd.ui.str('audit_reason_rough', 'en'));
        end

        function testMarginSaysHowMuch(tc)
            % the worst of several, a largest value, and a limit of zero
            k = criterion({'calc.a:x'}, {});
            judge = @(checks) gbd.audit.evaluate(k, struct('tier', 'fast', 'checks', checks, 'tools', tool('calc.a', 'ran')));
            r = judge([check('calc.a', 'x', 1, 'pass', 1.5, 1), check('calc.a', 'x', 2, 'pass', 80, 100)]);
            tc.verifyEqual({r.state, r.value, r.sense, r.judged}, {'pass', 80, 'max', 2});
            tc.verifyEqual([r.margin, r.distance], [0.2, 20], 'AbsTol', 1e-12);
            tc.verifyEqual({r.much_tr, r.much_en}, {'sınıra %20 var', '20 % inside the limit'});
            r = judge([check('calc.a', 'x', 1, 'finding', 130, 100), check('calc.a', 'x', 2, 'finding', 0.6, 1)]);
            tc.verifyEqual({r.value, r.sense, r.failed}, {0.6, 'min', 2});
            r = judge(check('calc.a', 'x', 1, 'finding', -0.03, 0));
            tc.verifyEqual(r.margin, NaN);
            tc.verifyEqual(r.much_en, '0.03 below the limit');
            tc.verifyEqual(r.distance, -0.03, 'AbsTol', 1e-12);
            % a part no load reaches is no reason to leave the others open
            free = gbd.calc.shared.limitCheck('x', {'S', 'S'}, Inf, 1, '–', 'min', {'n', 'n'}, true);
            free = gbd.audit.result('calc.a', struct('k', 2, 'label_tr', 'b', 'label_en', 'b'), '', free);
            tc.verifyEqual(free.state, 'nothing');
            r = judge([check('calc.a', 'x', 1, 'pass', 1.5, 1), free]);
            tc.verifyEqual({r.state, r.judged}, {'pass', 1});
            r = judge(free);
            tc.verifyEqual({r.state, r.cause}, {'info', 'part'});
        end

        function testCompanyLimitWithoutAValue(tc)
            % without a limit the value is shown and not judged; with one it is judged, and an own
            % limit takes the place of that of the page
            res = cachedRun(studyRegistry());
            A = study();
            r = A.rows(strcmp({A.rows.id}, 'overhaul'));
            tc.verifyEqual({r.state, r.cause, r.limit}, {'info', 'company', NaN});
            tc.verifyGreaterThan(r.value, 0);
            tc.verifyNotEmpty(r.reason_tr);
            slope = A.rows(strcmp({A.rows.id}, 'shaft_slope'));
            tc.verifyEqual(slope.state, 'info');
            tc.verifyGreaterThan(slope.value, 0);
            pitting = A.rows(strcmp({A.rows.id}, 'pitting')).value;
            for x = {r.value * 1.01, r.value * 0.99; 'fail', 'pass'}
                own = struct('overhaul', struct('value', x{1}, 'source', ''), ...
                    'pitting', struct('value', pitting * x{1} / r.value, 'source', 'x'));
                B = gbd.audit.run(res, struct('limits', own, 'only', {{'overhaul', 'pitting'}}));
                tc.verifyEqual({B.rows.state}, {x{2}, x{2}});
                tc.verifyEqual([B.rows.margin], [1 1] * (r.value / x{1} - 1), 'AbsTol', 1e-9);
                tc.verifyEqual(B.rows(strcmp({B.rows.id}, 'overhaul')).limit, x{1});
                % judged again from what was calculated, the same without calculating anything
                C = gbd.audit.judge(A, own);
                hit = ismember({C.rows.id}, {'overhaul', 'pitting'});
                tc.verifyTrue(isequaln(C.rows(hit), B.rows));
                tc.verifyTrue(isequaln(C.rows(~hit), A.rows(~hit)));
                tc.verifyEqual(C.counts.info, A.counts.info - 1);
                tc.verifyFalse(strcmp(x{2}, 'fail') && C.ok);
            end
            tc.verifyTrue(isequaln(gbd.audit.judge(C, struct()), A), 'and back');
        end

        function testBorrowedTurbineIsNotJudged(tc)
            % the turbine of the T700 in another engine: the values are there, no verdict
            res = libraryRun('t56_a1');
            A = gbd.audit.run(res, struct('only', {{'torsion_modes', 'sudden_stop', 'torque_step'}}));
            in = gbd.calc.torsion.designSets(res).values;
            tc.assumeEqual(in.torsion_engine, 'borrowed');
            for r = A.rows
                tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'}, r.id);
                tc.verifyTrue(isfinite(r.value), r.id);
                tc.verifySubstring(r.reason_en, 'T700');
            end
        end

        function testEstimateNeverJudges(tc)
            % the slopes of another design give a number, and no verdict however bad it is
            res = cachedRun(studyRegistry());
            P = gbd.arch.parts(res);
            s = struct('name_tr', 'a', 'name_en', 'a', 'a', 'prop', 'b', 'mid', 'theta', 0, 'width', 10);
            for theta = [0 0.02]
                s.theta = theta;
                A = gbd.audit.run(res, struct('slopes', s, 'only', {{'teeth_tilted'}}));
                r = A.rows;
                tc.verifyEqual({r.state, r.cause, r.failed}, {'not_evaluated', 'estimate', 0});
                tc.verifySubstring(r.reason_en, 'estimate');
                tc.verifyEqual(A.slopes, s);
                if theta == 0
                    m = P.meshes(endsWith({P.meshes.key}, '_sp'));
                    want = min([m.ref.r.S_H / m.SH_min, m.ref.r.S_F1 / m.SF_min, m.ref.r.S_F2 / m.SF_min]);
                    tc.verifyEqual(r.value, want, 'RelTol', 1e-12);
                else
                    tc.verifyLessThan(r.value, 0.5);
                end
            end
        end

        function testStopsWhenAskedAndAtTheFirstFailure(tc)
            res = cachedRun(studyRegistry());
            seen = {};
            A = gbd.audit.run(res, struct('Progress', @(p) note(p)));
            tc.verifyFalse(A.complete);
            tc.verifyEqual(numel(seen), 3);
            tc.verifyEqual(A.rows(strcmp({A.rows.id}, 'pitting')).state, 'pass', 'what is there stays');
            late = A.rows(strcmp({A.rows.id}, 'bolts'));
            tc.verifyEqual({late.state, late.cause}, {'not_evaluated', 'stopped'});
            % the first blocking failure ends the check when that is asked for
            own = struct('root_endless', struct('value', 99, 'source', ''));
            A = gbd.audit.run(res, struct('limits', own, 'stop', true));
            tc.verifyFalse(A.ok);
            tc.verifyTrue(any(strcmp({A.used.state}, 'stopped')));
            tc.verifyError(@() gbd.audit.run(res, struct('nothing', 1)), 'gbd:audit:opt');
            tc.verifyError(@() gbd.audit.run([]), 'gbd:audit:noDesign');

            function stop = note(p)
                seen{end + 1} = p.title_en;
                stop = numel(seen) == 3;
            end
        end

        function testTheQuickComparisonLeavesTheHeatOut(tc)
            % without the temperatures the check finishes sooner and the bearings live longer
            res = designCase('M1');
            only = {{'bearing_life'}};
            t = tic;
            cold = gbd.audit.run(res, struct('only', only, 'heat', false));
            quick = toc(t);
            t = tic;
            hot = gbd.audit.run(res, struct('only', only));
            tc.verifyGreaterThanOrEqual(cold.rows.value, hot.rows.value);
            tc.log(1, sprintf('without the temperatures %.1f s, with them %.1f s', quick, toc(t)));
        end

        function testLoadMargin(tc)
            % the torque times the margin puts the first tooth criterion on its limit
            res = cachedRun(studyRegistry());
            A = study();
            tc.verifyGreaterThan(A.load_margin, 1);
            r = A.rows(strcmp({A.rows.id}, A.load_margin_id));
            power = 1 + any(strcmp(r.id, {'pitting', 'flank_static'}));
            tc.verifyEqual((r.value / r.limit)^power, A.load_margin, 'RelTol', 1e-12);
            in = gbd.calc.defaults(gbd.calc.planetary.spec());
            s = gbd.calc.planetary.designSets(res);
            for f = reshape(fieldnames(s.values), 1, [])
                in.(f{1}) = s.values.(f{1});
            end
            in.Ts_Nm = in.Ts_Nm * A.load_margin;
            c = gbd.calc.planetary.compute(in).checks;
            c = c(startsWith({c.id}, {'S_H', 'S_F'}));
            tc.verifyGreaterThan(min([c.value] ./ [c.limit]), 1 - 1e-3);
        end

        function testFastTierBudget(tc)
            % 12 designs over the masses of the search: a candidate takes 1.5 s on average
            HOME_SECONDS = 0.367;                           % referenceSeconds() there, 23 December 2026
            res = cachedRun(studyRegistry());
            D = res.R.designs;
            [~, order] = sort(arrayfun(@(L) L.key.mass, D));
            pick = order(round(linspace(1, numel(D), 24)));
            seconds = zeros(2, 12);
            for j = 1:24                                    % the whole check and to the first failure in turn
                res.R.best = D(pick(j));
                A = gbd.audit.run(res, struct('stop', mod(j, 2) == 0));
                tc.verifyFalse(any(strcmp({A.used.state}, 'error')), sprintf('design %d', j));
                seconds(j) = A.seconds;
            end
            fprintf('fast check of 12 designs: %s s, mean %.2f; to the first failure: mean %.2f\n', ...
                mat2str(round(seconds(1, :), 2)), mean(seconds(1, 2:end)), mean(seconds(2, 2:end)));
            % the budget of 1.5 s, twice that on a loaded machine: 3 s on the computer the app is
            % made on, on another machine as many times that as a fixed calculation takes there
            here = referenceSeconds();
            limit = 3 * here / HOME_SECONDS;
            fprintf('fixed calculation %.3f s (%.3f s at home): limit %.2f s\n', here, HOME_SECONDS, limit);
            tc.verifyLessThan(mean(seconds(1, 2:end)), limit);
        end

        function testAllLibraryEngines(tc)
            for e = {'study_t700', 'pt6a_1971', 't56_a1', 'ct7_9'}
                res = libraryRun(e{1});
                if ~res.ok
                    fprintf('%s: no design\n', e{1});
                    continue
                end
                A = gbd.audit.run(res);
                wholeRows(tc, A);
                tc.verifyEmpty(A.unused, [e{1} ' ' strjoin(A.unused, ', ')]);
                bad = A.used(strcmp({A.used.state}, 'error'));
                tc.verifyEmpty(bad, [e{1} ' ' strjoin({bad.id}, ', ')]);
            end
        end

        function testAccessoryGearboxIsJudgedAsDrawn(tc)
            % Its strength, and what the part plan finds on it and on its joint to the reducer.
            res = agbDesign('M2');
            opt = struct('tier', 'final', 'only', {{'accessory_strength'}});
            A = gbd.audit.run(res, opt);
            tc.verifyNotEqual(A.rows.state, 'not_evaluated', A.rows.reason_en);
            c = A.checks.checks;
            drawn = c(startsWith({c.id}, 'agb_'));
            tc.verifyTrue(all(ismember({'agb_mount_weak', 'agb_mount_none', 'agb_spline_short', 'agb_thin_rim'}, {drawn.id})));
            tc.verifyEmpty(A.unused, strjoin(A.unused, ', '));
            % without such a gearbox nothing is judged
            A = gbd.audit.run(rmfield(res, 'agb'), opt);
            tc.verifyEqual(A.rows.state, 'not_evaluated');
        end

        function testDetailedCheckOfTheStudy(tc)
            % the finite elements and the temperatures: every row that can be judged is, the
            % slopes of the housing come out, and their estimate for the same design agrees
            res = cachedRun(studyRegistry());
            A = gbd.audit.run(res, struct('tier', 'final'));
            wholeRows(tc, A);
            tc.verifyTrue(A.complete);
            tc.verifyEmpty(A.unused, strjoin(A.unused, ', '));
            tc.verifyFalse(any(strcmp({A.rows.cause}, 'later')));
            row = @(id) A.rows(strcmp({A.rows.id}, id));
            r = row('housing_ultimate');
            tc.verifyTrue(isfinite(r.value));
            y = row('housing_yield');
            tc.verifyEqual(r.value / y.value, 310 / 240 / 1.5, 'RelTol', 0.02);
            r = row('mesh_frequencies');                    % shown, never judged
            tc.verifyTrue(isfinite(r.value) && any(strcmp(r.cause, {'company', 'data'})));
            tc.assertNotEmpty(A.slopes);
            tc.verifyEqual(numel(A.K), numel(A.slopes));
            tc.verifyTrue(all([A.K.K] >= [A.K.assumed]));
            B = gbd.audit.run(res, struct('slopes', A.slopes, 'only', {{'teeth_tilted'}}));
            tc.verifyEqual(B.rows.value, row('teeth_tilted').value, 'RelTol', 1e-6);
        end
    end
end

% ---------------------------------------------------------------- helpers

function varargout = broken(~) %#ok<STOUT>
error('test:stop', 'the planets broke');
end

function A = study()
% The fast check of the study, calculated once.
persistent kept
if isempty(kept)
    kept = gbd.audit.run(cachedRun(studyRegistry()));
end
A = kept;
end

function res = libraryRun(engine)
res = cachedRun(gbd.accept.inputsOf(engine));
end

function wholeRows(tc, A)
% Every row says what became of it: a state of the list, a reason in both languages unless it
% passed, numbers for what was judged.
for r = A.rows
    tc.verifyTrue(any(strcmp(r.state, {'pass', 'cured', 'fail', 'not_evaluated', 'info'})), r.id);
    if ~strcmp(r.state, 'pass')
        tc.verifyNotEmpty(strtrim(r.reason_tr), [r.id ' reason']);
        tc.verifyNotEmpty(strtrim(r.reason_en), [r.id ' reason']);
    end
    judged = any(strcmp(r.state, {'pass', 'cured', 'fail'}));
    tc.verifyEqual(isempty(r.cause), judged, [r.id ' cause']);
    if judged
        tc.verifyGreaterThan(r.judged, 0, r.id);
        tc.verifyEqual(r.failed > 0, strcmp(r.state, 'fail'), r.id);
        tc.verifyFalse(r.margin < -1e-12 && strcmp(r.state, 'pass'), r.id);
        tc.verifyFalse(r.margin > 1e-12 && strcmp(r.state, 'fail'), r.id);
    end
end
end

function e = entryAt(id)
T = gbd.tools.catalog();
e = T(strcmp({T.id}, id));
end

function c = pageChecks(res, e)
% The checks of a page over every input set it takes from the design.
S = e.calc();
c = gbd.calc.check();
sets = S.fromDesign(res);
if strcmp(e.id, 'calc.fits')
    sets = sets(1:numel(gbd.arch.parts(res).bearings));     % the seats of planets are trials
end
for s = reshape(sets, 1, [])
    in = gbd.calc.defaults(S);
    for f = reshape(intersect(fieldnames(s.values), fieldnames(in)), 1, [])
        in.(f{1}) = s.values.(f{1});
    end
    c = [c, reshape(e.compute(in).checks, 1, [])]; %#ok<AGROW>
end
end

function m = reserve(c)
% How far a check is inside its limit, as a share of it; Inf where that says nothing.
m = Inf;
if any(strcmp(c.state, {'pass', 'finding'})) && isfinite(c.value) && isfinite(c.limit) && c.limit ~= 0
    m = abs(c.value / c.limit - 1) * (2 * strcmp(c.state, 'pass') - 1);
end
end

function tf = same(a, b)
tf = isnumeric(a) && isscalar(a) && (isequaln(a, b) || abs(a - b) <= 1e-12 * max(1, abs(b)));
end

function k = criterion(from, needs)
% A criterion for the tests, with the checks from and needs.
k = gbd.audit.criteria();
k = k(strcmp({k.id}, 'pitting'));
[k.from, k.needs, k.optional] = deal(from, needs, {});
end

function x = check(tool, id, set, state, value, limit)
c = gbd.calc.check(id, {'ad', 'name'}, state, value, limit, '–', {'neden yok', 'why not'});
x = gbd.audit.result(tool, struct('k', set, 'label_tr', 'parça', 'label_en', 'part'), '', c);
end

function t = tool(id, state)
t = struct('id', id, 'title_tr', 'sayfa', 'title_en', 'page', 'state', state, 'reason_tr', 'hata', 'reason_en', 'error');
end
