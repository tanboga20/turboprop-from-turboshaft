function [F, place] = search(res, q, opt)
%SEARCH The best designs for a goal under its conditions, with why no other one is better.
%   F = gbd.goal.search(res, q)
%   F = gbd.goal.search(res, q, opt)
%   [F, place] = gbd.goal.search(res, q, opt)
%
%   place is where the best design stands in the space, for a search of the same space: struct with the
%   architecture a, the tooth set k, the variants i of its stages and the value; [] for none.
%   res is the result of an ordinary gbd.run for the inputs: the architectures it searched are
%   searched again. q is what is asked for (gbd.goal.spec). The space is every tooth set of each architecture with every module of
%   the list and every width ratio of gbd.arch.stage.widths in each stage; of the ratio alone
%   that the user fixed (input face_width_ratio).
%   opt has the fields, each optional:
%     budget     how much work the whole search may take, gbd.goal.seconds: the seconds its steps take on
%                a usual computer (gbd.goal.work), counted and not measured. So every computer ends with
%                the same design, a slow one later
%     reference  the lightest design, which the mass allowance and every comparison start from
%                (gbd.goal.lightest); the design of res when it is not given
%     arch       the architectures to search (cellstr), those of res
%     modules, widths   other lists than those above
%     KHb        face load factor of every stage, that of the inputs
%     keep       keep(code, X): which tooth sets of the space X (gbd.arch.m0.space) count
%     steps      the mass steps [% above the lightest design] at which the best is shown too,
%                [10 25 50 Inf]; [] for none
%     others     false leaves out the best design of another arrangement or planet count
%     each       true for the best design of every planet count of every architecture, without
%                a mass allowance, steps, a reference or a limit of time: gbd.goal.everyWidth,
%                the ordinary search over every width. F is then a struct with designs (cell:
%                every design built), at (nx3: architecture, tooth set and whether it is the
%                best of its planet count), stages (cell), left (per architecture the tooth
%                sets that could stand and were not built, being heavier) and counts;
%                Progress gets 'each' and the number of designs built
%     prove      a mass [kg]: the search only looks for a design below it, for the end of an ordinary
%                run (gbd.arch.select.prove). F is then a struct with L, the lightest design found
%                that passes final, as it was built, with its stages ([] without one), proven, left,
%                the least mass a design still in the queue could have, counts and stopped
%     work       how much work that search may take, Inf, counted as that of budget
%     worth      0: with prove or each, the share by which a design has to be lighter than the lightest one
%                found to be looked for. The search then ends as soon as none can be, and proven says that
%     first      true for the space of a run with one width ratio: of every pair of teeth only the
%                smallest module that holds
%     fast, final   checks of a design beyond those of the search: [ok, value, why] =
%                fast(r, value), r the design as a run result (gbd.goal.asResult) and value
%                its measure, less being better; the value they return, with what their
%                remedies cost, must not be better than the one they get. why names what
%                stops it: struct with cause, value and limit
%     kind       what fast and final are, for the count of their work: 'app', 'lasts', 'agb' or ''
%                (gbd.goal.work)
%     quick      cellstr, the causes that fast finds before it has to plan the parts
%     passes     true when the lightest design is known to pass fast and final
%     fault      what the lightest design does not withstand: struct with cause, value and limit, [] for
%                nothing. Its text says so (gbd.goal.explain)
%     open, limits   what the checks leave out and the user's own limits (gbd.goal.quickCheck),
%                for F.open and F.limits
%     skip       cellstr, the goals whose values the designs shown go without, {} for none: the
%                cost of a design takes seconds
%     prod       settings of the production plan the cost is calculated with, as a price list
%                (gbd.prod.settings); [] for the general one
%     Stop       f(), true when the user wants no more: the search then ends as at the end of its
%                work, with the best design found so far, which is the lightest one while
%                there is no other (F.stopped)
%     Progress   f(text id, share): 'open', 'steps', 'others', 'measure'; an error it raises
%                stops the search
%   Best first: every tooth set stands in a queue with the best value any design of it could
%   have. The set at the head is opened into its modules and widths, each with its own bound;
%   the best of these is built (gbd.arch.m1.build, ...). Its shafts are then sized for every
%   condition (gbd.size.candidate), and with them it is weighed, measured and checked. The sizing
%   can make a design lighter than it was built, but not lighter than its bound: that takes the
%   lightest shafts the loads allow (gbd.goal.bound, lean). So a measured and checked design at the
%   head of the queue is the best one: every other set of stages has a bound that is worse, or was
%   built and failed. A search of the run itself (EachWidth) compares the shafts as built.
%   Within the space, the checks and the measures above this is a proof (proven). A search
%   that uses up its work, as one for a goal with a weak bound does (gbd.goal.catalog,
%   bounded), gives the best design found, and bound_left says how good one still in the
%   queue could be at most.
%
%   F has the fields
%     q, goal    what was asked for and the goal (gbd.goal.catalog)
%     designs    1xn struct array: the best design first, then those of the other mass steps,
%                of another arrangement and the lightest one, each only when it differs from
%                those before it (gbd.goal.distinct). Fields: roles (cellstr: 'best', 'step_10',
%                ..., 'step_free', 'other', 'lightest'), is_reference (true for the lightest
%                design itself), arch, choice (for gbd.run), L, in (its inputs), stage,
%                value, mass, M (gbd.goal.measures of every goal that is available), score and
%                parts (gbd.goal.mix of a combined goal), X (why it, and its gains and losses:
%                gbd.goal.explain), proven, dry (how long it runs without oil, at the torque of
%                dry_pct: gbd.goal.dryRun) and stand_in (true for the lightest design that keeps
%                the conditions, shown as the work ended before the goal had a design; it is
%                looked for with half that work again). [] when no design keeps the conditions
%     reference  the lightest design in the same form
%     steps      1xk struct array: pct, value, mass and design (the index in designs, 0 for
%                none) of the best design at each mass step, and proven
%     beyond     what lies beyond the mass allowance: [] when there is no allowance or the
%                steps have none without one, else a struct with better (true when the best
%                design without the allowance is better), its value, mass and proven, design
%                (its index in designs, 0 for none), and text_tr, text_en, which say so with
%                its mass and its gain
%     proven, bound_left   of the best design; bound_left in the unit of the goal
%     log        what was better on paper and is no design: struct array with arch, teeth
%                (gbd.arch.choice), stage, bound, cause, value, limit
%     floor      what no design of the space can be better than: struct with mass [kg], D_max,
%                L_max [mm] and eta_min [%], by which gbd.goal.noDesign says that a condition
%                asks for too much
%     counts     struct: sets, variants (tooth sets times modules and widths that pass),
%                opened, built, sized (with their final shafts), measured, and refused, a struct
%                with the number of designs per cause that could not be built
%                (gbd.arch.select.causes)
%     seconds    the time taken on this computer; the work is in counts
%     stopped    true when the user stopped the search (opt.Stop)
%     open       struct array of the criteria of the full check that the lightest design fails
%                too, so that they refused no design here (gbd.goal.quickCheck); [] for none
%     limits     the user's own limits the designs were checked with
%     unchecked  cellstr, the conditions given that no calculation of this version checks:
%                'dry_min', the minutes without oil, while gbd.goal.dryRun does not know them. A
%                page must say so; no design is refused for them
%     same       [] or, for the goal 'quiet', a struct with value, reference and limit [dB]: the
%                index of the quietest design found, that of the lightest one and the smallest
%                difference the index can tell (gbd.calc.noise.resolution). The gain is then
%                below the limit, and the lightest design is the answer; so it is at every mass
%                step whose gain is

if nargin < 3
    opt = struct();
end
clock = tic;
o = struct('budget', gbd.goal.seconds(), 'reference', [], 'arch', {{}}, 'modules', [], 'widths', [], 'KHb', [], 'keep', [], ...
    'steps', [10 25 50 Inf], 'others', true, 'each', false, 'fast', [], 'final', [], 'kind', '', 'quick', {{}}, 'passes', false, 'fault', [], 'open', [], 'limits', struct(), ...
    'prod', [], 'skip', {{}}, 'Progress', [], 'Stop', [], 'prove', [], 'worth', 0, 'work', Inf, 'first', false);
for f = reshape(fieldnames(opt), 1, [])
    if ~isfield(o, f{1})
        error('gbd:goal:option', 'search: unknown option "%s".', f{1});
    end
    o.(f{1}) = opt.(f{1});
end
if ~res.ok || ~isempty(res.choice)
    error('gbd:goal:base', 'search: the result must be an ordinary run with a design.');
end
S = gbd.mat.keep(res.params, res);          % of the same materials
goal = gbd.goal.catalog(q.goal);
needs = {q.goal};
if strcmp(q.goal, 'mix')
    needs = reshape(fieldnames(q.weights), 1, []);
end
extra = {};
if ~isnan(q.eta_min)
    extra{end + 1} = 'efficiency';
end
if ~isnan(q.life_min)
    extra{end + 1} = 'overhaul';
end
CHEAP = {'mass', 'size', 'margin', 'quiet'};     % known as soon as the design is built
full = setdiff(union(needs, extra), CHEAP, 'stable');
mopt = struct('size', q.size, 'prod', o.prod);
shownIds = [];                              % every goal
if ~isempty(o.skip)
    shownIds = gbd.goal.catalog();
    shownIds = setdiff({shownIds([shownIds.available]).id}, [{'mix'}, o.skip], 'stable');
end
dry = ~isnan(q.dry_min) && gbd.goal.dryRun().known;
checks = {o.fast, [], o.final};             % the shortest first
if dry
    checks{2} = @lastsDry;
end
named = {'fast', 'dry', 'final'};
named = named(~cellfun(@isempty, checks));
checks = checks(~cellfun(@isempty, checks));
low = o.reference;
[ref, least] = deal(struct(), Inf);
if ~o.each
    if isempty(low)
        low = gbd.goal.lightest(res, 'run');
    end
    least = low.r.R.best.mass.total;
    if isempty(o.prove)
        ref = numbersOf(gbd.goal.measures(low.r, union(needs, extra), mopt));
    end
end
codes = codesOf(res, o.arch);
C = res.catalog;
o.losses = any(strcmp([needs, extra], 'efficiency'));
A = struct('code', {}, 'X', {}, 'G', {}, 'x', {}, 'K', {}, 'sized', {}, 'group', {}, 'build', {}, 'points', {}, ...
    'P_MC', {}, 'made', {}, 'P_prop', {}, 'in', {}, 'paired', {}, 'pairs', {}, 'prop', {});
for code = codes
    A(end + 1) = spaceOf(C(strcmp({C.code}, code{1})), S, o, needs, res); %#ok<AGROW>
