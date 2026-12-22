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
K = [K, inputLinks(own), idleLinks(own, D, C)];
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

function K = inputLinks(own)
% What the user changed, one sentence per input.
K = none();
if isempty(own)
    return
end
text = {'', ''};
for x = own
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
K = link('inputs', 'inputs', [], strjoin({own.id}, ' '), text);
end

function K = idleLinks(own, D, C)
% The inputs that change nothing of the old gearbox, those of one reason together: those no
% sizing reads (gbd.arch.unusedInputs), those that only bound the flat rating or give the
% efficiency its power, and those whose own trial leaves every check, the ratio and the
% rules as they were.
K = none();
flat = {'dT_hot_C', 'h_TO_m', 'T_corner_C', 'P_req_kW'};
free = isBlank(valueIn(D.a, 'flat_pct')) && isBlank(valueIn(D.b, 'flat_pct'));
why = cell(1, numel(own));
for k = 1:numel(own)
    id = own(k).id;
    if any(strcmp(id, {'engine_id', 'architecture', 'axis_layout', 'prop_rotation'}))
        why{k} = '';                        % the name of the engine, and what the screening answers
    elseif strcmp(id, 'P_MC_kW')
        why{k} = 'P_MC';
    elseif any(strcmp(id, gbd.arch.unusedInputs()))
        why{k} = 'unread';
    elseif any(strcmp(id, flat)) && free
        why{k} = 'flat';
    elseif leavesAll(id, C)
        why{k} = 'alone';
    else
        why{k} = '';
    end
end
proofs = struct('P_MC', 'trace', 'unread', 'trace', 'flat', 'formula', 'alone', 'trial');
for f = reshape(fieldnames(proofs), 1, [])
    x = own(strcmp(why, f{1}));
    if isscalar(x)
        t = say(['idle_' f{1}], labelOf(x));
    elseif ~isempty(x)
        t = say(['idle_' f{1} '_many'], listed(x));
    else
        continue
    end
    K(end + 1) = link('idle', proofs.(f{1}), [], strjoin({x.id}, ' '), t); %#ok<AGROW>
end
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
        K = link('old', 'trial', [], 'gearbox', say('old_strong'));     % its axis or ratio is the reason
    elseif ~strcmp(D.verdict, 'margins')
        K = link('old', 'trial', [], 'gearbox', say('old_passes'));
    end
    return
end
text = say('old_tried');
if ~t.ratio.ok
    [i, target] = apart(t.ratio.i, t.ratio.target, 4);
    x = joined(say('old_ratio', i, target, percent(t.ratio.err), percent(t.ratio.tol)), ...
        blame(C, own, @(q) ~q.ratio.ok));
    K(end + 1) = link('old', 'trial', [], 'ratio', joined(text, x));
    text = {'', ''};
end
for r = t.rules(~[t.rules.ok])
    x = ruleText(r);
    if strcmp(r.id, 'planet_bearing')
        x = joined(x, otherBearing(t.other, stages));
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
    x = joined(x, blame(C, own, @(q) failsIn(q, c(1))));
    K(end + 1) = link('old', 'trial', [], [c(1).step '|' c(1).name], joined(text, x)); %#ok<AGROW>
    text = {'', ''};
end
K(end) = withText(K(end), say('old_out'));
end

function tf = failsIn(t, c)
% The check c fails in the trial t.
tf = false;
if t.ok
    x = t.checks(strcmp({t.checks.step}, c.step) & strcmp({t.checks.name}, c.name));
    tf = ~isempty(x) && x(1).margin < 1;
end
end

function t = blame(C, own, fails)
% Which of several changed inputs is enough for the failure on its own.
t = {'', ''};
if nnz(acts(own, C)) < 2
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
        t = say('rule_planet_counts', num(r.has(1)), rowText(r.wants));
    case 'm_min_mm'
        t = say('rule_m_min_mm', num(r.has), num(r.wants));
    case 'offset_min_mm'
        t = say('rule_offset_min_mm', num(r.has), num(r.wants));
    case 'planet_bearing'
        t = say(['rule_bearing_' r.wants]);
    otherwise
        t = say(['rule_tooth_' r.wants]);
end
end

function t = otherBearing(other, stages)
% What a planet bearing of the other kind does at the teeth and modules of the old gearbox.
t = {'', ''};
for c = other(~[other.ok])
    t = joined(t, checkText(c, stages, '_same'));
end
if all([other.ok])
    t = say('bearing_fits');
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
band = bandOf(D);
sameTeeth = isequal(teeth(D.a), teeth(D.b));
new = struct('mass', D.masses(end).b, 'err', D.b.design.ratio_err, 'hunt', D.b.design.hunt);
old = struct('mass', D.masses(end).a, 'err', D.a.design.ratio_err, 'hunt', D.a.design.hunt);
if any(strcmp(D.verdict, {'identical', 'margins'}))
    if strcmp(D.verdict, 'margins')
        K = link('choice', 'trial', [], 'gearbox', say('kept'));
    end
    return
