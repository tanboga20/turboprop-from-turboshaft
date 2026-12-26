classdef WidthSearchTest < matlab.unittest.TestCase
%WIDTHSEARCHTEST The ordinary run searches the face width ratio too, unless the user fixes it.
%   The independent witness is the search with one ratio, which every pinned number of the
%   T700 example rests on: run for each ratio of the row, its lightest design is that of the
%   search over all of them for an arrangement of one stage, and never lighter for one of two
%   stages, whose stages may differ. Nothing else of the run changes: the same checks, the
%   same trace, one design shown.

    properties (TestParameter)
        single = {'M0', 'M4'}
        double = {'M1', 'M2', 'M3'}
        % the engines whose search takes a minute with the mission only
        engine = struct('study_t700', {{'study_t700', 'mission'}}, 'study_t700_continuous', {{'study_t700', 'continuous'}}, ...
            'pt6a_1971', {{'pt6a_1971', 'mission'}}, 'pt6a_1971_continuous', {{'pt6a_1971', 'continuous'}}, ...
            't56_a1', {{'t56_a1', 'mission'}}, 'ct7_9', {{'ct7_9', 'mission'}})
        duty = {'mission', 'continuous'}    % the gears' lives over the mission, or at the full torque
        code = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        function testAsTheBestOfAllFixedRatios(tc, single, duty)
            % one stage: every ratio fixed in turn, and the lightest of the seven runs
            res = runOf(caseOf(single, NaN, duty));
            tc.assertTrue(res.ok, res.message_en);
            least = Inf;
            for psi = gbd.arch.stage.widths()
                least = min(least, leastWith(single, res.params, psi));
            end
            tc.verifyEqual(lightestOf(res), least, 'RelTol', 1e-9);
        end

        function testNeverHeavierThanAFixedRatio(tc, double, duty)
            % two stages: no ratio held in both stages gives a lighter design
            res = runOf(caseOf(double, NaN, duty));
            tc.assertTrue(res.ok, res.message_en);
            for psi = [0.6 0.7 0.8 1.0]
                tc.verifyLessThanOrEqual(lightestOf(res), leastWith(double, res.params, psi) * (1 + 1e-9), num2str(psi));
            end
        end

        function testEnginesNeverHeavierThanAFixedRatio(tc, engine)
            % the automatic run of each engine: no run with one ratio held in every stage shows a
            % lighter design, nor has it one in an arrangement that has none with every ratio. The
            % drawn masses are compared, as the page shows them: the search orders the designs by
            % their lightest shafts, so that before these are sized one with a held ratio may be the
            % lighter one of the list. Designs it did not need to build may weigh 0.1 % less than
            % their estimate says
            [engine, duty] = engine{:};
            S = gbd.accept.inputsOf(engine).toStruct();
            S = withDuty(S, duty);
            S.face_width_ratio = NaN;
            res = runOf(S);
            tc.assertTrue(res.ok, res.message_en);
            best = gbd.arch.massOf(res.R.best);
            fprintf('WidthSearchTest: %s, %s: %s %.3f kg\n', engine, duty, res.arch, best);
            has = @(r) {r.candidates(strcmp({r.candidates.status}, 'ranked')).code};
            for psi = [0.6 0.8 1.0]
                S.face_width_ratio = psi;
                one = gbd.run(S);
                if one.ok
                    fprintf('WidthSearchTest: %s, %s, %g held: %s %.3f kg\n', engine, duty, psi, one.arch, gbd.arch.massOf(one.R.best));
                    tc.verifyLessThanOrEqual(best, gbd.arch.massOf(one.R.best) * (1 + 1e-3), num2str(psi));
                    tc.verifyEmpty(setdiff(has(one), has(res)), num2str(psi));
                end
            end
        end

        function testSameAsTheSearchForTheGoal(tc, code)
            % the search for the least mass sizes the shafts of every design it compares, the run only
            % those of the nearest: it finds the design of the run or a lighter one, and what it proves
            % the run is not below
            res = runOf(caseOf(code, NaN));
            tc.assertTrue(res.ok, res.message_en);
            q = gbd.goal.spec(struct(), 'goal', 'mass');
            F = gbd.goal.search(res, q, struct('steps', [], 'others', false, 'budget', 40));
            run_ = F.reference.mass;
            fprintf('WidthSearchTest: %s, the run %.3f kg, the search for the mass %.3f kg, not below %.3f kg, proven %d\n', ...
                code, run_, F.designs(1).mass, F.bound_left, F.proven);
            tc.verifyLessThanOrEqual(F.designs(1).mass, run_ * (1 + 1e-9));
            tc.verifyGreaterThanOrEqual(run_, F.bound_left * (1 - 1e-9));
            tc.verifyGreaterThan(F.designs(1).mass, 0.99 * run_);
            if any(strcmp(code, {'M0', 'M4'}))
                tc.verifyTrue(F.proven);        % one stage: few enough designs
            end
            % the reference of every other goal is the design of the run, without a second search
            low = gbd.goal.lightest(res);
            tc.verifyEqual(low.r.R.best, res.R.best);
        end

        function testTheRunIsThatOfItsDesign(tc, code)
            % the design of the search, built again from its choice, and its trace
            res = runOf(caseOf(code, NaN));
            tc.assertTrue(res.ok, res.message_en);
            again = gbd.run(res.params, 'Choice', gbd.arch.choice(res, res.R.best, 'mass'));
            tc.assertTrue(again.ok, again.message_en);
            tc.verifyEqual(again.R.best.mass, res.R.best.mass, 'RelTol', 1e-12);
            tc.verifyEqual(again.R.best.key, res.R.best.key);
            tc.verifyEmpty(res.choice);
            tc.verifyTrue(all([res.R.best.stage.psi] >= 0.4 & [res.R.best.stage.psi] <= 1));
            for e = reshape(res.trace, 1, [])
                tc.verifyTrue(all([e.checks.pass]), e.id);
            end
            e = res.trace(strcmp({res.trace.id}, 'select'));
            tc.verifyEqual(e.title_tr, gbd.ui.str('width_select_title', 'tr'));
            % this step has the mass before the sizing of the shafts, the step of the sizes both
            size_ = res.trace(strcmp({res.trace.id}, 'layout.sizes'));
            compared = e.outputs.value{strcmp(e.outputs.name, 'm_total')};
            of = @(name) [size_.inputs.value{strcmp(size_.inputs.name, name)}];
            if any(strcmp(code, {'M1', 'M2', 'M4'}))    % compared with the final propeller shaft
                tc.verifyEqual(of('m_total,1'), compared);
                tc.verifyNotEqual(of('m_total,0'), compared);
            else
                tc.verifyEmpty(of('m_total,1'));
                tc.verifyEqual(of('m_total,0'), compared);
            end
            tc.verifyEqual(size_.outputs.value{strcmp(size_.outputs.name, 'm_total')}, res.R.best.mass.total);
            % the design chosen from it shows the same numbers in both steps
            for id = {'select', 'layout.sizes'}
                [a, b] = deal(res.trace(strcmp({res.trace.id}, id{1})), again.trace(strcmp({again.trace.id}, id{1})));
                name = {'m_total', 'm_total,0', 'm_total,1', 'Δm'};
                rows = @(t) [t.value{ismember(t.name, name)}];
                tc.verifyEqual([rows(a.outputs), rows(a.inputs)], [rows(b.outputs), rows(b.inputs)], 'RelTol', 1e-12, id{1});
            end
            tc.verifyEqual(e.inputs.value{strcmp(e.inputs.name, 'n_designs')}, numel(res.R.designs));
            % the lightest of each planet count stands in the entry, the shown one among them
            m = cellfun(@(L) massOf(L), res.R.best_N);
            tc.verifyEqual(min(m), gbd.arch.massOf(res.R.best));
            tc.verifyEqual(numel(res.R.designs), sum(res.R.n_designs));
            tc.verifyTrue(all(res.R.n_pruned >= 0 & res.R.n_pruned <= res.R.n_sets));
        end

        function testFixedRatioIsTheOldSearch(tc)
            % the T700 example with 0.8 given in the inputs: the numbers of the study
            res = gbd.run(caseOf('M1', 0.8));
            tc.verifyEqual([sum(res.R.n_sets), numel(res.R.designs)], [studyPins().sets, studyPins().designs]);
            tc.verifyEqual(gbd.arch.massOf(res.R.best), studyPins().drawn, 'AbsTol', 1e-6);
            % the example itself leaves the ratio to the search and gives a lighter design
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'study_t700');
            tc.verifyTrue(isnan(reg.value('face_width_ratio')));
            own = gbd.run(reg);
            tc.assertTrue(own.ok, own.message_en);
            tc.verifyEqual(gbd.arch.massOf(own.R.best), studyPins().free, 'AbsTol', 1e-6);
            tc.verifyLessThan(studyPins().free, studyPins().drawn);
        end

        function testSourceSaysWhoGaveTheRatio(tc)
            e = @(res, id) res.trace(strcmp({res.trace.id}, id));
            source = @(e) e.inputs.source(startsWith(e.inputs.name, 'ψ'));
            res = gbd.run(caseOf('M1', 0.8));
            tc.verifyTrue(all(startsWith(source(e(res, 'stage1')), 'genel: psi')));     % a choice of the app
            res = gbd.run(caseOf('M1', 0.7));
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(unique(source(e(res, 'stage1'))), {'parametre: face_width_ratio'});
            tc.verifyEqual(unique(source(e(res, 'stage2'))), {'parametre: face_width_ratio'});
            tc.verifyEqual([gbd.arch.choice(res, res.R.best, 'mass').stage.psi], [0.7 0.7]);
            res = runOf(caseOf('M1', NaN));
            tc.verifyEqual(unique(source(e(res, 'stage1'))), {gbd.ui.str('label_selected', 'tr')});
        end

        function testSaysHowFarItIs(tc)
            % the candidates are named as before, and words from within the search come between
            % them; an error raised there (a closed window) stops the run as an unexpected
            % error does, and the arrangement has no result
            S = caseOf('M1', NaN);
            S.P_MC_kW = S.P_MC_kW * 0.999;      % what the search found for equal inputs is kept
            res = gbd.run(S, 'Progress', @stop);
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.message, 'Beklenmeyen hata: closed');
            tc.verifyEqual(res.message_en, 'Unexpected error: closed');
            c = res.candidates(strcmp({res.candidates.code}, 'M1'));
            tc.verifyEqual(c.status, 'not_run');
            tc.verifyEmpty(c.R);
            log = cell(0, 3);
            res = gbd.run(S, 'Progress', @note);
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(log(~startsWith(log(:, 1), {'width_', 'weigh_'}), 1), {'M1'});
            for part = {'width_', 'weigh_'}     % the search, then the designs that are weighed with their parts
                inside = log(startsWith(log(:, 1), part{1}), :);
                tc.verifyEqual(unique(inside(:, 1)), {[part{1} 'M1']});
                tc.verifyGreaterThanOrEqual(min(diff([inside{:, 2}])), 0);
            end

            function note(varargin)
                log(end + 1, :) = varargin;
            end
            function stop(code, varargin)
                if startsWith(code, 'width_')
                    error('test:closed', 'closed');
                end
            end
        end

        function testWithoutADesignEveryRatioWasTried(tc)
            % limits no design can keep: the message is that of the run with 0.8, and it says that
            % the other ratios were tried too
            S = caseOf('M4', NaN);
            S.SH_min = 3;
            S.SF_min = 3;
            S.L10_req_h = 100000;
            res = gbd.run(S);
            tc.assertFalse(res.ok);
            for lang = {'tr', 'en'}
                add = sprintf(gbd.ui.str('width_none', lang{1}), gbd.ui.fmt(0.8, lang{1}), gbd.ui.fmt(0.4, lang{1}), ...
                    gbd.ui.fmt(1, lang{1}));
                tc.verifySubstring(res.(gbd.ui.byLang(lang{1}, 'message', 'message_en')), add);
            end
        end

        function testStrictlyTheLightestArrangementIsShown(tc)
            % the automatic run: no band of masses that count as equal
            S = caseOf('auto', NaN);
            res = runOf(S);
            tc.assertTrue(res.ok, res.message_en);
            m = [res.candidates.mass];
            tc.verifyEqual(gbd.arch.massOf(res.R.best), min(m));
            e = res.trace(strcmp({res.trace.id}, 'arch.select'));
            tc.verifyFalse(any(strcmp(e.inputs.name, 'Δm')));
            tc.verifyTrue(any(contains(e.guide_tr.meaning, 'çünkü en hafif tasarım bu düzendedir')));
        end

        function testGoalsKeepAFixedRatio(tc)
            % a ratio the user fixed holds for the search for a goal too
            res = gbd.run(caseOf('M4', 0.7));
            tc.assertTrue(res.ok, res.message_en);
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'efficiency'), struct('budget', 30));
            for d = F.designs
                tc.verifyEqual([d.choice.stage.psi], 0.7);
            end
        end
    end