end
counts = struct('sets', sum([A.K]), 'variants', 0, 'opened', 0, 'built', 0, 'sized', 0, 'measured', 0, ...
    'refused', struct(), 'drawn', 0, 'work', 0);
for a = 1:numel(A)
    n = ones(A(a).K, 1);
    for j = 1:numel(A(a).G)
        w = sum(A(a).G{j}.ok, 2);
        n = n .* w(A(a).X.P(:, j));
    end
    counts.variants = counts.variants + sum(n);
end
WORK = gbd.goal.work(o.each || ~isempty(o.prove), {A.code}, needs, full, o.kind);
if o.each || ~isempty(o.prove)
    for name = named(1:end - 1)             % a proof counts the last check alone
        WORK.(name{1})(:) = 0;
    end
end
spend(WORK.start);
known = containers.Map('KeyType', 'char', 'ValueType', 'any');     % what is known of each design
judged = containers.Map('KeyType', 'char', 'ValueType', 'double');  % and what each check said of it
ranked = Inf(64, 7);                          % the designs measured, as nodes; value Inf: refused
rankedAt = containers.Map();                  % their rows by keyOf
lost = {};                                  % the entries of the log
final = zeros(0, 7);                        % the designs that had the last check
holding = ~o.each && (~isfield(res.R, 'sized') || ~isfield(res.R.sized, 'holds') || res.R.sized.holds);
told = tic;                                 % when ofEach last said how far it is
tells = ~isempty(o.Progress) && (o.each || ~isempty(o.prove));   % whether the search itself says it
F = struct('stopped', false);
place = [];
if o.each
    F = ofEach();
    return
elseif ~isempty(o.prove)
    holding = true;                         % of two designs the one that holds comes first
    F = ofProof();
    return
end

F = struct('q', q, 'goal', goal, 'designs', [], 'reference', [], 'steps', [], 'proven', false, ...
    'beyond', [], 'bound_left', NaN, 'log', [], 'floor', floors(), 'counts', counts, 'seconds', 0, ...
    'stopped', F.stopped, 'unchecked', {{}}, 'same', [], 'open', {o.open}, 'limits', o.limits);
if ~isnan(q.dry_min) && ~dry
    F.unchecked = {'dry_min'};
end
limits = unique([q.mass_pct, reshape(o.steps, 1, [])], 'stable');
found = struct('role', cellfun(@roleOf, num2cell(limits), 'UniformOutput', false), 'w', [], 'pct', num2cell(limits), ...
    'proven', false, 'searched', false, 'work', 0);
found(1).role = 'best';
if strcmp(q.goal, 'margin')                 % its bound says little of what a design keeps (best)
    fromRun();
end
for k = 1:numel(found)
    say('steps', (k - 1) / numel(found));
    take(k, k:numel(found));
end
rest = find(~[found.proven]);               % the work a proven step did not need is for the others
for k = 1:numel(rest)
    take(rest(k), rest(k:end));
end
stand = [];                                 % a design to go on with where the goal found none
if isempty(found(1).w) && ~found(1).proven && ~F.stopped && ~strcmp(q.goal, 'mass') && ~keepsAll()
    stand = lightestKept();
    if ~isempty(stand)
        [found(1).w, found(1).searched] = deal(stand, true);
    end
end
late = ~[found.searched];                   % their work was over at once: what the others found;
late(2:end) = late(2:end) & isfinite([found(2:end).pct]);   % the one without an allowance says so (beyond)
late = find(late);
if any([found.searched])
    [found(late).searched] = deal(true);
    if keepsAll()
        [found(late).w] = deal(struct('a', 0, 'k', 0, 'i', [0 0], 'value', scoreOf(ref)));
    end
else
    late = [];
end
for k = find([found.searched])              % what one mass step found keeps the wider ones too
    for j = 1:numel(found)
        v = found(j).w;
        if ~isempty(v) && massOf(v) <= (1 + found(k).pct / 100) * least * (1 + 1e-12) ...
                && (isempty(found(k).w) || v.value < found(k).w.value)
            found(k).w = v;
        end
    end
end
for k = late(late > 1)                      % nothing of theirs is light enough
    found(k).searched = ~isempty(found(k).w);
end
least_ = keepsAll();
for k = 1:numel(found)                      % the lightest design found again is the reference; nor
    v = found(k).w;                         % does one of equal value take its place
    if ~isempty(v) && (isLow(v) || least_ && ~strcmp(found(k).role, 'other') ...
            && abs(v.value - scoreOf(ref)) <= 1e-9 * abs(scoreOf(ref)))
        found(k).w = struct('a', 0, 'k', 0, 'i', [0 0], 'value', found(k).w.value);
    end
end
if strcmp(q.goal, 'quiet') && keepsAll()    % a difference nobody can be sure to hear
    heard = gbd.calc.noise.resolution();
    for k = 1:numel(found)
        v = found(k).w;
        if ~isempty(v) && v.a > 0 && ref.quiet - v.value < heard
            if k == 1
                F.same = struct('value', v.value, 'reference', ref.quiet, 'limit', heard);
            end
            found(k).w = struct('a', 0, 'k', 0, 'i', [0 0], 'value', ref.quiet);
        end
    end
end
w = found(1).w;
if o.others && ~isempty(w) && w.a > 0
    say('others', 1);
    [v, proven] = best((1 + q.mass_pct / 100) * least, {w.a, A(w.a).group{w.k}}, o.budget);
    if ~isempty(v)
        for k = find([found.searched])      % a step without a proof may have missed it
            if massOf(v) <= (1 + found(k).pct / 100) * least * (1 + 1e-12) ...
                    && (isempty(found(k).w) || v.value < found(k).w.value)
                found(k).w = v;
            end
        end
        if v.value < w.value                % then the best so far is the one of the other kind
            v = w;
        end
        found(end + 1) = struct('role', 'other', 'w', v, 'pct', q.mass_pct, 'proven', proven, 'searched', true, 'work', 0);
    end
end
say('measure', 1);
place = found(1).w;
F.reference = present({'lightest'}, [], true);
F.steps = struct('pct', {}, 'value', {}, 'mass', {}, 'design', {}, 'proven', {}, 'searched', {});
D = [];
for k = 1:numel(found)
    at = 0;
    [value, mass] = deal(NaN);
    if ~isempty(found(k).w)
        d = present({found(k).role}, found(k).w, found(k).proven);
        [value, mass] = deal(d.value, d.mass);
        if ~isempty(found(1).w)             % without a best design none is offered
            limit = Inf;
            if ~strcmp(found(k).role, 'other')
                limit = (1 + found(k).pct / 100) * least * (1 + 1e-9);
            end
            [D, at] = gbd.goal.distinct(D, d, limit);
        end
    end
    if ~strcmp(found(k).role, 'other')
        F.steps(end + 1) = struct('pct', found(k).pct, 'value', value, 'mass', mass, 'design', at, ...
            'proven', found(k).proven, 'searched', found(k).searched);
    end
end
if isempty(D) && ~found(1).searched && keepsAll()
    D = F.reference;                        % ended before it began: the lightest design alone
end
if ~isempty(D)
    D = gbd.goal.distinct(D, F.reference);
    [D.X] = deal([]);
    for k = 1:numel(D)                      % why it, and what it gains and loses
        D(k).X = gbd.goal.explain(D(k), F.reference, q, F.same, F.stopped, o.budget, o.fault);
        if ~isempty(D(k).choice)
            [D(k).choice.why_tr, D(k).choice.why_en] = deal(D(k).X.why_tr, D(k).X.why_en);
        end
    end
end
F.beyond = gbd.goal.beyond(F.steps, q, goal);
[~, order] = sort([F.steps.pct]);
[F.designs, F.steps, F.counts, F.seconds] = deal(D, F.steps(order), counts, toc(clock));
F.log = struct('arch', {}, 'teeth', {}, 'stage', {}, 'bound', {}, 'cause', {}, 'value', {}, 'limit', {}, 'margin', {});
if ~isempty(lost)
    F.log = [lost{:}];
    [~, order] = sort([F.log.bound]);
    F.log = F.log(order);
    for j = 1:numel(F.log)
        F.log(j).bound = goal.sense * F.log(j).bound;
    end
end

