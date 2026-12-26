function K = chain(D, L, C, S)
%CHAIN Why one result differs from another: the causes in their order, each with its proof.
%   K = gbd.diff.chain(D, L, C)
%   K = gbd.diff.chain(D, L, C, S)
%
%   D is the comparison of the two results (gbd.diff.compare), L the arrows of both traces
%   ([gbd.diff.links(a), gbd.diff.links(b)]), C the counter trials (gbd.diff.counterTrial)
%   and S the shares of the inputs (gbd.diff.shares; [] or left out when they were not
%   computed). K is a 1xN struct array, the links of the chain from the inputs to the mass,
%   with the fields
%     kind      what the link says: 'inputs', 'idle' (an input without effect), 'load',
%               'architecture', 'old' (the old gearbox in the new conditions), 'choice' (why
%               the new one was chosen), 'stage', 'shafts', 'mass', 'shares', 'efficiency',
%               'limit' (the check nearest to its limit), 'none' (no design)
%     proof     what it rests on: 'inputs' (the values entered), 'formula' (a computed
%               parameter with one input changed at a time), 'trace' (arrows of the
%               traces), 'trial' (a counter trial), 'search' (the designs and the rule of
%               the search), 'runs' (the shares), 'result' (the two results side by side)
%     arrows    indices into L of the arrows it rests on whose value differs, [] for none
%     about     what it is about: the id of an input, a derived value, a trace step or a part
%     text_tr, text_en   short plain sentences in the words of the app, which address nobody,
%               so that a page and a document can both show them; a term is explained in the
%               link that uses it first
%   A link claims a cause only where one of these proofs carries it: when several inputs
%   change a value together, it says so and gives what each does alone; when none does it
%   alone, it says that too. The texts come from data/strings/diffwords.csv.

if nargin < 4
    S = [];
end
K = none();
own = D.inputs(strcmp({D.inputs.kind}, 'input'));
moved = movedArrows(L, D);
D.idle = idleReasons(own, D, C);            % per input why it changes nothing, '' for the others
K = [K, inputLinks(own), originLinks(own, D.origins), idleLinks(own, D, C)];
if isempty(own)
    K(end + 1) = link('inputs', 'inputs', [], '', say('no_input'));
end
K = [K, loadLinks(D, own, L, moved)];
switch D.verdict
    case 'failed'
        K = explained([K, failedLinks(D, C, own)]);
        return
    case 'architecture'
        K = [K, architectureLinks(D, own)];
        K = [K, oldLinks(D, C, own)];
    otherwise
        K = [K, oldLinks(D, C, own), choiceLinks(D, C)];
end
if strcmp(D.verdict, 'design')
    K = [K, stageLinks(D, L, moved), shaftLinks(D, C, L, moved)];
end
K = explained([K, massLinks(D, L, moved, own, C, S), limitLinks(D)]);
end

% ---------------------------------------------------------------- the inputs

function K = originLinks(own, O)
% The engine values whose source changed while the value stayed, in one sentence: the design
% does not follow from them, but how far it can be trusted does.
K = none();
O = O(~ismember({O.id}, {own.id}));
if isempty(O)
    return
end
if numel(O) > 3
    text = say('in_origins', numel(O));
else
    text = {'', ''};
    for x = O
        text = joined(text, say('in_origin', {gbd.ui.upperFirst(x.name_tr, 'tr'), x.name_en}, ...
            {gbd.lib.originName(x.origin_a, 'tr'), gbd.lib.originName(x.origin_a, 'en')}, ...
            {gbd.lib.originName(x.origin_b, 'tr'), gbd.lib.originName(x.origin_b, 'en')}));
    end
end
K(end + 1) = link('inputs', 'inputs', [], '', text);
end

function K = inputLinks(own)
% What the user changed, one sentence per input. Of many inputs, as another engine brings
% them, those the load follows from are named and the others counted.
K = none();
if isempty(own)
    return
end
text = {'', ''};
told = own;
if numel(own) > 4
    told = own(ismember({own.id}, {'engine_id', 'P_TO_kW', 'flat_pct', 'T_lim_Nm', 'n_out_rpm', 'n_prop_rpm'}));
end
for x = told
    label = labelOf(x);
    if strcmp(x.id, 'engine_id')
        t = say('in_engine', valueWords(x, x.a), valueWords(x, x.b));
    elseif isBlank(x.a)
        t = say('in_given', label, valueWords(x, x.b));
    elseif isBlank(x.b)
        t = say('in_removed', label, valueWords(x, x.a));
    elseif isnan(x.change)
        t = say('in_other', label, valueWords(x, x.a), valueWords(x, x.b));
    else
        t = say(['in_' direction(x.change)], label, percent(x.change), valueWords(x, x.a), valueWords(x, x.b));
    end
    text = joined(text, t);
end
if isempty(told)
    text = say('in_many', num(numel(own)));
elseif numel(told) < numel(own)
    text = joined(text, say('in_more', num(numel(own) - numel(told))));
end
K = link('inputs', 'inputs', [], strjoin({own.id}, ' '), text);
end