end
f = C.forward;
if f.passes
    x = struct('mass', f.mass, 'err', f.ratio.err, 'hunt', old.hunt);
    K(end + 1) = link('choice', 'search', [], 'gearbox', against(new, x, band, 'old'));
elseif ~sameTeeth && strcmp(f.twin.state, 'found')
    x = struct('mass', f.twin.mass, 'err', f.twin.ratio_err, 'hunt', f.twin.hunt);
    m = [D.a.design.stages.m];
    if near(f.twin.m, m)
        t = say('twin_same', num(f.twin.mass));
    elseif isscalar(m)
        t = say('twin', num(m), num(f.twin.m), num(f.twin.mass));
    else
        t = say('twin_two', modulesText(m), modulesText(f.twin.m), num(f.twin.mass));
    end
    K(end + 1) = link('choice', 'search', [], 'teeth', joined(t, against(new, x, band, 'twin')));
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
    x = struct('mass', b.twin.mass, 'err', b.twin.ratio_err, 'hunt', b.twin.hunt);
    t = joined(say('before_twin', num(b.twin.mass)), against(old, x, band, 'before'));
    K(end + 1) = link('choice', 'search', [], 'teeth', t);
end
end

function t = against(win, lose, band, what)
% Why the rule of the search prefers win to lose: the lighter one beyond the band, within it
% the hunting teeth, then the ratio, then the mass (gbd.arch.select.order). what says who
% stands against whom: 'old' (the new gearbox against the old), 'twin' (against the one with
% the old teeth), 'before' (the old gearbox in the old search) or 'arch'.
gap = lose.mass - win.mass;
[x, y] = apart(win.mass, lose.mass);
if gap > band && any(strcmp(what, {'old', 'arch'}))
    t = say(['lighter_' what], x, y, num(gap));
elseif gap > band
    t = say(['lighter_' what], x, num(gap));
elseif win.hunt && ~lose.hunt
    t = joined(say('band', x, y, num(band)), say(['hunt_' what]));
elseif win.hunt == lose.hunt && gbd.arch.select.ratioKey(win.err) < gbd.arch.select.ratioKey(lose.err)
    [e, f] = apart(100 * win.err, 100 * lose.err);
    t = joined(say('band', x, y, num(band)), say(['closer_' what], sign_(e), sign_(f)));
elseif win.hunt == lose.hunt && gap > 0
    t = joined(say('band', x, y, num(band)), say(['mass_' what]));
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
        bad = c([c.margin] < 1 & endsWith({c.name}, [',' s.tag]) & startsWith({c.step}, 'layout.'));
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
    K(end + 1) = link('mass', 'result', [], 'mass', say('mass_same', num(total.b)));
else
    [x, y] = apart(total.a, total.b);
    small = abs(total.delta) < 0.1;         % less than a reader would call a change [kg]
    if small
        t = joined(say('mass_near', x, y), joined(partsText(D, 1), partsText(D, -1)));
    else
        t = joined(say(['mass_' direction(total.delta)], num(abs(total.delta)), percent(total.delta / total.a), x, y), ...
            partsText(D, sign(total.delta)));
    end
    K(end + 1) = link('mass', 'result', find(moved & strcmp({L.to}, 'mass') & strcmp({L.kind}, 'step')), 'mass', t);
end
[shared, all_] = shareText(S);
if ~isempty(shared)
    K(end + 1) = link('shares', 'runs', [], 'mass', shared);
end
acting = acts(own, C);
if strcmp(D.arch{1}, D.arch{2})             % the same architecture: what the screening asks did nothing
    acting = acting & ~ismember({own.id}, {'architecture', 'axis_layout', 'prop_rotation'});
end
if ~all_ && ~near(total.a, total.b) && nnz(acting) > 1
    K(end + 1) = link('shares', 'inputs', [], 'mass', say('mass_joint', num(nnz(acting)), listed(own(acting))));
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

function tf = acts(own, C)
% The inputs that do something to the old gearbox or to the search.
asks = {'architecture', 'axis_layout', 'prop_rotation'};         % what the screening answers
idle = [{'engine_id', 'P_MC_kW'}, gbd.arch.unusedInputs()];
tf = arrayfun(@(x) any(strcmp(x.id, asks)) || ~any(strcmp(x.id, idle)) && ~leavesAll(x.id, C), own);
end

function [t, complete] = shareText(S)
% What each input does alone, when it was computed for several.
t = {};
complete = isstruct(S) && S.ok && S.complete;
if ~isstruct(S) || ~S.ok || numel(S.rows) < 2 || S.runs == 0
    return
end
t = say('shares');
for r = S.rows
    label = lowerLabel(struct('id', r.ids{1}, 'label_tr', r.label_tr, 'label_en', r.label_en));
    if strcmp(r.status, 'ok')
        t = joined(t, cap(say('share_mass', label, signed(r.mass))));
    else
        t = joined(t, cap(say('share_none', label, {oneLine(r.reason_tr), oneLine(r.reason_en)})));
    end