end

function S = caseOf(arch, psi, duty)
% The case of the T700 example in arrangement arch with the ratio psi (NaN: searched), with
% its mission, or for the duty 'continuous' at the full torque for its whole life.
if strcmp(arch, 'auto')
    S = gbd.lib.studyCase();
    S.architecture = 'auto';
elseif strcmp(arch, 'M1')
    S = gbd.lib.studyCase();
else
    S = designCase(arch).params;
end
S.face_width_ratio = psi;
if nargin > 2
    S = withDuty(S, duty);
end
end

function S = withDuty(S, duty)
% The case S at the full torque for its whole life, or with a mission. An example without a
% published mission takes one made up for this test: a tenth of the time at the full torque.
if strcmp(duty, 'continuous')
    S.mission_mode = 'continuous';
elseif strcmp(S.mission_mode, 'continuous')
    S.mission_mode = 'given';
    [S.mission_t, S.mission_T] = deal([0.1 0.6 0.3], [1 0.8 0.6]);
    [S.mission_F_N, S.mission_V_kmh, S.mission_h_m] = deal(NaN);   % the app bounds the thrust
end
end

function res = runOf(S)
% The run of the inputs S; runs with the same inputs are made once for all tests.
persistent known
if isempty(known)
    known = containers.Map();
end
key = jsonencode(S);
if ~isKey(known, key)
    known(key) = gbd.run(S);