function K = idleLinks(own, D, C)
% The inputs that change nothing, those of one reason together, and those that at least
% change no check of the old gearbox.
K = none();
proofs = struct('P_MC', 'trace', 'unread', 'trace', 'flat', 'formula', 'same', 'formula', 'alone', 'trial');
for f = reshape(fieldnames(proofs), 1, [])
    x = own(strcmp(D.idle, f{1}));
    if isscalar(x)
        t = say(['idle_' f{1}], labelOf(x));
    elseif ~isempty(x)
        t = say(['idle_' f{1} '_many'], listed(x));
    else
        continue
    end
    if strcmp(f{1}, 'alone') && numel(x) > 1 && all(~strcmp(D.idle, '')) && ~near([C.forward.checks.value], ...
            [C.own.checks.value])           % no other input acts, and yet the checks moved
        t = joined(t, say('idle_alone_joint'));
    end
    if strcmp(f{1}, 'alone') && any(strcmp(D.verdict, {'design', 'architecture'}))
        t = joined(t, say('idle_alone_may'));       % the search reads it all the same
    end
    K(end + 1) = link('idle', proofs.(f{1}), [], strjoin({x.id}, ' '), t); %#ok<AGROW>
end
end

function why = idleReasons(own, D, C)
% Why each input changes nothing, '' for one that does or may do something:
%   'unread'   no step of either run reads it (gbd.arch.unusedInputs)
%   'P_MC'     the power only the losses are calculated at
%   'flat'     it only bounds a flat rating, and neither run has one
%   'same'     another one that leaves every value the sizing reads (gbd.diff.sameSizing)
%   'alone'    the sizing reads it, but its own trial leaves every check, the ratio and the
%              rules of the old gearbox as they were
% The first four rest on the values the sizing reads: they hold only where the input alone
% leaves them all as they were. The maximum continuous power is one of them only while no
% mission is the whole life at it, the take-off mass only while the 1P moment does not come
% from it.
why = repmat({''}, 1, numel(own));
flat = {'dT_hot_C', 'h_TO_m', 'T_corner_C', 'P_req_kW'};
free = isBlank(valueIn(D.a, 'flat_pct')) && isBlank(valueIn(D.b, 'flat_pct'));
for k = 1:numel(own)
    id = own(k).id;
    if any(strcmp(id, {'engine_id', 'architecture', 'axis_layout', 'prop_rotation'}))
        continue                            % the name of the engine, and what the screening answers
    end
    if goalActs(own(k), D)
        continue                            % it decides which design is taken
    end
    if ~unreadByTheSizing(own(k), D)
        if leavesAll(id, C)
            why{k} = 'alone';
        end
    elseif any(strcmp(id, gbd.arch.unusedInputs(D.a.params))) && any(strcmp(id, gbd.arch.unusedInputs(D.b.params)))
        why{k} = 'unread';
    elseif strcmp(id, 'P_MC_kW')
        why{k} = 'P_MC';
    elseif any(strcmp(id, flat)) && free
        why{k} = 'flat';
    else
        why{k} = 'same';
    end
end
end

function tf = goalActs(x, D)
% The input x alone asks the search for another goal or condition in the old or the new inputs.
tf = false;
for pair = {D.a.params, x.b; D.b.params, x.a}'
    S = pair{1};
    if (strcmp(x.id, 'objective') || startsWith(x.id, 'goal_')) && isfield(S, x.id)
        S.(x.id) = pair{2};
        tf = tf || ~isequaln(asked(pair{1}), asked(S));
    end
end
end

function q = asked(S)
% What the search is asked for, without what its goal does not read.
q = gbd.goal.spec(S);
goals = {q.goal};
if strcmp(q.goal, 'mix')
    goals = fieldnames(q.weights);
else
    q.weights = struct();
end
if ~any(strcmp(goals, 'size'))
    q.size = '';
end
if strcmp(q.goal, 'mass')
    q.mass_pct = Inf;
end
end

function tf = unreadByTheSizing(x, D)
% The input x alone, changed in the old inputs and changed back in the new ones, leaves
% every value the sizing reads as it was.
tf = false;
for pair = {D.a.params, x.b; D.b.params, x.a}'
    S = pair{1};
    if isempty(pair{2}) || ~isfield(S, x.id)
        return
    end
    S.(x.id) = pair{2};
    try
        S = gbd.params.derive(S);
    catch
        return
    end
    if ~gbd.diff.sameSizing(pair{1}, S)
        return
    end
end
tf = true;
end

function tf = leavesAll(id, C)
% The trial of the old gearbox with the input id alone changed gives every value it had.
tf = false;
if ~C.forward.ok || ~any(strcmp({C.alone.id}, id))
    return
end
t = C.alone(strcmp({C.alone.id}, id)).trial;
o = C.own;
if ~t.ok
    return
end
tf = numel(t.checks) == numel(o.checks) && near([t.checks.value], [o.checks.value]) ...
    && near([t.checks.limit], [o.checks.limit]) && near(t.ratio.target, o.ratio.target) ...
    && isequaln({t.rules.wants}, {o.rules.wants});
end

% ---------------------------------------------------------------- the loads

function K = loadLinks(D, own, L, moved)
% The torque of the input shaft, the ratio and the torque of the propeller shaft: how they
% moved and which inputs move them, each tried alone in their formulas.
K = none();
if isempty(own) || isBlank(valueIn(D.a, 'T_design_Nm')) || isBlank(valueIn(D.b, 'T_design_Nm'))
    return