% ================================================================ the queue

    function take(k_, open_)
        % Mass step k_ in its share of the work left: open_ are the steps that still want some,
        % k_ the first of them. The step the user asked for counts twice, as its design is the
        % one shown. A step searched before is searched again only with more work than it had.
        j_ = shownBy(limits(k_));
        if j_ > 0                           % another step has the best design of this one too
            [found(k_).w, found(k_).proven, found(k_).searched] = deal(found(j_).w, true, true);
        else
            at_ = counts.work;
            share_ = (o.budget - at_) * (1 + (k_ == 1)) / (numel(open_) + any(open_ == 1) + o.others);
            if found(k_).work > 0 && (share_ <= found(k_).work || F.stopped)
                return
            end
            [w_, proven_, left_, searched_] = best((1 + limits(k_) / 100) * least, [], at_ + share_);
            if proven_ || isempty(found(k_).w) || ~isempty(w_) && w_.value < found(k_).w.value
                found(k_).w = w_;
            end
            found(k_).proven = proven_;
            found(k_).searched = found(k_).searched || searched_;
            found(k_).work = counts.work - at_;
            if k_ == 1
                F.bound_left = goal.sense * max(left_, goal.sense * F.bound_left);
            end
        end
        if k_ == 1 && found(1).proven && ~isempty(found(1).w)      % nothing better is left
            F.bound_left = goal.sense * found(1).w.value;
        end
        if k_ == 1
            F.proven = found(1).proven;
        end
    end

    function fromRun()
        % The designs the run already knows, nearly as light as its lightest one (gbd.goal.near), are the
        % first candidates: the answer is then never worse than one of them that stands every check. The
        % best ones are checked until none is left that is better, or lighter, than one that stands.
        if ~isfield(res, 'near') || ~isstruct(res.near) || isempty(res.near.designs)
            return
        end
        widest = (1 + max(limits) / 100) * least;
        first_ = zeros(0, 7);
        for d_ = reshape(res.near.designs, 1, [])
            node_ = placeOf(d_);
            if isempty(node_)
                continue                    % not in the space of this search
            elseif counts.work > o.budget || wantsStop()
                return
            end
            node_ = built(node_, widest);
            while ~isempty(node_) && node_(3) == 3 && node_(1) < Inf
                node_ = measured(node_, widest);
            end
            if ~isempty(node_)
                first_(end + 1, :) = node_; %#ok<AGROW>
            end
        end
        stood = Inf;                        % the mass of the lightest one that stands so far [kg]
        for node_ = sortrows(first_(first_(:, 1) < Inf, :), [1 2]).'
            n_ = node_.';
            while n_(2) < stood && n_(1) < Inf && n_(3) < 4 + numel(checks)
                if counts.work > o.budget || wantsStop()
                    return
                end
                n_ = checked(n_);
            end
            if n_(1) < Inf && n_(3) == 4 + numel(checks)
                stood = min(stood, n_(2));
            end
        end
    end

    function node = placeOf(d_)
        % The place of a design of gbd.goal.near in the space, as a node that is not built yet; [] when
        % the space does not have it.
        node = [];
        a_ = find(strcmp({A.code}, d_.arch), 1);
        if isempty(a_)
            return
        end
        X = A(a_).X;
        z_ = zeros(size(X.P, 1), 0);        % its counts in the order of gbd.diff.teethOf
        i_ = [1 1];
        for j_ = 1:numel(A(a_).G)
            s_ = X.stages{j_};
            for f_ = {'z1', 'z2', 'zs', 'zp', 'zr', 'N'}
                if isfield(s_, f_{1})
                    z_(:, end + 1) = s_.(f_{1})(X.P(:, j_)); %#ok<AGROW>
                end
            end
            G = A(a_).G{j_};
            of_ = d_.choice.stage(j_);
            i_(j_) = max([find(abs(G.mn - of_.mn) < 1e-9 & abs(G.psi - of_.psi) < 1e-9, 1), 0]);
        end
        own_ = gbd.diff.teethOf(d_.L);
        if numel(own_) == size(z_, 2) && all(i_ > 0)
            k_ = find(all(z_ == own_, 2), 1);
            if ~isempty(k_)
                node = [-Inf, 0, 3, a_, k_, i_];
            end
        end
    end

    function w = lightestKept()
        % The lightest design that keeps every condition and check, [] for none: a search of its
        % own, for the mass, with half the work of the goal.
        w = [];
        q_ = q;
        q_.goal = 'mass';
        ids_ = gbd.goal.catalog();
        o_ = rmfield(o, 'losses');
        [o_.reference, o_.budget, o_.steps, o_.others] = deal(low, o.budget / 2, [], false);
        o_.skip = setdiff({ids_.id}, {'mass'}, 'stable');
        o_.Progress = @(~, ~) say('steps', 1);
        [F_, w_] = gbd.goal.search(res, q_, o_);    % the same space, so the same places
        spend(F_.counts.work);
        F.stopped = F.stopped || F_.stopped;
        if isempty(w_) || w_.a == 0
            return
        end
        node_ = [0, 0, 2, w_.a, w_.k, w_.i];
        node_(1) = scoreOf(numbersOf(gbd.goal.measures(resultOf(node_), union(needs, extra), mopt)));
        if ~isnan(node_(1))
            w = winner(node_);
        end
    end

    function [w, proven, left, searched] = best(limit, but, until, only)
        % The best design not heavier than limit [kg] and, with but = {architecture, group}, of
        % another architecture or planet count; [] when there is none. until: the work to stop
        % at. left is the best value a design still in the queue could have. only: the one
        % architecture and planet count to search, {architecture, group}. searched is false when
        % the work was over before the first step: then w is [] as nothing was looked for.
        w = [];
        proven = true;
        searched = true;
        steps = 0;
        q_ = cell(1, numel(A));
        for a_ = 1:numel(A)                 % one node per tooth set
            [v_, m_, A(a_).open] = setBounds(a_, limit);
            spend(WORK.bounds(a_) * A(a_).K);
            if ~isempty(but) && but{1} == a_
                v_(strcmp(A(a_).group, but{2})) = Inf;
            end
            if nargin > 3
                v_(a_ ~= only{1} | ~strcmp(A(a_).group, only{2})) = Inf;
            end
            k_ = reshape(find(v_ < Inf), [], 1);    % 0x0 for one tooth set above the limit
            q_{a_} = [v_(k_), m_(k_), ones(numel(k_), 1), a_ * ones(numel(k_), 1), k_, zeros(numel(k_), 2)];
        end
        Q = vertcat(zeros(0, 7), q_{:});    % value mass kind architecture set variant variant
        lists = containers.Map('KeyType', 'double', 'ValueType', 'any');
        done = 4 + numel(checks);
        [part, cheap] = turns(Q);
        spent = zeros(size(cheap));
        turn = 0;
        half = counts.work + (until - counts.work) / 2;
        [got, deep] = deal(false);          % got: a design within limit has been sized in this step
        far_ = strcmp(q.goal, 'margin');    % its bound is far above what the designs of a set keep
        [opening, began] = deal(0, counts.work);    % the work of opening sets in this step
        light = min(limit, least);          % for the proof: the lightest one sized so far, and the
        thicker = 0;                        % least mass that the final shafts added to a design [kg]
        while true
            top = min(Q(:, 1));
            if isempty(top) || isinf(top) && top > 0
                left = Inf;
                return                      % nothing is left: no design
            end
            i = find(Q(:, 1) == top);
            if numel(i) > 1
                m_ = Q(i, 2);                       % at a tie the measured one, then the lightest
                if ~isempty(cheap)                  % for the cost that of the group whose turn it is
                    dear = cheap / min(cheap);
                    dear(isnan(dear)) = 1;
                    due = spent .* dear .^ 4;
                    m_(due(part(i)) > min(due(part(i)))) = Inf;
                end
                [~, j_] = min(m_ - 1e6 * (Q(i, 3) >= 4));
                i = i(j_);
            end
            if ~isempty(part) && isempty(cheap) && mod(steps, 2)
                [i, turn] = ofNextGroup(Q, part, i, turn, done);
            end
            % The bound of a set not opened yet may promise so much more than its designs keep that
            % opening sets takes all the work: a step without a design after half its work goes
            % on with the sets that are open. For the margin opening never takes more than half.
            deep = deep || ~got && (isempty(part) || far_) && counts.work > half;
            if Q(i, 3) == 1 && (deep || far_ && opening > (counts.work - began) / 2)
                i = bestOpened(Q, i, part);
            end
            node = Q(i, :);
            left = top;
            if o.worth > 0 && node(3) ~= done       % when nothing left is worth more than its share
                if o.each
                    ready = Q(Q(:, 3) == done, :);
                    [m_, j_] = min(ready(:, 1));
                    if ~isempty(j_) && (1 - o.worth) * m_ <= top
                        w = winner(ready(j_, :), limit);
                        return
                    end
                elseif (1 - o.worth) * min(ranked(:, 1)) <= top
                    w = bestDrawn(limit, done);
                    if ~isempty(w) && (1 - o.worth) * w.value <= top
                        return
                    end
                    w = [];
                end
            end
            if node(3) == done
                w = winner(node, limit);
                return
            end
            if tells && toc(told) > 0.5
                told = tic;
                say('each', counts.built);
            end
            spend(WORK.step);
            if ~isempty(o.prove) && (counts.work > o.work || wantsStop())
                proven = false;
                w = bestDrawn(limit, done);
                return
            elseif counts.work > until || wantsStop()
                proven = false;
                searched = steps > 0;
                if ~searched
                    return
                end
                w = bestSoFar(Q, limit, done, but);
                if isempty(but) && keepsAll() && (isempty(w) || scoreOf(ref) <= w.value)
                    w = struct('a', 0, 'k', 0, 'i', [0 0], 'value', scoreOf(ref));      % the lightest design itself
                end
                return
            end
            steps = steps + 1;
            if ~isempty(cheap)              % about the seconds a step takes, the same on every computer
                spent(part(i)) = spent(part(i)) + 0.005 + 4 * (node(3) == 3);
            end
            switch node(3)
                case 1                      % a tooth set: its modules and widths
                    counts.opened = counts.opened + 1;
                    list = variants(node(4), node(5), limit, 32);
                    spend(WORK.open(node(4)));
                    opening = opening + WORK.step + WORK.open(node(4));
                    lists(i) = list;
                    Q(i, 1:3) = [headOf(list), 2];
                case 2                      % the best variant not built yet of a tooth set
                    list = lists(i);
                    p_ = list.at;
                    child = [list.v(p_), list.m(p_), 3, node(4:5), list.i1(p_), list.i2(p_)];
                    list.at = p_ + 1;
                    if list.at > numel(list.v) && list.more     % the next ones: those before may be closed by now
                        done_ = [list.done; list.i1, list.i2];
                        list = variants(node(4), node(5), limit, 8 * size(done_, 1));
                        spend(WORK.open(node(4)));
                        fresh = ~ismember([list.i1, list.i2], done_, 'rows');
                        for f_ = {'v', 'm', 'i1', 'i2'}
                            list.(f_{1}) = list.(f_{1})(fresh);
                        end
                        list.done = done_;
                    end
                    lists(i) = list;
                    Q(i, 1:2) = headOf(list);
                    child = built(child, limit);
                    if ~isempty(o.prove) && ~isempty(child) && child(3) == 3 && child(1) + thicker < light
                        child = early(child);               % it may be the lightest: sized before its turn
                    end
                    if ~isempty(child)
                        Q(end + 1, :) = child; %#ok<AGROW>
                        if ~isempty(part)
                            part(end + 1) = part(i); %#ok<AGROW>
                        end
                    end
                case 3                      % built: size its shafts, then measure it
                    Q(i, :) = measured(node, limit);
                    got = got || Q(i, 1) < Inf;
                    while ~isempty(cheap) && Q(i, 3) > 3 && Q(i, 3) < done && Q(i, 1) < min([Q(Q(:, 3) == done, 1); Inf])
                        Q(i, :) = checked(Q(i, :));         % the cheapest so far: does it stand?
                        spent(part(i)) = spent(part(i)) + 2;
                    end
                    if ~isempty(cheap) && Q(i, 3) > 3 && Q(i, 1) < Inf
                        cheap(part(i)) = min(cheap(part(i)), Q(i, 1));
                    end
                otherwise                   % measured: the checks beyond the search
                    Q(i, :) = checked(node);
            end
        end

        function row = early(lean)
            % Sizes a built design of a proof at once. The proof would do so later anyway; when its work
            % runs out before that, the lightest designs are known.
            row = measured(lean, limit);
            added = known(keyOf(row)).mass - lean(1);
            if thicker == 0 || added < thicker
                thicker = max(added, 0);
            end
            light = min(light, row(1));
        end
    end

    function E = ofProof()
        % The lightest design below o.prove that passes the final check, and whether one is left.
        [w_, proven_, left_] = best(o.prove, [], Inf);
        E = struct('L', [], 'proven', proven_, 'left', min(left_, o.prove), 'counts', counts, ...
            'stopped', F.stopped, 'checked', {cell(1, size(final, 1))});
        for j_ = 1:size(final, 1)
            E.checked{j_} = withStage(final(j_, :));
        end
        if ~isempty(w_)
            E.L = withStage([w_.value, 0, 0, w_.a, w_.k, w_.i]);
        end
    end

    function L = withStage(node)
        L = make(node);
        L.stage = stagesOf(node);
    end

    function w = bestDrawn(limit, done)
        % The lightest of the designs sized so far: those that may be it get their last check.
        w = [];
        while true
            rows_ = ranked(ranked(:, 1) < Inf & ranked(:, 1) <= limit * (1 + 1e-12), :);   % Inf: refused or not in use
            if isempty(rows_)
                return
            end
            node_ = sortrows(rows_, [1 -3]);
            if node_(1, 3) == done
                w = winner(node_(1, :), limit);
                return
            end
            checked(node_(1, :));
        end
    end

    function E = ofEach()
        % The best design of each planet count of each architecture (o.each).
        E = struct('designs', {{}}, 'at', zeros(0, 3), 'stages', {{}}, 'left', {cell(1, numel(A))}, 'counts', []);
        won = {};
        for a_ = 1:numel(A)
            now_ = ofGroups(a_, commonProp(a_));
            if isempty(now_) && ~isempty(A(a_).prop)
                now_ = ofGroups(a_, zeros(0, 2));   % no carrier has room: with the shaft of the strength
            end
            won = [won, now_]; %#ok<AGROW>
            E.left{a_} = setBounds(a_, Inf) < Inf;
        end
        for key_ = keys(known)
            r_ = known(key_{1});
            if isstruct(r_) && r_.ok
                x_ = sscanf(key_{1}, '%d|').';
                E.designs{end + 1} = r_.L;
                E.stages{end + 1} = stagesOf([0 0 0 x_]);
                E.at(end + 1, :) = [x_(1:2), any(strcmp(won, key_{1}))];
                E.left{x_(1)}(x_(2)) = false;
            end
        end
        E.counts = counts;
    end

    function won = ofGroups(a_, d)
        % The keys of the best design of each planet count of the architecture a_, searched with the
        % propeller shaft d (gbd.size.propSections).
        if ~isequal(d, A(a_).prop)
            new = spaceOf(C(strcmp({C.code}, A(a_).code)), S, o, needs, res, d);
            new.open = A(a_).open;              % which variants are left; best sets it
            A(a_) = new;
            for key_ = keys(known)              % what was known holds with the other shaft
                if startsWith(key_{1}, sprintf('%d|', a_))
                    remove(known, key_{1});
                end
            end
        end
        won = {};
        for g_ = reshape(unique(A(a_).group, 'stable'), 1, [])
            say('each', counts.built);          % on a fast computer the queue itself may never say it
            w = best(Inf, [], Inf, [{a_}, g_]);
            if ~isempty(w)
                won{end + 1} = keyOf([0 0 0 w.a w.k w.i]); %#ok<AGROW>
            end
        end
    end

    function d = commonProp(a_)
        % The propeller shaft that every design of the architecture a_ needs (gbd.size.propSections),
        % from the first of its designs that can be built: it is the same in all of them. What the
        % settled design asked of its own shafts (S.least_bore) is left to the weighing.
        d = zeros(0, 2);
        if ~any(strcmp(A(a_).code, {'M1', 'M2', 'M4'}))
            return
        end
        T_ = S;
        if isfield(T_, 'least_bore')
            T_.least_bore = rmfield(T_.least_bore, intersect({'inp', 'mid', 'inter', 'prop'}, fieldnames(T_.least_bore)));
        end
        [v_, ~, A(a_).open] = setBounds(a_, Inf);
        [~, order_] = sort(v_);
        for k_ = reshape(order_(isfinite(v_(order_))), 1, [])
            list = variants(a_, k_, Inf, 8);
            for q_ = 1:numel(list.v)
                L = make([0 0 0 a_ k_ list.i1(q_), list.i2(q_)]);
                if ~isempty(L)
                    d = gbd.size.propSections(A(a_).code, T_, A(a_).X.in, L, @(x) L);
                    if ~isempty(d) && isequal(d(1, :), [L.prop.sh.d_o, L.prop.sh.d_i])
                        d = zeros(0, 2);        % what the strength asks for
                    end
                    return
                end
            end
        end
    end

    function [part, cheap] = turns(Q)
        % Three goals try the tooth sets by groups (architecture and planet counts), so that each
        % group gets its turn: the cost, as its bound tells no set from another and each design
        % takes a second or two. There every group gets the same time, not the same number of
        % designs: the lightest ones of a group may all be refused in no time, and the first that
        % stands is the cheapest of all. A dearer group gets less time, by the fourth power (an
        % assumption). The overhaul, as a set without planets has no bound before it is
        % built, and all of those would come before the first one with planets (ofNextGroup).
        % And the margin, as the bound of one architecture may promise more than that of another
        % whose designs are better: M3 took all the work of the CT7-9 from M1.
        % part is the group of each row of Q, cheap for the cost the least cost found so far of
        % each group. What is empty is not used.
        [part, cheap] = deal([]);
        if ~any(strcmp(q.goal, {'cost', 'overhaul', 'margin'})) || isempty(Q)
            return
        end
        name_ = cell(size(Q, 1), 1);
        for i_ = 1:size(Q, 1)
            name_{i_} = sprintf('%d %s', Q(i_, 4), A(Q(i_, 4)).group{Q(i_, 5)});
        end
        [~, ~, part] = unique(name_);
        if strcmp(q.goal, 'cost')
            cheap = NaN(max(part), 1);
        end
    end

    function [i, turn] = ofNextGroup(Q, part, i, turn, done)
        % The best row of the next group after turn that can still give a better design than the
        % ones that have passed every check; i when there is none. The order in which rows are
        % tried changes no proof: the search ends only when the best of all rows is a design.
        open_ = Q(:, 3) < done & Q(:, 1) < min([Q(Q(:, 3) == done, 1); Inf]);
        n_ = max(part);
        for g_ = mod(turn + (0:n_ - 1), n_) + 1
            k_ = find(open_ & part == g_);
            if ~isempty(k_)
                k_ = k_(Q(k_, 1) == min(Q(k_, 1)));
                [~, j_] = min(Q(k_, 2));
                [i, turn] = deal(k_(j_), g_);
                return
            end
        end
    end

    function i = bestOpened(Q, i, part)
        % The best row of a set that is open or of a design not sized yet, in the group of row i where
        % the sets are tried by groups; i when there is none.
        k_ = find((Q(:, 3) == 2 | Q(:, 3) == 3) & Q(:, 1) < Inf);
        if ~isempty(part)
            k_ = k_(part(k_) == part(i));
        end
        if ~isempty(k_)
            k_ = k_(Q(k_, 1) == min(Q(k_, 1)));
            [~, j_] = min(Q(k_, 2));
            i = k_(j_);
        end
    end

    function spend(units)
        % Counts work: units are seconds of a usual computer (gbd.goal.work).
        counts.work = counts.work + units;
    end

    function tf = wantsStop()
        % Whether the user has asked to stop; asked once, it holds for the steps after it too.
        if ~F.stopped && ~isempty(o.Stop)
            F.stopped = logical(o.Stop());
        end
        tf = F.stopped;
    end

    function j = shownBy(pct_)
        % The proven step whose best design is also the best at pct_: that of a larger
        % allowance when its design is light enough; for the mass as the goal any step's.
        % 0 for none.
        j = 0;
        for j_ = 1:numel(found)
            v_ = found(j_).w;
            if found(j_).proven && (found(j_).pct >= pct_ && (isempty(v_) || massOf(v_) <= (1 + pct_ / 100) * least) ...
                    || strcmp(q.goal, 'mass') && ~isempty(v_) && massOf(v_) <= (1 + pct_ / 100) * least)
                j = j_;
                return
            end
        end
    end

    function tf = isLow(w)
        % Whether a design found is the reference: its arrangement, stages and teeth, or its mass.
        tf = w.a > 0 && strcmp(A(w.a).code, low.r.arch) && (abs(massOf(w) - least) <= 1e-9 * least ...
            || isstruct(low.choice) && isequal(A(w.a).X.teeth(w.k), low.choice.teeth)) ...
            && isequal(stagesOf([0 0 0 w.a w.k w.i]), low.stage);
    end

    function tf = keepsAll()
        % Whether the lightest design, the reference, keeps the conditions; it has had no check
        % beyond those of the search.
        E = low.r.R.best.env;
        tf = (o.passes || isempty(o.fast) && isempty(o.final)) ...
            && ~(E.D_z > q.D_max) && ~(E.L_g > q.L_max);
        if ~isnan(q.eta_min)
            tf = tf && 100 - ref.efficiency >= q.eta_min;
        end
        if ~isnan(q.life_min)
            tf = tf && ref.overhaul >= q.life_min;
        end
        if dry
            tf = tf && lastsDry(low.r, 0);
        end
    end

    function [ok, value, why] = lastsDry(r, value)
        % The check of the minutes without oil: the shortest run lasts as long as asked for.
        d_ = dryOf(r);
        ok = d_.minutes(1) >= q.dry_min;
        why = struct('cause', 'dry_min', 'value', d_.minutes(1), 'limit', q.dry_min);
    end

    function d_ = dryOf(r)
        % How long a design runs without oil, calculated once.
        key = sprintf('dry|%s|%.15g|%.15g|%.15g', r.arch, r.R.best.mass.total, r.R.best.env.D_z, r.R.best.env.L_g);
        if ~isKey(known, key)
            known(key) = gbd.goal.dryRun(r, q.dry_pct);
        end
        d_ = known(key);
    end

    function m = massOf(w)
        % The mass of a design found.
        m = least;
        if w.a > 0
            m = known(keyOf([0 0 0 w.a w.k w.i])).mass;
        end
    end

    function h = headOf(list)
        % Bound and mass of the next variant of an opened tooth set; Inf when none is left.
        h = [Inf, Inf];
        if list.at <= numel(list.v)
            h = [list.v(list.at), list.m(list.at)];
        end
    end

    function w = winner(node, ~)
        w = struct('a', node(4), 'k', node(5), 'i', node(6:7), 'value', node(1));
    end

    function w = bestSoFar(Q, limit, done, but)
        % Stopped or its work used up: the best design within limit found so far, at this mass step or
        % an earlier one, that has passed every check. The checks a better one still lacks are
        % made now, for SPARE more work; without a measured design the best built one is measured.
        % The best ones often fail all by the same rule, so those to check are taken 1, 2, 4,
        % 8, ... places down the list until one stands; then the middle one of those better
        % than it, and so on.
        SPARE = 10;
        w = [];
        far = 1;
        last = counts.work + SPARE;
        [~, order_] = sort(Q(:, 1));
        ready = reshape(order_(Q(order_, 3) == 3 & Q(order_, 1) < Inf), 1, []);
        while true
            rows_ = ranked(ranked(:, 1) < Inf & ranked(:, 2) <= limit * (1 + 1e-12), :);
            if ~isempty(but)
                own_ = find(rows_(:, 4) == but{1});
                rows_(own_(strcmp(A(but{1}).group(rows_(own_, 5)), but{2})), :) = [];
            end
            late = counts.work > last;
            if late
                rows_ = rows_(rows_(:, 3) == done, :);
            end
            if isempty(rows_)
                if late || isempty(ready)
                    return
                end
                node_ = Q(ready(1), :);
                while node_(3) == 3 && node_(1) < Inf
                    node_ = measured(node_, limit);
                end
                ready(1) = [];
                continue
            end
            rows_ = sortrows(rows_, [1 -3]);
            j_ = find(rows_(:, 3) == done, 1);
            if j_ == 1
                w = winner(rows_(1, :), limit);
                return
            elseif isempty(j_)
                j_ = min(far, size(rows_, 1));
                far = 2 * far;
            else
                j_ = ceil((j_ - 1) / 2);
            end
            node_ = rows_(j_, :);
            while node_(1) < Inf && node_(3) < done
                node_ = checked(node_);
            end
        end
    end

