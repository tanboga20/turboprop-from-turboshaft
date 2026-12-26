classdef InputChangeTest < matlab.unittest.TestCase
    % A design after one changed input is that of a fresh start, bit for bit. A run calculates again only what reads
    % the changed input (gbd.calc.shared.Reads, gbd.calc.shared.remember). The design is made in a session that
    % knows the one before the change, and once more in a session that knows nothing and writes nothing down.
    % The search for a goal ends by counted work, not by the clock (gbd.goal.work), so its design is compared too.
    %
    % Every run of the tests: what the steps read is asked for every input. The inputs that no search reads are changed
    % all at once, so that one fresh start answers for all of them. Twelve more are changed one by one, at least one
    % of each kind.
    % Before a release: every input one by one, more than two hours for one computer. For this set the
    % environment variable GBD_ALL_INPUTS to 1:
    %     setenv('GBD_ALL_INPUTS', '1'); runtests('InputChangeTest')
    % Without it these tests are filtered (tests/needs.csv).

    properties (TestParameter)
        engine = {'pt6a_1971', 'study_t700'}
        part = num2cell(1:9)        % the inputs of the PT6A, dealt to nine tests
    end

    methods (Test)
        function testEveryInputIsReadOrMakesNoDifference(tc, engine)
            % An input that a search reads makes it search again (ReadsTest shows the rule). One that no search reads
            % must not change what the searches found: then a step used it without writing it down.
            defs = given();
            [base, T] = first(tc, engine);
            S = gbd.accept.inputsOf(engine).toStruct();
            read = unique([T(isSearch({T.kind})).read]);
            tc.assertGreaterThan(numel(intersect({defs.id}, read)), 40);
            of = repmat({'not read'}, 1, numel(defs));
            for k = 1:numel(defs)
                reg = changed(engine, defs(k));
                now = reg.toStruct();
                f = fieldnames(now);
                other = f(cellfun(@(x) ~isequaln(now.(x), S.(x)), f));      % the input and what follows from it
                tc.verifyTrue(ismember(defs(k).id, other), [defs(k).id ' was not changed']);
                if ~isempty(reg.conflicts())
                    of{k} = 'refused';
                elseif any(ismember(other, read))
                    of{k} = 'read';
                elseif strcmp(defs(k).id, 'architecture')
                    of{k} = 'which steps run';
                elseif startsWith(defs(k).id, 'goal_')
                    of{k} = 'goal';
                end
            end
            for x = unique(of)
                log(tc, 1, sprintf('@@ %s, %s: %s', engine, x{1}, strjoin({defs(strcmp(of, x{1})).id}, ' ')));
            end
            tc.assertGreaterThan(nnz(strcmp(of, 'not read')), 5);
            sets = [{defs(strcmp(of, 'not read'))}, num2cell(defs(ismember(of, {'refused', 'which steps run'})))];
            if strcmp(engine, 'pt6a_1971')
                % No design keeps these two limits at these values. They are among the inputs changed one by one.
                goal = strcmp(of, 'goal') & ~ismember({defs.id}, {'goal_dry_min', 'goal_life_min_h'});
                sets{end + 1} = defs(goal);
            end
            [kinds, ok] = sameAsFresh(tc, engine, sets, base, {T.kind});
            tc.verifyTrue(ok(1), 'the inputs no search reads give no design together');
            % They can let one more architecture in (axis_layout). Then only that one is searched.
            tc.verifyNotEqual(kinds{1}, 'search', 'nothing was kept');
            if strcmp(engine, 'pt6a_1971')
                tc.verifyEqual(kinds{end}, 'check');        % the goals: another design is checked, nothing searched
            end
        end

        function testInputsOfEachKind(tc)
            % What a run calculates again after the change, and the design of a fresh start. The session keeps the
            % last eight results of a step. So the inputs that need no search come first: then it still knows base.
            % A change that needs only the check again is in the test above (the goals of the PT6A).
            defs = given();
            of = {'goal_w_margin', 'nothing'; 'dT_hot_C', 'nothing'; 'goal_w_quiet', 'nothing'; ...
                'SH_min', 'search'; 'gear_steel', 'search'; 'n_prop_rpm', 'search'; 'P_MC_kW', 'search'; ...
                'T_oil_in_C', 'search'; 'planet_counts', 'search'; 'mat_shaft', 'search'; ...
                'M_shaft_Nm', 'no design'; 'face_width_ratio', 'no design'};
            [~, at] = ismember(of(:, 1)', {defs.id});
            [base, T] = first(tc, 'pt6a_1971');
            kinds = sameAsFresh(tc, 'pt6a_1971', num2cell(defs(at)), base, {T.kind});
            tc.verifyEqual([of(:, 1), kinds'], of);
        end

        function testEveryInput(tc, part)
            assumeAll(tc);
            defs = given();
            tc.assertGreaterThan(numel(defs), 80);
            [base, T] = first(tc, 'pt6a_1971');
            sameAsFresh(tc, 'pt6a_1971', num2cell(defs(part:9:end)), base, {T.kind});
        end

        function testInputsOfRollerBearings(tc)
            % The planets of the PT6A run on plain bearings. Those of the T700 do not.
            assumeAll(tc);
            defs = given();
            ids = {'planet_play_um', 'brg_class', 'cleanliness', 'V_cruise_kmh'};
            [base, T] = first(tc, 'study_t700');
            sameAsFresh(tc, 'study_t700', num2cell(defs(ismember({defs.id}, ids))), base, {T.kind});
        end

        function testWhatAChangeTakes(tc)
            % Four inputs the search over the teeth does not read, changed one after the other on the T700. The old
            % rule asks whether all inputs are the same. Each rule starts anew and calculates the design first, so
            % that both have their functions loaded when the time is taken.
            assumeAll(tc);
            done = onCleanup(@() gbd.calc.shared.recording(true));
            defs = given();
            ids = {'dT_hot_C', 'prop_config', 'goal_w_margin', 'goal_w_quiet'};
            [r, seconds] = deal(cell(numel(ids), 2), nan(numel(ids), 2));
            for way = 1:2
                forget(way == 2);
                base = gbd.size.run(gbd.accept.inputsOf('study_t700'));
                tc.assertTrue(base.ok, base.message_en);
                gbd.calc.shared.remember();
                for k = 1:numel(ids)
                    reg = changed('study_t700', defs(strcmp({defs.id}, ids{k})));
                    t = tic;
                    r{k, way} = rmfield(gbd.size.run(reg), 'catalog');
                    seconds(k, way) = toc(t);
                    T = gbd.calc.shared.remember();
                    C = T(startsWith({T.kind}, 'candidate'));
                    log(tc, 1, sprintf('@@ study_t700 %s, rule %d: %.1f s, candidates known %d, made %d', ids{k}, ...
                        way, seconds(k, way), sum([C.known]), sum([C.made])));
                    tc.assertTrue(r{k, way}.ok, [ids{k} ': ' r{k, way}.message_en]);     % a conflict takes no time
                    if way == 2
                        tc.verifyGreaterThan(sum([C.known]), 0, ids{k});
                    end
                end
            end
            for k = 1:numel(ids)
                d = differences(r{k, 1}, r{k, 2}, {'seconds'});
                tc.verifyEmpty(d, sprintf('%s: %s', ids{k}, strjoin(d, newline)));
            end
            log(tc, 1, sprintf('@@ study_t700: %d changes, all inputs %.0f s, read inputs %.0f s', numel(ids), sum(seconds, 1)));
        end
    end
end

function assumeAll(tc)
% The tests of every input one by one, before a release.
tc.assumeEqual(getenv('GBD_ALL_INPUTS'), '1', 'every input one by one only with GBD_ALL_INPUTS = 1');
end

function defs = given()
% The inputs somebody can give.
defs = gbd.params.definitions();
defs = defs(~strcmp({defs.kind}, 'derived'));
end

function [base, T] = first(tc, engine)
% The design before the change, in a session that knew nothing, and what its steps read.
forget(true);
base = gbd.size.run(gbd.accept.inputsOf(engine));
tc.assertTrue(base.ok, base.message_en);
T = gbd.calc.shared.remember();
show(tc, 'first', T);
end

function [kinds, ok] = sameAsFresh(tc, engine, sets, base, steps)
% Both ways for each cell of sets, inputs that are changed at once. As somebody types them: every change starts from
% the inputs of the engine, and the session knows base, whose steps are steps. kinds says what each run
% calculated again, ok whether it gave a design.
done = onCleanup(@() gbd.calc.shared.recording(true));
n = numel(sets);
[new, kinds, seconds, ok] = deal(cell(1, n), cell(1, n), nan(n, 2), false(1, n));
names = cellfun(@(d) strjoin({d.id}, ' '), sets, 'UniformOutput', false);
gbd.calc.shared.remember();
for k = 1:n
    t = tic;
    new{k} = gbd.size.run(changed(engine, sets{k}));
    seconds(k, 1) = toc(t);
    T = gbd.calc.shared.remember();
    ok(k) = new{k}.ok;
    kinds{k} = kindOf(T, ok(k), steps);
    show(tc, names{k}, T);
end
for k = 1:n
    forget(false);
    [reg, x] = changed(engine, sets{k});
    t = tic;
    fresh = gbd.size.run(reg);
    seconds(k, 2) = toc(t);
    d = differences(rmfield(new{k}, 'catalog'), rmfield(fresh, 'catalog'), {'seconds'});
    tc.verifyEmpty(d, sprintf('%s: %s', names{k}, strjoin(d, '\n')));
    log(tc, 1, sprintf('@@ %s = %s: %.1f s, fresh %.1f s, ok %d, again %s, %s %.3f kg (before %.3f)', names{k}, x, ...
        seconds(k, :), fresh.ok, kinds{k}, fresh.arch, massOf(fresh), massOf(base)));
    new{k} = [];
end
log(tc, 1, sprintf('@@ %s: %d changes, %.0f s, fresh %.0f s', engine, n, sum(seconds, 1)));
end

function s = kindOf(T, ok, steps)
% What a run calculated again of the steps of the run before: the search, or the check of the finished design at its
% temperatures, or nothing of these. Or it searched an architecture the run before did not have.
made = {T([T.made] > 0).kind};
if ~ok
    s = 'no design';
elseif any(isSearch(intersect(made, steps)))
    s = 'search';
elseif any(isSearch(made))
    s = 'another architecture';
elseif any(strcmp(made, 'with_running'))
    s = 'check';
else
    s = 'nothing';
end
end

function tf = isSearch(kinds)
% The steps that look for teeth, widths and shafts.
tf = startsWith(kinds, {'search_', 'widths_', 'proof_'});
end

function forget(record)
% As a new session: nothing is known.
clear functions %#ok<CLFUNC>
gbd.calc.shared.recording(record);
end

function show(tc, id, T)
% What was found, what was calculated and what was read, for the log of the test.
for t = T([T.seconds] > 0.5 | startsWith({T.kind}, {'candidate', 'widths', 'with_'}))
    log(tc, 1, sprintf('@@   %s %s: known %d, made %d, %.1f s', id, t.kind, t.known, t.made, t.seconds));
    if strcmp(id, 'first')
        log(tc, 1, ['@@     read: ' strjoin(t.read, ' ')]);
    end
end
end

function kg = massOf(res)
kg = NaN;
if res.ok
    kg = gbd.arch.massOf(res.R.best);
end
end

function [reg, said] = changed(engine, defs)
% The inputs of the engine with another value of each input of defs, and these values as a text.
reg = gbd.accept.inputsOf(engine);
S = reg.toStruct();
said = cell(1, numel(defs));
for k = 1:numel(defs)
    x = otherValue(defs(k), S.(defs(k).id));
    reg.set(defs(k).id, x);
    said{k} = strtrim(evalc('disp(x)'));
end
said = strjoin(said, ', ');
end

function x = otherValue(d, x)
% Another value of the input d than x.
if strcmp(d.type, 'choice')
    k = find(strcmp(d.choices, x), 1);
    x = d.choices{mod(k, numel(d.choices)) + 1};
elseif strcmp(d.id, 'planet_counts')
    x = x(1:end - 1);
elseif isempty(x) || all(isnan(x))
    x = d.lo + 0.3 * (d.hi - d.lo);
    if d.vector
        x = [x 0.9 * x];
    end
elseif isequal(x, round(x)) && all(abs(x) < 10) && ~d.vector
    x = x + 1;                              % a number of blades is whole
    if x > d.hi
        x = x - 2;
    end
else
    x = 0.98 * x;
end
end