end
one = aloneValues(D, own);
[Ta, Tb] = deal(D.a.params.T_design_Nm, D.b.params.T_design_Nm);
into = @(step, others) find(moved & strcmp({L.to}, step) & ~ismember({L.name}, others));
if ~near(Ta, Tb)
    [x, y] = apart(Ta, Tb);
    t = say(['torque_' direction(Tb - Ta)], percent((Tb - Ta) / Ta), x, y);
    if near(valueIn(D.b, 'T_lim_rated_Nm'), Tb) && ~near(valueIn(D.b, 'T_TO_Nm'), Tb)
        t = joined(t, say('torque_by_limit'));
    else
        t = joined(t, say('torque_by_power'));
    end
    t = joined(t, causes(one, 'T', Ta, Tb, own, 'torque'));
    K(end + 1) = link('load', 'formula', into('derived.torque', {'n_prop', 'K_tr'}), 'T_design', t);
elseif any(ismember({own.id}, {'P_TO_kW', 'n_out_rpm', 'flat_pct'}))
    limit = valueIn(D.b, 'T_lim_rated_Nm');
    if ~isBlank(limit) && near(limit, Tb)   % the certified limit is above the take-off torque
        K(end + 1) = link('load', 'formula', [], 'T_design', say('torque_limit', num(Tb)));
    else
        K(end + 1) = link('load', 'formula', [], 'T_design', say('torque_same', num(Tb)));
    end
end
ratio = @(p) p.n_out_rpm / p.n_prop_rpm;
[ia, ib] = deal(ratio(D.a.params), ratio(D.b.params));
if ~near(ia, ib)
    [x, y] = apart(ia, ib, 4);              % the tolerance of the ratio is 0.5 %
    t = joined(say('ratio', x, y), causes(one, 'i', ia, ib, own, 'ratio'));
    K(end + 1) = link('load', 'formula', into('derived.ratio', {}), 'i_target', t);
end
[Pa, Pb] = deal(Ta * ia, Tb * ib);
if ~near(ia, ib) && ~near(Pa, Pb)
    [x, y] = apart(Pa, Pb);
    t = joined(say(['prop_torque_' direction(Pb - Pa)], percent((Pb - Pa) / Pa), x, y), ...
        causes(one, 'Tp', Pa, Pb, own, 'prop_torque'));
    K(end + 1) = link('load', 'formula', into('derived.torque', {'K_tr'}), 'T_prop,design', t);
end
end

function V = aloneValues(D, own)
% The torque, the ratio and the propeller torque of the old inputs with one input changed.
V = reshape(struct('id', {own.id}, 'T', NaN, 'i', NaN, 'Tp', NaN), 1, []);
for k = 1:numel(own)
    P = D.a.params;
    P.(own(k).id) = own(k).b;
    if isempty(own(k).b)
        continue
    end
    P = gbd.params.derive(P);
    [V(k).T, V(k).i] = deal(P.T_design_Nm, P.n_out_rpm / P.n_prop_rpm);
    V(k).Tp = V(k).T * V(k).i;
end
end

function t = causes(V, field, a, b, own, what)
% The inputs that move a value from a to b: one is the only one that moves it, one of several
% makes the whole change alone, several make it together (with what each does alone), or none
% moves it alone.
moves = arrayfun(@(v) isfinite(v.(field)) && ~near(v.(field), a), V);
whole = arrayfun(@(v) near(v.(field), b), V);
if nnz(moves) == 1 && any(whole)
    t = say('cause_one', lowerLabel(own(moves)));
elseif nnz(whole) == 1
    t = say('cause_whole', lowerLabel(own(whole)));
elseif ~any(moves)
    t = say('cause_joint');
else
    t = say('cause_many');
    for k = find(moves)
        change = (V(k).(field) - a) / a;
        t = joined(t, cap(say(['alone_' direction(change)], lowerLabel(own(k)), say(['what_' what]), percent(change))));
    end
end
end

% ---------------------------------------------------------------- the old gearbox in the new conditions

function K = oldLinks(D, C, own)
% What becomes of the old gearbox, unchanged, in the new conditions.
K = none();
t = C.forward;
if ~t.ok || strcmp(D.verdict, 'identical')
    return
end
stages = numel(D.a.design.stages);
if t.passes
    if strcmp(candidate(D.b, D.arch{1}).status, 'screened')
        K = link('old', 'trial', [], 'gearbox', say('old_strong_out'));
    elseif strcmp(D.verdict, 'failed')          % the message of the run names what is in the way
        K = link('old', 'trial', [], 'gearbox', say('old_strong'));
    elseif ~strcmp(D.verdict, 'margins')
        K = link('old', 'trial', [], 'gearbox', say('old_passes'));
    end
    return
end
text = say('old_tried');
fits = {'', ''};
if ~t.ratio.ok
    [i, target] = apart(t.ratio.i, t.ratio.target, 4);
    x = joined(say('old_ratio', i, target, percent(t.ratio.err), percent(t.ratio.tol)), ...
        blame(D, C, own, @(q) ~q.ratio.ok));
    K(end + 1) = link('old', 'trial', [], 'ratio', joined(text, x));
    text = {'', ''};