% ================================================================ the bounds

    function x_ = floors()
        % The least mass, diameter, length and the highest efficiency the bounds allow.
        x_ = struct('mass', Inf, 'D_max', Inf, 'L_max', Inf, 'eta_min', -Inf);
        for a_ = 1:numel(A)
            if A(a_).K == 0
                continue
            end
            O = cell(1, numel(A(a_).G));
            for j_ = 1:numel(O)
                O{j_} = leastOf(A(a_).G{j_}, A(a_).G{j_}.ok, A(a_).X.P(:, j_));
            end
            B = gbd.goal.bound(A(a_).code, A(a_).in, A(a_).x, O, false);
            x_.mass = min(x_.mass, min(B.mass));
            x_.D_max = min(x_.D_max, min(B.D_z));
            x_.L_max = min(x_.L_max, min(B.L_g));
            x_.eta_min = max(x_.eta_min, 100 - min(bestCase('efficiency', a_, B, O, [])));
        end
    end

    function [v, m, ok] = setBounds(a_, limit)
        % For every tooth set of an architecture the best value and the least mass its designs
        % could have, and which variants of each stage can stay below the limit at all.
        X = A(a_).X;
        n_ = numel(A(a_).G);
        ok = cellfun(@(G) G.ok, A(a_).G, 'UniformOutput', false);
        if A(a_).K == 0
            [v, m] = deal(zeros(0, 1));
            return
        end
        for pass = 1:2
            O = cell(1, n_);
            for j_ = 1:n_
                O{j_} = leastOf(A(a_).G{j_}, ok{j_}, X.P(:, j_));
            end
            B = gbd.goal.bound(A(a_).code, A(a_).in, A(a_).x, O, false);
            m = B.mass;
            if pass == 2 || isinf(limit)
                break
            end
            for j_ = 1:n_                   % a stage too heavy for the limit with the lightest rest
                rest = m - O{j_}.mass;
                rest(isnan(rest)) = Inf;
                room = accumarray(X.P(:, j_), rest, [size(ok{j_}, 1), 1], @min, Inf);
                ok{j_} = ok{j_} & leastMass(A(a_).G{j_}) + room <= limit * (1 + 1e-12);
            end
        end
        v = valueOf(a_, B, O, X.N) + zeros(A(a_).K, 1);
        m = m + zeros(A(a_).K, 1);
        v(refused(a_, B, O, limit) | ~A(a_).sized) = Inf;
        [v, m] = byModules(a_, v, m, limit);
    end

    function [v, m] = byModules(a_, v, m, limit)
        % The same bounds of the tooth sets still open, closer: the least of all pairs of a module of
        % the first and one of the second stage, each pair with the least values of its widths. With
        % the modules the diameters are known, so far fewer sets have to be opened. The pairs of a set
        % are kept for the searches of the other steps.
        X = A(a_).X;
        G = A(a_).G;
        new_ = find(v < Inf & ~A(a_).paired);
        if ~isempty(new_)
            [part_, rows_] = deal(cell(1, numel(G)));
            for j_ = 1:numel(G)
                mods_ = unique(G{j_}.mn);
                for i_ = numel(mods_):-1:1
                    some_ = G{j_}.ok & G{j_}.mn == mods_(i_);
                    part_{j_}(i_) = leastOf(G{j_}, some_, (1:size(some_, 1)).', true);
                    rows_{j_}(:, i_) = any(some_, 2);
                end
            end
            at_ = {ones(numel(new_), 1), ones(numel(new_), 1)};
            [i1_, i2_] = ndgrid(1:numel(part_{1}), 1:max(1, numel(part_{end}) * (numel(G) > 1)));
            k_ = reshape(repelem(new_, numel(i1_)), [], 1);
            at_{1} = repmat(i1_(:), numel(new_), 1);
            at_{2} = repmat(i2_(:), numel(new_), 1);
            there_ = true(numel(k_), 1);
            for j_ = 1:numel(G)
                in_ = rows_{j_}(sub2ind(size(rows_{j_}), X.P(k_, j_), at_{j_}));
                there_ = there_ & in_(:);           % a row where the stage has one set of teeth
            end
            k_ = reshape(k_(there_), [], 1);
            at_ = {at_{1}(there_), at_{2}(there_)};
            pair_ = [k_, Inf(numel(k_), 2)];
            for from_ = 1:20000:numel(k_)           % arrays of a size the computer handles quickly
                b_ = from_:min(from_ + 19999, numel(k_));
                O = cell(1, numel(G));
                for j_ = 1:numel(G)
                    for f_ = reshape(fieldnames(part_{j_}), 1, [])
                        all_ = [part_{j_}.(f_{1})];
                        O{j_}.(f_{1}) = reshape(all_(sub2ind(size(all_), X.P(k_(b_), j_), at_{j_}(b_))), [], 1);
                    end
                end
                x_ = A(a_).x;
                for f_ = {'d_mid', 'u'}
                    if numel(x_.(f_{1})) > 1
                        x_.(f_{1}) = reshape(x_.(f_{1})(k_(b_)), [], 1);
                    end
                end
                [x_.phase, x_.one_module, x_.quick] = deal(NaN(1, 2), true, true);
                B = gbd.goal.bound(A(a_).code, A(a_).in, x_, O, false);
                w_ = valueOf(a_, B, O, X.N(k_(b_), :)) + zeros(numel(b_), 1);
                w_(refused(a_, B, O, Inf)) = Inf;
                pair_(b_, 2) = w_;
                pair_(b_, 3) = B.mass;
            end
            A(a_).paired(new_) = true;
            A(a_).pairs = [A(a_).pairs; pair_];
        end
        p_ = A(a_).pairs;
        p_ = p_(p_(:, 3) <= limit * (1 + 1e-12), :);
        [w_, n_] = deal(accumarray(p_(:, 1), p_(:, 2), size(v), @min, Inf), ...
            accumarray(p_(:, 1), p_(:, 3), size(v), @min, Inf));
        v(A(a_).paired) = max(v(A(a_).paired), w_(A(a_).paired));
        m(A(a_).paired) = max(m(A(a_).paired), n_(A(a_).paired));
    end

    function list = variants(a_, k_, limit, count)
        % The modules and widths of tooth set k_ by their bound, at most count of them.
        X = A(a_).X;
        n_ = numel(A(a_).G);
        O = cell(1, n_);
        idx = {1, 1};
        for j_ = 1:n_
            r_ = X.P(k_, j_);
            idx{j_} = find(A(a_).open{j_}(r_, :));
            O{j_} = rowOf(A(a_).G{j_}, r_, idx{j_}, j_ == 1);
        end
        x_ = A(a_).x;
        [x_.d_mid, x_.u, x_.phase] = deal(x_.d_mid(k_), x_.u(k_), x_.phase(k_, :));
        x_.quick = twice(a_);
        B = gbd.goal.bound(A(a_).code, A(a_).in, x_, O, true);
        v_ = valueOf(a_, B, O, X.N(k_, :));
        v_ = v_ + zeros(size(B.mass));
        v_(refused(a_, B, O, limit)) = Inf;
        [v_, m_] = deal(v_(:), B.mass(:));  % one variant of the first stage: rows would be sorted as one
        good = find(v_ < Inf);
        if x_.quick && ~isempty(good) && any(strcmp(needs, 'mass'))     % the others wait for their turn (closer)
            [p1_, p2_] = ind2sub([numel(idx{1}), numel(idx{2})], good);
            [i1_, i2_] = deal(reshape(idx{1}(p1_), [], 1), reshape(idx{2}(p2_), [], 1));
            [by_, at_, line, most_] = deal((1:numel(good))', 0, Inf, numel(good));
            if isequal(cellstr(needs), {'mass'})    % the first bound is never above the closer one: a variant
                [~, by_] = sort(v_(good));          % whose first bound is above all that are kept is left
                most_ = 4 * count;
            end
            while at_ < numel(good) && v_(good(by_(at_ + 1))) <= line
                now_ = by_(at_ + 1:min(end, at_ + most_));
                [v_(good(now_)), m_(good(now_))] = closer(a_, k_, i1_(now_), i2_(now_), limit);
                at_ = at_ + numel(now_);
                if at_ >= count
                    line = max(mink(v_(good(by_(1:at_))), count));
                end
            end
            good = find(v_ < Inf);
        end
        none = zeros(0, 1);
        list = struct('v', none, 'm', none, 'i1', none, 'i2', none, 'more', false, 'done', zeros(0, 2), 'at', 1);
        if isempty(good)
            return
        end
        if numel(good) > count
            line = max(mink(v_(good), count));
            keep_ = good(v_(good) <= line);
            list.more = numel(keep_) < numel(good);
            good = keep_;
        end
        [~, order_] = sortrows([v_(good), m_(good)]);
        good = reshape(good(order_), [], 1);
        [c1, c2] = ind2sub([numel(idx{1}), numel(idx{2})], good);
        [list.v, list.m] = deal(v_(good), m_(good));
        list.i1 = reshape(idx{1}(c1), [], 1);
        list.i2 = reshape(idx{2}(c2), [], 1);
    end

    function tf = twice(a_)
        % Whether the mass of an architecture is bounded in two steps, as every diameter of one shaft
        % is weighed with every one of the others.
        tf = A(a_).x.lean && any(strcmp(A(a_).code, {'M0', 'M3'}));
    end

    function [v, m] = closer(a_, k_, i1_, i2_, limit)
        % The full bounds of variants i1_, i2_ (columns) of tooth set k_.
        i_ = {i1_, i2_};
        O = cell(1, numel(A(a_).G));
        for j_ = 1:numel(O)
            O{j_} = rowOf(A(a_).G{j_}, A(a_).X.P(k_, j_), i_{j_}, true);
        end
        x_ = A(a_).x;
        [x_.d_mid, x_.u, x_.phase] = deal(x_.d_mid(k_), x_.u(k_), x_.phase(k_, :));
        B = gbd.goal.bound(A(a_).code, A(a_).in, x_, O, true);
        m = B.mass + zeros(numel(i1_), 1);
        v = valueOf(a_, B, O, A(a_).X.N(k_, :)) + zeros(numel(i1_), 1);
        v(refused(a_, B, O, limit)) = Inf;
    end

    function v = valueOf(a_, B, O, N)
        % The best value of the goal, less being better, the stages O and the bounds B allow.
        M = struct();
        for id = needs
            M.(id{1}) = bestCase(id{1}, a_, B, O, N);
        end
        v = scoreOf(M);
    end

    function x_ = bestCase(id, a_, B, O, N)
        switch id
            case 'mass'
                x_ = B.mass;
            case 'efficiency'
                x_ = A(a_).P_prop;
                for j_ = 1:numel(O)
                    x_ = x_ + O{j_}.loss;
                end
                x_ = 100 * (x_ + B.loss) / A(a_).P_MC;
            case 'margin'
                x_ = Inf;
                for j_ = 1:numel(O)
                    x_ = min(x_, O{j_}.k);
                end
            case 'overhaul'                 % the planet bearings alone
                d = 0;
                e = 9 / 8;
                n_ = 0;
                for j_ = 1:numel(O)
                    if isfield(O{j_}, 't_c')
                        n_ = n_ + 1;
                        d = d + N(:, n_) .* O{j_}.L10.^(-e);
                    end
                end
                x_ = (log(100 / pct()) / log(1 / 0.9) ./ d).^(1 / e);
            case 'size'
                x_ = sizeOf(B);
            case 'quiet'                    % the sound powers of the stages add
                x_ = 0;
                for j_ = 1:numel(O)
                    x_ = x_ + O{j_}.noise;
                end
                x_ = 10 * log10(x_);
            case 'cost'
                x_ = 0;                     % no cost is below 0: a bound that proves nothing
            otherwise
                x_ = -Inf;
        end
    end

    function x_ = sizeOf(B)
        switch q.size
            case 'length'
                x_ = B.L_g;
            case 'offset'
                x_ = B.offset;
                x_(isnan(x_)) = 0;
            otherwise
                x_ = B.D_z;
        end
    end

    function v = scoreOf(M)
        % The value of the goal from its measures, less being better.
        if strcmp(q.goal, 'mix')
            v = gbd.goal.mix(M, ref, q.weights);
        else
            v = goal.sense * M.(q.goal);
        end
    end

    function bad = refused(a_, B, O, limit)
        % Whether the bounds already break a condition.
        tol = 1 + 1e-12;
        bad = B.mass > limit * tol | B.D_z > q.D_max * tol | B.L_g > q.L_max * tol;
        if ~isnan(q.eta_min)
            bad = bad | bestCase('efficiency', a_, B, O, []) > (100 - q.eta_min) * tol;
        end
        bad = bad | isinf(B.mass) | B.refused;
    end

% ================================================================ a design

    function node = built(node, limit)
        % The node of a variant once its design is built, [] when it gives none within the
        % conditions; what is known of it is kept.
        if closed(node) || o.first && laterModule(node)
            node = [];
            return
        end
        if twice(node(4)) && ~any(strcmp(needs, 'mass')) && ~isKey(known, keyOf(node))
            [v_, m_] = closer(node(4), node(5), node(6), max(node(7), 1), limit);
            if v_ == Inf                        % -Inf: a goal without a bound, as the life without planets
                node = [];
                return
            end
            node([1, 2]) = [max(node(1), v_), max(node(2), m_)];
        end
        r_ = record(node);
        if ~r_.ok
            node = [];
            return
        end
        if ~within(node, r_, limit)
            node = [];
            return
        end
        if o.each                           % the ordinary search compares the shafts of the build
            node(1:3) = [max(node(1), worth(r_)), r_.mass, 4];
            keep(node);
        elseif ~isempty(r_.r)               % sized already, in the search of another step
            node([1, 2]) = [max(node(1), worth(r_)), r_.mass];
        else                                % the sizing may still make it lighter, but hardly its joint
            node(2) = node(2) + r_.joint;
            if node(2) > limit * (1 + 1e-12)
                note(node, 'mass', node(2), limit, limit / node(2));
                node = [];
            elseif isequal(cellstr(needs), {'mass'})
                node(1) = max(node(1), scoreOf(struct('mass', node(2))));
            end
        end
    end

    function tf = within(node, r_, limit)
        % Whether a design keeps the limits of its mass and size; the log has the one it does not.
        tf = true;
        conditions = {'mass', r_.mass, limit; 'D_max', r_.D_z, q.D_max; 'L_max', r_.L_g, q.L_max};
        conditions = conditions(1 + (~o.each && isempty(r_.r)):end, :);     % the mass once its shafts are sized
        for c_ = conditions.'
            if c_{2} > c_{3} * (1 + 1e-12)
                note(node, c_{1}, c_{2}, c_{3}, c_{3} / c_{2});
                tf = false;
                return
            end
        end
    end

    function v = worth(r_)
        % The value of a design as far as it is known, its bound where it is not measured.
        M = r_.M;
        for id = setdiff(needs, fieldnames(M))
            M.(id{1}) = r_.best.(id{1});
        end
        v = scoreOf(M);
    end

    function tf = closed(node)
        % Whether a stage of the node has failed on its own beside another stage already.
        a_ = node(4);
        tf = false;
        for j_ = 1:numel(A(a_).G)
            tf = tf || ~A(a_).G{j_}.ok(A(a_).X.P(node(5), j_), node(5 + j_));
        end
    end

    function tf = laterModule(node)
        % Whether a stage of the node takes a larger module than its teeth need (o.first).
        a_ = node(4);
        X = A(a_).X;
        p = A(a_).points(X.in, X.teeth(node(5)));
        tf = false;
        for j_ = 1:numel(p)
            r_ = X.P(node(5), j_);
            G = A(a_).G{j_};
            for i_ = find(G.ok(r_, :) & G.mn < G.mn(node(5 + j_)))
                if isempty(A(a_).made{j_}{r_, i_})
                    at_ = node;
                    at_(5 + j_) = i_;
                    st = stagesOf(at_);
                    s = gbd.arch.stage.variant(p(j_).t, p(j_).T, p(j_).n, X.in, st(j_), p(j_).n_lo);
                    if isempty(s)
                        [A(a_).G{j_}.ok(r_, i_), A(a_).open{j_}(r_, i_)] = deal(false);
                        continue
                    end
                    A(a_).made{j_}{r_, i_} = s;
                end
                if ~isnan(S.offset_min_mm) && strcmp(A(a_).code, 'M3') && j_ == numel(p)
                    at_ = node;             % its run goes up to the module that reaches the axis offset
                    at_(5 + j_) = i_;
                    if isempty(make(at_))
                        continue
                    end
                end
                tf = true;
                return
            end
        end
    end

    function node = measured(node, limit)
        % The node after its next step: its shafts sized, then the measures that take a
        % calculation of their own. Between the two it goes back into the queue.
        r_ = record(node);
        if isempty(r_.r)
            r_ = sizedOf(node, r_);
            if ~within(node, r_, limit)     % the shafts made it too heavy
                node(1) = Inf;
                return
            elseif holding && ~r_.r.holds   % conditions come before the goal
                note(node, 'sizing', NaN, NaN, 0);
                node(1) = Inf;
                return
            end
            node([1, 2]) = [max(node(1), worth(r_)), r_.mass];
            if ~isempty(full)
                return
            end
        end
        if ~isempty(setdiff(full, fieldnames(r_.M)))
            counts.measured = counts.measured + 1;
            spend(WORK.measure(node(4)));
            M = numbersOf(gbd.goal.measures(r_.r, full, mopt));
            for id = full
                r_.M.(id{1}) = M.(id{1});
            end
            known(keyOf(node)) = r_;
        end
        node(1:3) = [scoreOf(r_.M), r_.mass, 4];
        if isnan(node(1))
            note(node, 'measure', NaN, NaN, 0);
            node(1) = Inf;
        elseif ~isnan(q.eta_min) && 100 - r_.M.efficiency < q.eta_min
            note(node, 'eta_min', 100 - r_.M.efficiency, q.eta_min, (100 - r_.M.efficiency) / q.eta_min);
            node(1) = Inf;
        elseif ~isnan(q.life_min) && ~(r_.M.overhaul >= q.life_min)
            note(node, 'life_min', r_.M.overhaul, q.life_min, r_.M.overhaul / q.life_min);
            node(1) = Inf;
        end
        keep(node);
    end

    function r_ = sizedOf(node, r_)
        % What is known of a built design, with its shafts sized for every condition.
        [L, st] = make(node);
        a_ = node(4);
        in_ = A(a_).X.in;
        if ~isempty(A(a_).prop)
            in_.sized.prop = [L.prop.sh.d_o, L.prop.sh.d_i];
        end
        r_.r = gbd.size.candidate(A(a_).code, S, in_, L, st);
        L = r_.r.R.best;
        [r_.mass, r_.D_z, r_.L_g] = deal(L.mass.total, L.env.D_z, L.env.L_g);
        if ~isempty(o.prove)                % compared by its drawn parts, which may have smaller bolts
            r_.mass = gbd.arch.select.proofMass(A(a_).code, L, in_);
        end
        r_.M.mass = r_.mass;
        r_.M.size = sizeOf(struct('D_z', r_.D_z, 'L_g', r_.L_g, 'offset', L.key.offset));
        if any(strcmp(needs, 'margin'))     % the grid's one, less what tilt, clearance and oil take
            r_.M.margin = min(r_.M.margin, gbd.goal.reserve('design', r_.r));
        end
        if isfield(r_.best, 'overhaul')     % with the best bearings its shafts can take
            r_.best.overhaul = min(r_.best.overhaul, gbd.goal.lifeCeiling(r_.r, pct()));
        end
        known(keyOf(node)) = r_;
        counts.sized = counts.sized + 1;
        spend(WORK.sized(a_));
    end

    function keep(node)
        % The row of a measured design in ranked: the last that is known of it, with the value
        % Inf once a condition has refused it.
        key_ = keyOf(node);
        if ~isKey(rankedAt, key_)
            rankedAt(key_) = rankedAt.Count + 1;
            if rankedAt.Count > size(ranked, 1)     % room for as many again
                ranked = [ranked; Inf(size(ranked))];
            end
        elseif ranked(rankedAt(key_), 3) > node(3)  % an earlier mass step has checked it already
            return
        end
        ranked(rankedAt(key_), :) = node;           % Inf once refused
    end

    function node = checked(node)
        % The node after its next check, which each design has once: what it said holds for
        % the other mass steps too.
        key_ = sprintf('%s|%d', keyOf(node), node(3));
        if ~isKey(judged, key_)
            check = checks{node(3) - 3};
            if node(3) == 3 + numel(checks)
                counts.drawn = counts.drawn + 1;
                final(end + 1, :) = node;
            end
            [pass, value, why] = check(resultOf(node), node(1));
            if ~pass && any(strcmp(why.cause, o.quick))
                spend(WORK.quick);
            else
                spend(WORK.(named{node(3) - 3})(node(4)));
            end
            if pass && isnan(value)
                error('gbd:goal:check', 'A check gave no value.');
            elseif ~pass
                note(node, why.cause, why.value, why.limit, why.value / why.limit * strcmp(why.cause, 'dry_min'));
                value = Inf;
            elseif value < node(1)
                error('gbd:goal:check', 'A check may not make a design better: %g from %g.', value, node(1));
            end
            judged(key_) = value;
        end
        node([1, 3]) = [judged(key_), node(3) + 1];
        keep(node);
    end

    function r_ = record(node)
        % What is known of the design of a node, built the first time it is asked for.
        key = keyOf(node);
        if isKey(known, key)
            r_ = known(key);
            return
        end
        counts.built = counts.built + 1;
        spend(WORK.built(node(4)));
        [L, ~, why] = make(node);
        if ~isempty(why)
            if ~isfield(counts.refused, why{1})
                counts.refused.(why{1}) = 0;
            end
            counts.refused.(why{1}) = counts.refused.(why{1}) + 1;
        end
        r_ = struct('ok', ~isempty(L), 'mass', NaN, 'D_z', NaN, 'L_g', NaN, 'M', struct(), 'best', struct(), 'r', [], 'joint', 0);
        if r_.ok && o.each
            r_.L = L;
        end
        if r_.ok
            [r_.mass, r_.D_z, r_.L_g] = deal(L.mass.total, L.env.D_z, L.env.L_g);
            if ~o.each                      % what its bound leaves out: the bolts and flanges of the housing
                [c_, in_] = deal(A(node(4)).code, A(node(4)).X.in);     % no function of the share: it would copy A
                [w_, w0_] = deal(gbd.arch.layout.drawnMass(c_, L, in_, keepsLoad(c_)), gbd.arch.layout.drawnMass(c_, L, in_, 0));
                r_.joint = max(w_.total - w0_.total, 0);
            end
            B = struct('mass', r_.mass, 'D_z', r_.D_z, 'L_g', r_.L_g, 'offset', L.key.offset, 'loss', 0);
            O = cell(1, numel(A(node(4)).G));
            for j_ = 1:numel(O)
                O{j_} = rowOf(A(node(4)).G{j_}, A(node(4)).X.P(node(5), j_), node(5 + j_), true);
            end
            r_.M.mass = r_.mass;
            r_.M.size = sizeOf(B);
            for id = {'margin', 'quiet'}
                if any(strcmp(needs, id{1}))
                    r_.M.(id{1}) = bestCase(id{1}, node(4), B, O, []);
                end
            end
            for id = setdiff(needs, CHEAP)
                r_.best.(id{1}) = bestCase(id{1}, node(4), B, O, A(node(4)).X.N(node(5), :));
            end
        elseif numel(why) > 1 && isstruct(why{2})
            note(node, why{1}, why{2}.value, why{2}.limit, why{2}.margin);
        else
            note(node, why{1}, NaN, NaN, 0);
        end
        known(key) = r_;
    end

    function [L, st, why] = make(node)
        % The design of a node, with the stages of the sizing functions.
        a_ = node(4);
        X = A(a_).X;
        t = X.teeth(node(5));
        p = A(a_).points(X.in, t);
        st = stagesOf(node);
        s = cell(1, numel(p));
        L = [];
        for j_ = 1:numel(p)
            at_ = [X.P(node(5), j_), node(5 + j_)];
            s{j_} = A(a_).made{j_}{at_(1), at_(2)};
            if isempty(s{j_})
                w_ = struct('cause', 'refused', 'reading', []);
                if o.each                   % nobody asks why: the reason takes time of its own
                    s{j_} = gbd.arch.stage.variant(p(j_).t, p(j_).T, p(j_).n, X.in, st(j_), p(j_).n_lo);
                else
                    [s{j_}, w_] = gbd.arch.stage.variant(p(j_).t, p(j_).T, p(j_).n, X.in, st(j_), p(j_).n_lo);
                end
                if isempty(s{j_})           % it fails beside every other stage too: closed
                    why = {sprintf('stage%d_%s', j_, w_.cause), w_.reading};
                    [A(a_).G{j_}.ok(at_(1), at_(2)), A(a_).open{j_}(at_(1), at_(2))] = deal(false);
                    return
                end
                A(a_).made{j_}{at_(1), at_(2)} = s{j_};
            end
        end
        [L, why] = A(a_).build(X.in, t, s, S.offset_min_mm);
        if ~isempty(L) && ~isnan(S.offset_min_mm) && ~isnan(L.key.offset) && L.key.offset < S.offset_min_mm
            why = {'offset', struct('value', L.key.offset, 'limit', S.offset_min_mm, ...
                'margin', L.key.offset / S.offset_min_mm)};
            L = [];
        elseif ~isempty(L) && any(L.key.v > L.key.v_max)
            [~, j_] = max(L.key.v ./ L.key.v_max);
            why = {'speed', struct('value', L.key.v(j_), 'limit', L.key.v_max(j_), ...
                'margin', L.key.v_max(j_) / L.key.v(j_))};
            L = [];
        elseif ~isempty(L) && ~isempty(A(a_).prop)
            [L, why] = roomy(node, L, t, s);
        end
    end

    function [L, why] = roomy(node, L, t, s)
        % The design L when the hub of its last carrier has room for the propeller shaft its bearings
        % need, built with the thinner of these shafts where only that one fits; otherwise [].
        a_ = node(4);
        why = {};
        in_ = A(a_).X.in;
        k_ = gbd.size.withProp(L, in_, A(a_).prop);
        if k_ == 0
            [L, why] = deal([], {'hub'});
            if ~strcmp(A(a_).code, 'M2')    % the room is that of the last stage, beside every other one
                at_ = [A(a_).X.P(node(5), numel(s)), node(5 + numel(s))];
                [A(a_).G{end}.ok(at_(1), at_(2)), A(a_).open{end}(at_(1), at_(2))] = deal(false);
            end
        elseif k_ > 1
            in_.sized.prop = A(a_).prop(k_, :);
            [L, why] = A(a_).build(in_, t, s, S.offset_min_mm);
        end
    end

    function st = stagesOf(node)
        G = A(node(4)).G;
        K = o.KHb;
        if isempty(K)
            K = A(node(4)).X.in.f.KHb;
        end
        st = struct('mn', {}, 'psi', {}, 'KHb', {});
        for j_ = 1:numel(G)
            st(j_) = struct('mn', G{j_}.mn(node(5 + j_)), 'psi', G{j_}.psi(node(5 + j_)), 'KHb', K);
        end
    end

    function r = resultOf(node)
        % The design of a node with its sized shafts, in the form of a run result.
        r_ = record(node);
        if isempty(r_.r)
            r_ = sizedOf(node, r_);
        end
        r = r_.r;
    end

    function note(node, cause, value, limit, margin)
        % An entry of the log. The list of all designs (each) goes without it.
        if o.each
            return
        end
        a_ = node(4);
        key = [keyOf(node) cause];
        if isKey(known, key)
            return                          % seen at an earlier mass step
        end
        known(key) = true;
        lost{end + 1} = struct('arch', A(a_).code, 'teeth', A(a_).X.teeth(node(5)), 'stage', stagesOf(node), ...
            'bound', node(1), 'cause', cause, 'value', value, 'limit', limit, 'margin', margin);
    end

    function d = present(roles, w, proven)
        % A design as the result shows it, with every measure. One design may be the best of several
        % mass steps, and the measures take seconds: they are calculated once.
        key = 'show|0';
        if ~isempty(w) && w.a > 0
            key = ['show|' keyOf([0 0 0 w.a w.k w.i])];
        end
        if ~isKey(known, key)
            [r, choice, st] = deal(low.r, low.choice, low.stage);
            if ~strcmp(key, 'show|0')
                r = resultOf([w.value, 0, 0, w.a, w.k, w.i]);
                st = r.R.in.stage;
                choice = gbd.arch.choice(res, r.R.best, q.goal, 'Stage', st, 'Arch', r.arch);
            end
            known(key) = struct('r', r, 'choice', {choice}, 'stage', st, 'M', gbd.goal.measures(r, shownIds, mopt));
        end
        shown = known(key);
        [r, choice, st, M] = deal(shown.r, shown.choice, shown.stage, shown.M);
        x_ = numbersOf(M);
        for id = setdiff(needs, fieldnames(x_))
            x_.(id{1}) = NaN;
        end
        [score, parts] = deal(NaN, []);
        if strcmp(q.goal, 'mix')
            [score, parts] = gbd.goal.mix(x_, ref, q.weights);
            value = score;
        else
            value = x_.(q.goal);
        end
        d = struct('roles', {roles}, 'is_reference', isempty(w) || w.a == 0, 'arch', r.arch, 'choice', choice, 'L', r.R.best, 'in', r.R.in, 'stage', st, ...
            'value', value, 'mass', r.R.best.mass.total, 'M', M, 'score', score, 'parts', parts, ...
            'proven', proven, 'dry', dryOf(r), 'stand_in', ~isempty(w) && isequal(w, stand));
    end

    function say(what, share)
        if ~isempty(o.Progress)
            o.Progress(what, share);
        end
    end
end

% ---------------------------------------------------------------- without the queue

function p = pct()
% The percentage of gearboxes the overhaul period is given for.
persistent kept
if isempty(kept)
    kept = gbd.maint.reliability().proposed;
end
p = kept;
end

function s = roleOf(pct)
% The role of the best design at a mass step.
s = sprintf('step_%g', pct);
if isinf(pct)
    s = 'step_free';
end
end

function key = keyOf(node)
key = sprintf('%d|%d|%d|%d', node(4:7));
end

function x = numbersOf(M)
% The values of the measures alone.
x = structfun(@(m) m.value, M, 'UniformOutput', false);
end

function codes = codesOf(res, only)
% The architectures to search: those the run searched, or the ones asked for among them.
codes = {res.arch};
if ~isempty(res.candidates)
    codes = {res.candidates(~ismember({res.candidates.status}, {'screened', 'not_requested'})).code};
end
if ~isempty(only)
    codes = codes(ismember(codes, cellstr(only)));
end
end

function d = propOf(res, code, each)
% The diameters of the propeller shaft that every design of a coaxial arrangement gets, [d_o d_i]
% [mm]: no gear loads this shaft, so what the design of the run needs for its bearings and its
% spline, each design needs. [] where a design has its own: with a gear on the shaft, and where a
% natural frequency or the temperatures of the design asked for the diameter.
d = [];
if each                                     % the run itself is being searched: no design yet
    return
end
k = find(strcmp({res.candidates.code}, code), 1);
if isempty(k) || ~any(strcmp(code, {'M1', 'M2', 'M4'})) || ~isfield(res.candidates(k).R, 'sized')
    return
end
z = res.candidates(k).R.sized;
if isempty(z.table) || z.rounds > 1 && ~isnan(z.torsion(1))
    return
end
T = z.table(strcmp({z.table.key}, 'prop'));
if ~isempty(T) && ~isequal(T.from, T.to) && ~any(ismember(T.causes, {'torsion', 'heat'}))
    d = T.to;
end
end

function share = keepsLoad(code)
% The part of its load that the joint of the housing keeps at least when the sizing gives the shafts
% their final sections, which move the bearings a little. Measured on the designs sized for six engines:
% at least 0.996 in M1, whose propeller shaft carries no gear, and 0.877 in M3.
share = 0.99;
if any(strcmp(code, {'M0', 'M3'}))
    share = 0.85;
end
end

function A = spaceOf(c, S, o, needs, res, d)
% The space of an architecture with every variant of its stages, and of these what the goals
% needs ask for. Its field in has the inputs of the bounds: with the lightest propeller shaft
% (leanProp), while the inputs of X build the designs. In a search of the run itself (o.each) both
% are the same, as it compares the shafts of the build. d: the sections of the propeller shaft that
% every design needs (gbd.size.propSections), here for a search of the run; the first is built with.
opened = @() [];                                   % this takes some seconds: a word between its parts
if ~isempty(o.Progress) && (o.each || ~isempty(o.prove))
    opened = @() o.Progress('each', 0);
end
X = c.space(S);
if isfield(S, 'only_teeth')
    X = gbd.goal.withTeeth(X, S.only_teeth);
end
opened();
if nargin < 6
    d = zeros(0, 2);
end
prop = propOf(res, c.code, o.each);
if ~isempty(prop)
    d = [prop; thinnest(res, c.code, S)];
    opened();
end
if ~isempty(d)
    X.in.sized.prop = d(1, :);
end
in = X.in;
other = zeros(0, 2);
if ~o.each && any(strcmp(c.code, {'M1', 'M2', 'M4'}))
    [prop, other] = leanProp(c.code, S, X.in, res.candidates(strcmp({res.candidates.code}, c.code)));
    if ~isempty(prop)
        in.sized.prop = prop;
    end
end
K = size(X.P, 1);
P_MC = X.in.P;
if isfield(S, 'P_MC_kW') && isfinite(S.P_MC_kW)
    P_MC = 1000 * S.P_MC_kW;
end
oil = gbd.calc.efficiency.conditions();
if any(cellfun(@(s) strcmp(s.kind, 'planetary'), X.stages))
    oil = gbd.calc.efficiency.conditions(X.in);
end
G = cell(1, numel(X.stages));
made = G;
widths = o.widths;
if isempty(widths)
    widths = gbd.arch.stage.widths(S);
end
for j = 1:numel(G)
    st = X.stages{j};
    [st.share, st.sized] = deal(P_MC / X.in.P, ~o.each);
    how = struct('modules', o.modules, 'widths', widths, 'KHb', o.KHb, ...
        'v_max', st.v_max, 'oil', oil, 'reserve', any(strcmp(needs, 'margin')));
    G{j} = gbd.goal.grid(in, st, how);
    if j == 1 && any(strcmp(c.code, {'M0', 'M1'})) && ~isnan(S.offset_min_mm)
        G{j}.ok = G{j}.ok & G{j}.a >= S.offset_min_mm * (1 - 1e-12);    % its centre distance is the axis offset
    end
    opened();
    made{j} = cell(size(G{j}.ok));
    if any(strcmp(needs, 'quiet'))
        G{j}.noise = gbd.goal.stageNoise(X.in, st, G{j}, gbd.calc.noise.point(X.in, P_MC));
    end
end
for p = other.'                             % another propeller shaft may be the lightest beside some last stages
    y = in;
    y.sized.prop = p.';
    G{end}.mass = min(G{end}.mass, withProp(c.code, in, y, X.u(1), G, gbd.goal.grid(y, st, how)));
end
if ~o.each
    for j = 1:numel(G)
        G{j}.pockets = pocketsOf(G{j}, in);
    end
end
x = gbd.goal.shaftFloor(c.code, in, X.u);
x.lean = ~o.each;
if isfield(X, 'phase')
    x.phase = X.phase;
end
if o.each
    P_prop = gbd.goal.propLoss(gbd.arch.layout.forShaft(X.in, 'prop'), P_MC / X.in.P, oil.nu);
else
    P_prop = gbd.goal.propLoss(c.space(S).in, P_MC / X.in.P, oil.nu, true);
end
x.oil = [];
if o.losses                                        % the losses take a third of the time of a bound of M3
    x.oil = struct('nu', oil.nu, 'share', P_MC / X.in.P);
end
if ~isnan(S.offset_min_mm)
    x.e_min = S.offset_min_mm;
end
sized = true(K, 1);
if ~isempty(o.keep)
    sized = reshape(o.keep(c.code, X), K, 1);
end
group = cell(K, 1);
for k = 1:K
    group{k} = sprintf('%d ', X.N(k, :));
end
A = struct('code', c.code, 'X', X, 'G', {G}, 'x', x, 'K', K, 'sized', sized, 'group', {group}, 'build', c.build, ...
    'points', c.points, 'P_MC', P_MC, 'made', {made}, 'P_prop', P_prop, 'in', in, ...
    'paired', false(K, 1), 'pairs', zeros(0, 3), ...    % the bounds by modules (byModules)
    'prop', d);
end

function d = thinnest(res, code, S)
% The thinnest propeller shaft at which its conditions hold, a row [d_o d_i] [mm], from the design of
% the run; without rows when there is none.
R = res.candidates(strcmp({res.candidates.code}, code)).R;
d = gbd.size.propSections(code, S, R.in, R.best, @(x) R.best);
d = d(2:end, :);
end

function m = withProp(code, in, y, u, G, H)
% The masses of the last stage [kg] that stand for its designs with the propeller shaft of the inputs y
% instead of that of in, for which G has the stages; H is the last stage with that of y. The housing may
% be as wide as this stage or as the widest other one: what a shaft makes lighter goes with its width.
m = Inf(size(H.mass));
at = reshape(find(isfinite(G{end}.mass) & isfinite(H.mass) & H.ok), [], 1);
if isempty(at)
    return
end
[o, p] = deal(cell(1, numel(G)));
wide = NaN;
if numel(G) > 1
    k = find(G{1}.ok & isfinite(G{1}.mass), 1);
    if isempty(k)
        return
    end
    [row, col] = ind2sub(size(G{1}.ok), k);
    o{1} = rowOf(G{1}, row, col, true);
    p{1} = o{1};
    wide = [0, max(G{1}.D(G{1}.ok))];
end
[row, col] = ind2sub(size(H.ok), at);
o{end} = rowOf(G{end}, row.', col.', true);
p{end} = rowOf(H, row.', col.', true);
[x, z] = deal(gbd.goal.shaftFloor(code, in, u), gbd.goal.shaftFloor(code, y, u));
less = Inf(size(at));
for D = wide
    if numel(G) > 1
        [o{1}.D, p{1}.D] = deal(D);
    end
    more = gbd.goal.bound(code, y, z, p, true).mass - gbd.goal.bound(code, in, x, o, true).mass;
    less = min(less, more);
end
m(at) = o{end}.mass + less;
end

function m = pocketsOf(G, in)
% What the pockets of a wheel or a sun can grow by on the thinnest shaft gbd.size.shafts may give it [kg]:
% the bounds of many options count the bore alone.
r = gbd.arch.layout.drawnRules(in);
if isfield(G, 'ds')
    [d, bore] = deal(G.ds, G.d_sun);
else
    [d, bore] = deal(G.da2 - 2 * G.mn, G.bore2);
end
disc = @(b) gbd.arch.layout.gearVolume(d, G.mn, G.b, b, r) + pi / 4 * b.^2 .* G.b;
m = in.rho_steel * max(disc(bore) - disc(bore - in.shaft_step * thinner(bore, in)), 0);
m(isnan(m)) = 0;
end

function m = leastMass(G)
% What the gears of the variants of a stage weigh at least [kg].
m = G.mass;
if isfield(G, 'pockets')
    m = m - G.pockets;
end
end

function o = leastOf(G, ok, rows, whole)
% The best value of each field over the variants of a stage that can stand, for the tooth
% sets rows; Inf, or 0 for the reserve and the life, for a stage without one. whole true leaves the
% masses as they are, without what their pockets can still grow by.
o = struct();
if nargin < 4 || ~whole
    G.mass = leastMass(G);
end
for f = {'mass', 'b', 'D', 't_c', 'a', 'da1', 'da2', 'loss', 'd_in', 'd_mid', 'ds', 'd_sun', 'bore1', 'bore2', 'M_in', 'M_mid', ...
        'Ft', 'noise'}
    if isfield(G, f{1})
        x = G.(f{1});
        x(~ok) = Inf;
        x = min(x, [], 2);
        o.(f{1}) = x(rows);
    end
end
mn = repmat(G.mn, size(ok, 1), 1);
mn(~ok) = Inf;
mn = min(mn, [], 2);
o.mn = mn(rows);
for f = {'k', 'L10'}
    x = G.(f{1});
    x(~ok) = 0;
    x = max(x, [], 2);
    o.(f{1}) = x(rows);
end
end

function o = rowOf(G, row, idx, column)
% The variants idx of a stage, as a column or a row; row is its row in the grid, one for all
% of them or one for each.
o = struct();
at = sub2ind(size(G.mass), row + zeros(size(idx)), idx);
for f = {'mass', 'b', 'D', 't_c', 'a', 'da1', 'da2', 'loss', 'd_in', 'd_mid', 'ds', 'd_sun', 'bore1', 'bore2', 'M_in', 'M_mid', 'Ft', 'k', 'L10', ...
        'noise'}
    if isfield(G, f{1})
        o.(f{1}) = shaped(G.(f{1})(at), column);
    end
end
o.mn = shaped(G.mn(idx), column);
end

function x = shaped(x, column)
x = reshape(x, 1, []);
if column
    x = x.';
end
end