end
if S.complete && ~near(S.together.mass + S.total.mass, S.total.mass)
    t = joined(t, say('share_together', signed(S.together.mass)));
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
        [x, y] = apart(n.mass, o.mass);
        t = say('arch_both', archWords(new), x, archWords(old), y);
        band = bandOf(D);
        if o.mass - n.mass <= band
            key = @(c) struct('mass', c.mass, 'err', c.ratio_err, 'hunt', c.hunt);
            t = joined(t, against(key(n), key(o), band, 'arch'));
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
        [x, y] = apart(D.masses(end).a, before.mass);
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

function b = bandOf(D)
% The mass within which the search counts designs as equally light [kg].
r = [D.reads(strcmp({D.reads.name}, 'Δm') & ismember({D.reads.step}, {'select', 'arch.select'}))];
b = 0;
if ~isempty(r) && isscalar(r(1).b)
    b = r(1).b;
end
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

function tf = isBlank(x)
tf = isempty(x) || isnumeric(x) && isscalar(x) && isnan(x);
end

function tf = near(a, b)
% Two numbers, or rows, the same within 1e-9 of the larger.
tf = isequal(size(a), size(b)) && all(a == b | isnan(a) & isnan(b) | abs(a - b) < 1e-9 * max(abs(a), abs(b)));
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

function t = num(x, digits)
% A number with three significant digits, or as many as digits asks.
if nargin < 2
    digits = 3;
end
t = {gbd.ui.fmt(x, 'tr', 'Significant', digits), gbd.ui.fmt(x, 'en', 'Significant', digits)};
end

function [s, t] = apart(a, b, digits)
% Two numbers side by side: three significant digits, or at least as many as digits asks,
% more where they would read alike.
if nargin < 3
    digits = 3;
end
for digits = digits:8
    [s, t] = deal(num(a, digits), num(b, digits));
    if a == b || ~strcmp(s{1}, t{1})
        return
    end
end
end

function t = sign_(t)
% A number as a percentage: %10 and 10%.
t = {['%' t{1}], [t{2} '%']};
end

function t = percent(x)
% The share x as a percentage without its sign.
t = sign_(num(100 * abs(x)));
end

function t = signed(x)
s = {'−'};
if x >= 0
    s = {'+'};
end
t = strcat(s, num(abs(x)));
end

function t = valueOf(c)
% The value of a check with its unit: three significant digits, more where rounding would
% bring it to its limit or past it.
for digits = 3:8
    t = num(c.value, digits);
    shown = gbd.ui.parseNum(t{2}, 'en');
    if c.value == c.limit || shown ~= c.limit && (shown > c.limit) == (c.value > c.limit)
        break
    end
end
t = strcat(t, unitOf(c.unit));
end

function t = limitOf(c)
% The limit of a check as it is, with its unit.
t = strcat(num(c.limit, 6), unitOf(c.unit));
end

function u = unitOf(unit)
u = {''};
if ~any(strcmp(unit, {'', '–'}))
    u = {[' ' unit]};
end
end

function s = sideOf(c)
% Whether the limit of a check is a lower one ('low') or an upper one ('high').
s = 'high';
if any(strcmp(c.op, {'>=', '>'}))
    s = 'low';
end
end

function t = checkName(c, stages)
[tr, en] = gbd.diff.quantity(c.name, c.step, stages);
if isempty(tr)
    [tr, en] = deal(gbd.ui.sym(c.name, 'plain'));
end
t = {tr, en};
end

function t = checkText(c, stages, ending)
% A check against its limit: 'The X is 1.16 and must be at least 1.2.'
t = cap(say(['check_' sideOf(c) ending], checkName(c, stages), valueOf(c), limitOf(c)));
end

function t = valueWords(x, v)
% A value of an input as the user entered it: with its unit, or the name of the choice.
if strcmp(x.type, 'choice')
    t = {gbd.ui.choiceName(x.id, char(v), 'tr'), gbd.ui.choiceName(x.id, char(v), 'en')};
    if ~strcmp(x.id, 'engine_id')           % an engine keeps its name
        t = lowerFirst(t);
    end
    return
end
if ~isscalar(v)
    t = rowText(v);
    return
end
t = {gbd.ui.fmt(v, 'tr'), gbd.ui.fmt(v, 'en')};
if strcmp(x.unit, '%')
    t = sign_(t);
else
    t = strcat(t, unitOf(x.unit));
end
end

function t = labelOf(x)
% The label of an input; two whose label leans on the page it stands in have one of their own.
switch x.id
    case {'dT_hot_C', 'flat_pct'}
        t = say(['label_' x.id]);
    otherwise
        t = {x.label_tr, x.label_en};
end
end

function t = lowerLabel(x)
t = lowerFirst(labelOf(x));
end

function t = lowerFirst(t)
% A label inside a sentence; one that starts with a name or a symbol (M1, SH) keeps it.
for j = 1:2
    s = t{j};
    if numel(s) > 1 && s(2) == lower(s(2)) && isletter(s(2))
        switch s(1)
            case 'İ', c = 'i';
            otherwise, c = lower(s(1));
        end
        t{j} = [c s(2:end)];
    end
end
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

function t = rowText(v)
t = {strjoin(arrayfun(@(x) sprintf('%g', x), v, 'UniformOutput', false), ', '), ''};
t{2} = t{1};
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