end
for r = t.rules(~[t.rules.ok])
    x = ruleText(r);
    if strcmp(r.id, 'planet_bearing')
        [bad, fits] = otherBearing(t.other, stages);
        x = joined(x, bad);
    end
    K(end + 1) = link('old', 'trial', [], r.id, joined(text, x)); %#ok<AGROW>
    text = {'', ''};
end
bad = t.checks(t.failed);                   % the furthest from its limit first
for s = reshape(unique({bad.step}, 'stable'), 1, [])
    c = bad(strcmp({bad.step}, s{1}));
    x = checkText(c(1), stages, '');
    if numel(c) == 2
        x = joined(x, say('old_more_one'));
    elseif numel(c) > 2
        x = joined(x, say('old_more', num(numel(c) - 1)));
    end
    x = joined(x, blame(D, C, own, @(q) failsIn(q, c(1))));
    K(end + 1) = link('old', 'trial', [], [c(1).step '|' c(1).name], joined(text, x)); %#ok<AGROW>
    text = {'', ''};
end
K(end) = withText(K(end), say('old_out'));
if ~isempty([fits{:}])                      % no fault: it stands after the conclusion
    K(end) = withText(K(end), fits);
end
end

function tf = failsIn(t, c)
% The check c fails in the trial t.
tf = false;
if t.ok
    x = t.checks(strcmp({t.checks.step}, c.step) & strcmp({t.checks.name}, c.name));
    tf = ~isempty(x) && ~x(1).pass;
end
end

function t = blame(D, C, own, fails)
% Which of several changed inputs is enough for the failure on its own.
t = {'', ''};
if nnz(acts(own, D)) < 2
    return
end
enough = arrayfun(@(a) a.trial.ok && fails(a.trial), C.alone);
ids = {C.alone(enough).id};
if isscalar(ids)
    t = cap(say('blame_one', lowerLabel(own(strcmp({own.id}, ids{1})))));
elseif isempty(ids)
    t = say('blame_joint');
else
    t = say('blame_each', listed(own(ismember({own.id}, ids))));
end
end

function t = ruleText(r)
% What the new inputs ask that the old gearbox does not have.
switch r.id
    case 'planet_counts'
        bad = r.has(~ismember(r.has, r.wants));
        key = 'rule_planet_counts';
        if numel(r.has) > 1                 % one of its two stages has the count that is out
            key = 'rule_planet_counts_stage';
        end
        t = say(key, rowText(bad), rowText(r.wants));
    case 'm_min_mm'
        t = say('rule_m_min_mm', num(r.has), num(r.wants));
    case {'face_width_ratio', 'planet_rim_m', 'ring_rim_m', 'web_ratio', 'offset_min_mm', 'span_stage_mm', 'span_prop_mm'}
        t = say(['rule_' r.id], num(r.has), num(r.wants));
    case 'planet_bearing'
        t = say(['rule_bearing_' r.wants]);
    otherwise
        t = say(['rule_tooth_' r.wants]);
end
end

function [t, fits] = otherBearing(other, stages)
% What a planet bearing of the other kind does at the teeth and modules of the old gearbox:
% the checks it fails, or that it passes them all.
[t, fits] = deal({'', ''});
for c = other(~[other.ok])
    t = joined(t, checkText(c, stages, '_same'));
end
if all([other.ok])
    fits = say('bearing_fits');
end
end

% ---------------------------------------------------------------- why the new one was chosen

function K = choiceLinks(D, C)
% The rule of the search with its numbers: the new design against the old one, or against
% what the search made of the old teeth, and the same in the old conditions.
K = none();
if ~C.forward.ok
    return
end
sameTeeth = isequal(teeth(D.a), teeth(D.b));
new = struct('mass', D.masses(end).b, 'err', D.b.design.ratio_err);
old = struct('mass', D.masses(end).a, 'err', D.a.design.ratio_err);
if any(strcmp(D.verdict, {'identical', 'margins'}))
    if strcmp(D.verdict, 'margins')
        K = link('choice', 'trial', [], 'gearbox', say('kept'));
    end
    return
end
t = {'', ''};                               % what follows holds between the lightest designs of two searches
for way = {'picked', 'took'; 'chosen', 'taken'}
    is = strcmp({D.a.mode, D.b.mode}, way{2});
    if any(is)
        ends = {'_old', '_new', '_both'};
        t = joined(t, say([way{1} ends{is * [1; 2]}]));
    end
end
if ~isempty(t{1})
    K = link('choice', 'result', [], 'goal', joined(t, say('picked_mass')));
    return
end
f = C.forward;
[chosen, was] = deal(new, old);             % in their searches, before the temperatures
[was.mass, chosen.mass] = deal(C.searched(1), C.searched(2));
if ~isempty(C.found) && C.found.mass > chosen.mass && ~near(C.found.mass, chosen.mass)
    chosen = new;                           % the last search had the final shafts: so have its masses
end
final = sizesText(chosen, new, '');
if ~isempty(C.found) && strcmp(D.verdict, 'design')
    K(end + 1) = link('choice', 'search', [], 'search', joined(foundText(C.found, chosen), final));
    final = {'', ''};                       % said once