end
res = known(key);
end

function m = leastWith(code, params, psi)
% The lightest design within its limits, by the estimate of the search, that the arrangement code has
% with the ratio psi held in every stage for the inputs params of a run; Inf when there is none.
params.face_width_ratio = psi;
m = Inf;
[R, ok] = gbd.arch.byCode(gbd.arch.catalog(), code).run(params, gbd.trace.Recorder());
if ~ok
    return
end
if ~any(strcmp(code, {'M1', 'M2', 'M4'}))
    m = lightestOf(struct('R', R, 'params', params));
    return
end
% the search over every ratio compares its designs with the final propeller shaft, so these get it too:
% it may be lighter than the one the strength asks for, as its bore is larger
build = str2func(['gbd.arch.' lower(code) '.build']);
if strcmp(code, 'M4')
    built = @(in, L) build(in, L.t, {L.s});
elseif strcmp(code, 'M2')
    built = @(in, L) build(in, struct('t1', L.t1, 't2', L.t2), {L.s1, L.s2});
else
    built = @(in, L) build(in, L.t, {L.s1, L.s2});
end
in = R.in;
if isfield(in, 'sized')                     % the shafts of the selected design
    in = rmfield(in, 'sized');
end
d = gbd.size.propSections(code, params, in, R.designs(1), @(x) R.designs(1));
for L = reshape(R.designs(within(R.designs, params)), 1, [])
    k = gbd.size.withProp(L, in, d);
    if k > 0 && ~isempty(d)
        own = in;
        own.sized.prop = d(k, :);
        L = built(own, L); %#ok<FXSET>
    end
    m = min(m, L.key.mass);
end
end

function m = lightestOf(res)
% The lightest design of a run within its limits, by the estimate of the search.
keys = [res.R.designs(within(res.R.designs, res.params)).key];
m = Inf;
if ~isempty(keys)
    m = min([keys.mass]);
end
end

function ok = within(D, params)
% Which of the designs D keep the limits of speed and offset.
keys = [D.key];
ok = arrayfun(@(k) all(k.v <= k.v_max), keys) & ~([keys.offset] < params.offset_min_mm);
end

function m = massOf(L)
m = Inf;
if ~isempty(L)
    m = gbd.arch.massOf(L);
end
end