end
if f.passes
    x = struct('mass', f.mass, 'err', f.ratio.err);
    K(end + 1) = link('choice', 'search', [], 'gearbox', against(new, x, 'old'));
elseif ~sameTeeth && strcmp(f.twin.state, 'found')
    x = struct('mass', f.twin.mass, 'err', f.twin.ratio_err);
    m = [D.a.design.stages.m];
    if near(f.twin.m, m)
        t = say('twin_same', mass(f.twin.mass));
    elseif isscalar(m)
        t = say('twin', num(m), num(f.twin.m), mass(f.twin.mass));
    else
        t = say('twin_two', modulesText(m), modulesText(f.twin.m), mass(f.twin.mass));
    end
    K(end + 1) = link('choice', 'search', [], 'teeth', joined(joined(t, against(chosen, x, 'twin')), final));
elseif ~sameTeeth && strcmp(f.twin.state, 'none') && f.ratio.ok ...
        && all([f.rules(strcmp({f.rules.id}, 'planet_counts')).ok])     % the search had these teeth
    K(end + 1) = link('choice', 'search', [], 'teeth', say('twin_none'));
end
b = C.back;
if ~b.ok
    return
end
if ~b.passes && f.passes                    % the new one was not possible before
    t = say('before_out');
    if ~b.ratio.ok
        [i, target] = apart(b.ratio.i, b.ratio.target, 4);
        t = joined(t, say('before_ratio', i, target));
    elseif ~isempty(b.failed)
        t = joined(t, checkText(b.checks(b.failed(1)), numel(D.b.design.stages), '_before'));
    else
        t = joined(t, say('before_rule'));
    end
    K(end + 1) = link('choice', 'trial', [], 'gearbox', t);
elseif ~sameTeeth && strcmp(b.twin.state, 'found')      % it was among the designs of the old search
    x = struct('mass', b.twin.mass, 'err', b.twin.ratio_err);
    t = joined(say('before_twin', mass(b.twin.mass)), against(was, x, 'before'));
    t = joined(t, sizesText(was, old, '_before'));
    K(end + 1) = link('choice', 'search', [], 'teeth', t);
end
end

function t = sizesText(searched, final, what)
% That the masses of a search are those before the temperatures (gbd.size.settle), and the mass the
% design has with them; nothing where both read the same.
t = {'', ''};
if ~near(searched.mass, final.mass)
    t = say(['search_mass' what], mass(final.mass));
end
end

function t = foundText(f, new)
% How many valid designs the new search found and what the chosen one is among them.
if f.n == 1 && f.all
    t = say('found_one', mass(new.mass));
    return
end
if near(f.mass, new.mass) || new.mass < f.mass
    t = say('found_lightest', mass(new.mass));
else
    [x, y] = apartMass(new.mass, f.mass);
    t = joined(say('found_other', x, y), against(new, struct('mass', f.mass, 'err', f.ratio_err), 'found'));
end
if f.all
    t = joined(say('found', num(f.n)), t);
else                                        % the search drops designs once they are too heavy
    t = joined(say('found_pruned'), t);
end
end

function t = against(win, lose, what)
% Why the rule of the search prefers win to lose (gbd.arch.select.order): the lighter one, and
% of two that weigh the same the one closer to the ratio. A
% heavier winner was not chosen by this rule. what says who stands against whom: 'old' (the new
% gearbox against the old), 'twin' (against the one with the old teeth), 'before' (the old
% gearbox in the old search), 'found' (against the lightest one found) or 'arch'.
gap = lose.mass - win.mass;
[x, y] = apartMass(win.mass, lose.mass);
same = say('same_mass', x);
[e, f] = deal(gbd.arch.select.ratioKey(win.err), gbd.arch.select.ratioKey(lose.err));
if gap > 0 && any(strcmp(what, {'old', 'arch'}))
    t = say(['lighter_' what], x, y, num(gap));
elseif gap > 0
    t = say(['lighter_' what], x, num(gap));
elseif gap == 0 && e < f
    [e, f] = apart(100 * win.err, 100 * lose.err);
    t = joined(same, say(['closer_' what], sign_(e), sign_(f)));
else
    t = say('unread_choice');               % the numbers of the two do not carry a reason
end
end

% ---------------------------------------------------------------- the new sizes

function K = stageLinks(D, L, moved)
% The teeth, planets, module and face width of each stage that changed.
K = none();
n = numel(D.b.design.stages);
for s = reshape(D.b.design.stages, 1, [])
    x = D.design(strcmp({D.design.part}, s.key) & ~[D.design.same]);
    x = x(ismember({x.field}, {'z', 'N', 'm', 'b'}));
    if isempty(x)
        continue                            % the pin or the kind of the planet bearing alone
    end
    z = x(strcmp({x.field}, 'z'));
    if isempty(z)
        t = say('stage_sizes', stageWords(s.key, n));
    else
        t = say(['teeth_' s.kind], stageWords(s.key, n), zText(z.a), zText(z.b));
    end
    for f = {'N', 'm', 'b'}
        y = x(strcmp({x.field}, f{1}));
        if ~isempty(y)
            t = joined(t, say(['size_' f{1}], num(y.a), num(y.b)));
        end
    end
    arrows = find(moved & strcmp({L.to}, s.key) & strcmp({L.kind}, 'step'));
    K(end + 1) = link('stage', 'result', arrows, s.key, t); %#ok<AGROW>
end
end

function K = shaftLinks(D, C, L, moved)
% The shafts whose diameter changed, and whether the old diameter carried the new loads.
K = none();
follows = false;
text = {'', ''};
for s = reshape(D.b.design.shafts, 1, [])
    x = D.design(strcmp({D.design.part}, s.key) & strcmp({D.design.field}, 'd_o') & ~[D.design.same]);
    if isempty(x) || isempty(x.a)
        continue
    end
    t = cap(say('shaft', say(['of_' s.tag]), num(x.a), num(x.b)));
    bad = [];
    if C.forward.ok
        c = C.forward.checks;
        bad = c(~[c.pass] & endsWith({c.name}, [',' s.tag]) & startsWith({c.step}, 'layout.'));
    end
    if isempty(bad)
        follows = true;
    else
        t = joined(t, checkText(bad(1), numel(D.a.design.stages), '_shaft'));
    end
    text = joined(text, t);
end
if isequal(text, {'', ''})
    return
end
arrows = find(moved & strcmp({L.to}, 'layout.shafts') & strcmp({L.kind}, 'step'));
if follows && ~isempty(arrows)
    text = joined(text, say('shafts_follow'));
end
K = link('shafts', 'trace', arrows, 'layout.shafts', text);
end

% ---------------------------------------------------------------- the outcome

function K = massLinks(D, L, moved, own, C, S)
% The mass with its largest parts, the shares of the inputs and the efficiency.
K = none();
total = D.masses(end);
if near(total.a, total.b)
    K(end + 1) = link('mass', 'result', [], 'mass', say('mass_same', mass(total.b)));
else
    [x, y] = apartMass(total.a, total.b);
    small = abs(total.delta) < 0.1;         % less than a reader would call a change [kg]
    if small
        t = joined(say('mass_near', x, y), joined(partsText(D, 1), partsText(D, -1)));
    else
        t = joined(say(['mass_' direction(total.delta)], num(abs(total.delta)), percent(total.delta / total.a), x, y), ...
            partsText(D, sign(total.delta)));
        other = -sign(total.delta) * [D.masses(1:end - 1).delta];
        if max(other) >= 0.25 * abs(total.delta)    % parts that went the other way, not little
            t = joined(t, partsText(D, -sign(total.delta)));
        end
    end
    K(end + 1) = link('mass', 'result', find(moved & strcmp({L.to}, 'mass') & strcmp({L.kind}, 'step')), 'mass', t);
end
[shared, all_] = shareText(S);
if ~isempty(shared)
    K(end + 1) = link('shares', 'runs', [], 'mass', shared);
end
acting = acts(own, D);
if strcmp(D.arch{1}, D.arch{2})             % the same architecture: what the screening asks did nothing
    acting = acting & ~ismember({own.id}, {'architecture', 'axis_layout', 'prop_rotation'});
end
if ~all_ && ~near(total.a, total.b) && nnz(acting) > 1
    t = say('mass_many', num(nnz(acting)));
    if nnz(acting) <= 4
        t = say('mass_joint', num(nnz(acting)), listed(own(acting)));
    end
    K(end + 1) = link('shares', 'inputs', [], 'mass', t);
end
[x, y] = apart(100 * D.eta.a, 100 * D.eta.b);
if abs(D.eta.delta) >= 5e-5                 % 0.005 of a per cent: less is no difference to a reader
    K(end + 1) = link('efficiency', 'result', [], 'eta', say('eta', sign_(x), sign_(y)));
end
end

function t = partsText(D, way)
% The parts whose mass changed most, the heavier ones (way 1) or the lighter ones (-1).
parts = D.masses(1:end - 1);
parts = parts([parts.delta] * way >= 0.05);             % [kg]
t = {'', ''};
if isempty(parts)
    return
end
[~, order] = sort(abs([parts.delta]), 'descend');
names = {{}, {}};
for p = parts(order(1:min(3, end)))
    for j = 1:2
        amount = num(abs(p.delta), 2);
        names{j}{end + 1} = sprintf('%s %s kg', wordsOf(['mass_part_' p.name], j), amount{j});
    end
end
t = say(['mass_parts_' direction(way)], {strjoin(names{1}, ', '), strjoin(names{2}, ', ')});
end

function tf = acts(own, D)
% The inputs that do something to the design: those the sizing reads a value from. One whose
% trial leaves the old gearbox as it was is among them, as the search may still take
% another. The name of the engine is none.
tf = ismember(D.idle, {'', 'alone'}) & ~strcmp({own.id}, 'engine_id');
end

function [t, complete] = shareText(S)
% What each input does alone, when it was computed for several.
t = {};
complete = isstruct(S) && S.ok && S.complete;
if ~isstruct(S) || ~S.ok
    return
end
rows = S.rows(~strcmp({S.rows.status}, 'none'));        % the others have no share in the mass
if numel(rows) < 2 || S.runs == 0
    return
end
t = say('shares');
if S.held                                   % no search: the gears of the old design stay
    t = say('shares_held');
end
for r = rows
    label = lowerLabel(struct('id', r.ids{1}, 'label_tr', r.label_tr, 'label_en', r.label_en));
    if strcmp(r.status, 'ok')
        t = joined(t, cap(say('share_mass', label, signed(r.mass))));
    else
        t = joined(t, cap(say('share_none', label, {oneLine(r.reason_tr), oneLine(r.reason_en)})));
    end
end
if S.complete && ~near(S.together.mass + S.total.mass, S.total.mass)
    if S.held
        t = joined(t, say('share_together_held', signed(S.together.mass)));
    else
        t = joined(t, say('share_together', signed(S.together.mass)));
    end
end
end

function K = limitLinks(D)
% The check nearest to its limit now, and before.
K = none();
g = D.governing;
if isempty(g.a) || isempty(g.b) || strcmp(D.verdict, 'identical')
    return
end
[na, nb] = deal(numel(D.a.design.stages), numel(D.b.design.stages));
[was, is] = deal(valueOf(g.a), valueOf(g.b));
if g.same && ~near(g.a.value, g.b.value) && strcmp(was{1}, is{1})
    [was, is] = apart(g.a.value, g.b.value, 4);             % the two would read alike
    [was, is] = deal(strcat(was, unitOf(g.a.unit)), strcat(is, unitOf(g.b.unit)));
end
t = say(['limit_' sideOf(g.b)], checkName(g.b, nb), is, limitOf(g.b));
if g.same && near(g.a.limit, g.b.limit)
    t = joined(t, say('limit_same', was));
elseif g.same
    t = joined(t, say('limit_moved', was, limitOf(g.a)));
else
    t = joined(t, say('limit_was', checkName(g.a, na)));
end
K = link('limit', 'result', [], [g.b.step '|' g.b.name], t);
end

% ---------------------------------------------------------------- another architecture, or none

function K = architectureLinks(D, own)
% Why another architecture is shown: chosen by the user, or the old one is out, or heavier.
[old, new] = deal(D.arch{:});
forced = own(strcmp({own.id}, 'architecture'));
if ~isempty(forced) && ~strcmp(forced.b, 'auto')
    K = link('architecture', 'inputs', [], new, say('arch_forced', archWords(old), archWords(new)));
    return
end
[o, n] = deal(candidate(D.b, old), candidate(D.b, new));
switch o.status
    case 'ranked'
        [x, y] = apartMass(n.mass, o.mass);
        t = say('arch_both', archWords(new), x, archWords(old), y);
        if o.mass <= n.mass
            key = @(c) struct('mass', c.mass, 'err', c.ratio_err);
            t = joined(t, against(key(n), key(o), 'arch'));
        else
            t = joined(t, say('arch_lighter', new, num(o.mass - n.mass)));
        end
        wide = diff(D.b.band) / 2;          % what the rough mass model leaves open to either side
        if abs(o.mass - n.mass) < wide
            t = joined(t, say('arch_unsure', num(wide, 2)));
        end
    case {'screened', 'failed'}
        t = say(['arch_' o.status], archWords(old), reasonOf(o));
    otherwise                               % another architecture is forced
        t = say('arch_not_asked', archWords(old));
end
K = link('architecture', 'search', [], new, t);
before = candidate(D.a, new);
switch before.status
    case 'ranked'
        [x, y] = apartMass(D.masses(end).a, before.mass);
        t = say('arch_before', archWords(old), x, archWords(new), y);
    case {'screened', 'failed'}
        t = say(['arch_before_' before.status], archWords(new), reasonOf(before));
    otherwise
        return
end
K(end + 1) = link('architecture', 'search', [], new, t);
end

function c = candidate(G, code)
c = G.candidates(strcmp({G.candidates.code}, code));
if isempty(c)
    c = struct('code', code, 'status', '', 'mass', NaN, 'ratio_err', NaN, 'hunt', false, 'reason_tr', '', ...
        'reason_en', '');
end
end

function r = reasonOf(c)
% The reason of a candidate in both languages.
r = cell(1, 2);
langs = {'tr', 'en'};
for j = 1:2
    r{j} = oneLine(gbd.arch.reasonText(c, langs{j}));
end
end

function s = oneLine(s)
% A message of the run on one line without its last stop, its symbols as a reader sees them.
s = gbd.ui.prose(char(strjoin(strtrim(splitlines(string(s))), ' ')), 'plain');
s = regexprep(s, '\.$', '');
end

function K = failedLinks(D, C, own)
% One of the runs has no design: what it said, and where the design of the other one fails.
K = none();
for j = 1:2
    G = D.b;
    if j == 1
        G = D.a;
    end
    if ~D.ok(j)
        text = {oneLine(G.message_tr), oneLine(G.message_en)};
        keys = {'none_a', 'none_b'};
        K(end + 1) = link('none', 'result', [], keys{j}, say(keys{j}, text)); %#ok<AGROW>
    end
end
if D.ok(1) && C.forward.ok
    K = [K, oldLinks(D, C, own)];
elseif D.ok(2) && C.back.ok && ~isempty(C.back.failed)
    t = joined(say('before_out'), checkText(C.back.checks(C.back.failed(1)), numel(D.b.design.stages), '_before'));
    K(end + 1) = link('choice', 'trial', [], 'gearbox', t);
end
end

% ---------------------------------------------------------------- the facts the links read

function moved = movedArrows(L, D)
% The arrows whose value differs between the two runs: read differently, or a computed or
% entered parameter with another value.
reads = D.reads(~strcmp({D.reads.state}, 'same'));
keys = strcat({reads.step}, '|', {reads.name});
moved = ismember(strcat({L.to}, '|', {L.name}), keys) & ~strcmp({L.kind}, 'formula');
moved = moved | strcmp({L.kind}, 'formula') & ismember({L.from}, {D.inputs.id});
end

function z = teeth(G)
z = {G.design.stages.z, G.design.stages.N};
z = z(~cellfun(@(x) all(isnan(x)), z));
end

function x = valueIn(G, id)
x = NaN;
if isfield(G.params, id)
    x = G.params.(id);
end
end

function d = direction(x)
words = {'down', 'up'};
d = words{1 + (x > 0)};
end

% ---------------------------------------------------------------- the words

function K = none()
K = reshape(struct('kind', {}, 'proof', {}, 'arrows', {}, 'about', {}, 'text_tr', {}, 'text_en', {}), 1, 0);
end

function k = link(kind, proof, arrows, about, text)
k = struct('kind', kind, 'proof', proof, 'arrows', reshape(arrows, 1, []), 'about', about, 'text_tr', text{1}, ...
    'text_en', text{2});
end

function k = withText(k, t)
t = joined({k.text_tr, k.text_en}, t);
[k.text_tr, k.text_en] = t{:};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['diffwords_' key], varargin{:});
end

function s = wordsOf(key, j)
langs = {'tr', 'en'};
s = gbd.ui.str(['diffwords_' key], langs{j});
end

function t = joined(a, b)
t = strtrim({[a{1} ' ' b{1}], [a{2} ' ' b{2}]});
end

function t = cap(t)
t = {gbd.ui.upperFirst(t{1}, 'tr'), gbd.ui.upperFirst(t{2}, 'en')};
end

function s = sideOf(c)
% Whether the limit of a check is a lower one ('low') or an upper one ('high').
s = 'high';
if any(strcmp(c.op, {'>=', '>'}))
    s = 'low';
end
end

function t = checkText(c, stages, ending)
% A check against its limit: 'The X is 1.16 and must be at least 1.2.'
t = cap(say(['check_' sideOf(c) ending], checkName(c, stages), valueOf(c), limitOf(c)));
end

function t = listed(own)
% The labels of several inputs: 'a, b and c'.
words = arrayfun(@lowerLabel, own, 'UniformOutput', false);
ands = say('and');
t = cell(1, 2);
for j = 1:2
    w = cellfun(@(x) x{j}, words, 'UniformOutput', false);
    if numel(w) < 2
        t{j} = strjoin(w, '');
    else
        t{j} = [strjoin(w(1:end - 1), ', ') ' ' ands{j} ' ' w{end}];
    end
end
end

function t = zText(z)
t = strjoin(arrayfun(@(x) sprintf('%d', x), z, 'UniformOutput', false), '/');
end

function t = modulesText(m)
% The modules of two stages: '2 ve 2,25', '2 and 2.25'.
[x, y, ands] = deal(num(m(1)), num(m(2)), say('and'));
t = {[x{1} ' ' ands{1} ' ' y{1}], [x{2} ' ' ands{2} ' ' y{2}]};
end

function t = stageWords(key, n)
% A stage as the owner of its sizes: 'Birinci kademenin', 'first stage'.
if n > 1
    t = {gbd.arch.entries.stageName(key(end), 'tr', 'gen'), gbd.arch.entries.stageName(key(end), 'en')};
else
    t = say('the_stage');
end
t{1} = gbd.ui.upperFirst(t{1}, 'tr');       % the Turkish sentence starts with it
end

function t = archWords(code)
t = {gbd.arch.genericName(code, 'tr'), gbd.arch.genericName(code, 'en')};
if strcmp(t{1}, '—')                        % a code without a name
    t = {code, code};
end
end

function K = explained(K)
% Each term a student may not know, explained at the end of the link that uses it first.
terms = {
    'geçerli bir tasarım',      'term_valid',       ''
    'ısa süreli torkta',        'term_short',       ''
    'DN değeri',                'term_DN',          ''
    'kritik devri',             'term_critical',    ''
    'aymalı (planet )?yata',    'term_plain',       ''
    'ksen kaçıklığı',           'term_offset',      ''
    '\(hunting\)',              'term_hunting',     ''
    '[Ff]lat rating',           'term_flat',        ''
    '[Dd]üzen',                 'term_arrangement', 'architecture'
    };
for j = 1:size(terms, 1)
    [pattern, key, kind] = terms{j, :};
    uses = ~cellfun(@isempty, regexp({K.text_tr}, pattern, 'once'));
    if ~isempty(kind)
        uses = uses & strcmp({K.kind}, kind);
    end
    k = find(uses, 1);
    if ~isempty(k)
        K(k) = withText(K(k), say(key));
    end
end
end
