function X = explain(d, ref, q, same, stopped, seconds, fault)
%EXPLAIN Why a design was chosen for a goal, and what it gains and loses against the lightest.
%   X = gbd.goal.explain(d, ref, q)
%   X = gbd.goal.explain(d, ref, q, same)
%   X = gbd.goal.explain(d, ref, q, same, stopped, seconds)
%   X = gbd.goal.explain(d, ref, q, same, stopped, seconds, fault)
%
%   d is a design of gbd.goal.search and ref its reference, the lightest design; q what was
%   asked for (gbd.goal.spec). same is the field of this name of gbd.goal.search: what the
%   lightest design says when the quietest one found differs too little from it. stopped is true
%   when the user ended the search: a design that is not proven then says so, else that seconds,
%   the work the search had (gbd.goal.seconds), gave no better one. fault is what the lightest design
%   does not withstand at its running temperatures (cause, value, limit), [] for nothing: its text then
%   says that it is no answer to the goal. X has the fields
%     why_tr, why_en   whole sentences: its measure of the goal beside that of the lightest
%             design; the two largest causes of the difference (the parts of the measure that
%             changed most in its favour, of a combined goal the measures; the bearing that
%             fails first for the overhaul, the check that ends the load reserve); its mass
%             beside that of the lightest; and how the design differs: arrangement, planet
%             counts, teeth, modules, widths
%     state_tr, state_en   a sentence for a design that is only the best found so far, as the
%             search ended early, or that stands in where the search found none for the goal
%             (d.stand_in); '' for a proven one. why_tr and why_en start with it
%     causes  1xn struct array of those causes, the largest first: name_tr, name_en, change
%             (in the unit of the measure, below 0 for less)
%     trade   1xm struct array, one per measure both designs have: id, name_tr, name_en, unit,
%             value, reference, change [%] and better (1 a gain, -1 a loss, 0 within 0.5 %;
%             of the noise within gbd.calc.noise.resolution when the app has it)
%   The texts are the rows goal_why_* and goal_measure_* of data/strings/goal.csv.

if nargin < 4
    same = [];
end
if nargin < 5
    stopped = false;
end
if nargin < 6
    seconds = gbd.goal.seconds();
end
if nargin < 7
    fault = [];
end
G = gbd.goal.catalog();
X = struct('why_tr', '', 'why_en', '', 'state_tr', '', 'state_en', '', 'causes', causesOf(d, ref, q), 'trade', []);
trade = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'unit', {}, 'value', {}, 'reference', {}, 'change', {}, ...
    'better', {});
for id = reshape(fieldnames(d.M), 1, [])
    g = G(strcmp({G.id}, id{1}));
    [v, r] = deal(d.M.(id{1}).value, ref.M.(id{1}).value);
    if isnan(v) || isnan(r)
        continue
    end
    change = 100 * (v / r - 1);
    small = 0.5;
    gain = -g.sense * change;
    if strcmp(id{1}, 'quiet')               % decibels: the difference itself
        [change, gain, small] = deal(v - r, r - v, 5);
        if ~isempty(which('gbd.calc.noise.resolution'))
            small = gbd.calc.noise.resolution();
        end
    elseif r == 0
        [change, gain] = deal(NaN, -g.sense * sign(v));
        small = 0;
    end
    trade(end + 1) = struct('id', id{1}, 'name_tr', gbd.ui.str(['goal_measure_' id{1}], 'tr'), ...
        'name_en', gbd.ui.str(['goal_measure_' id{1}], 'en'), 'unit', g.unit, 'value', v, 'reference', r, ...
        'change', change, 'better', sign(gain) * (abs(gain) > small)); %#ok<AGROW>
end
X.trade = trade;
ends = {'time', 'stopped'};
for lang = {'tr', 'en'}
    s = whyIn(d, ref, q, X, same, fault, lang{1});
    if ~d.proven
        ending = ends{1 + stopped};
        if ~stopped && isfield(d, 'stand_in') && d.stand_in
            ending = 'none';
        end
        X.(['state_' lang{1}]) = strrep(gbd.ui.str(['goal_so_far_' ending], lang{1}), '%s', ...
            gbd.ui.fmt(seconds / 60, lang{1}));
        s = [X.(['state_' lang{1}]) ' ' s]; %#ok<AGROW>
    end
    X.(['why_' lang{1}]) = s;
end
end

function s = whyIn(d, ref, q, X, same, fault, lang)
T = gbd.ui.str(lang);
g = gbd.goal.catalog(q.goal);
n = @(x) gbd.ui.fmt(x, lang, 'Significant', 3);
parts = {};
if d.is_reference && ~isempty(fault)        % the lightest design, which does not hold
    k = gbd.audit.criteria();
    k = k(strcmp({k.id}, fault.cause));
    if isfield(T, ['size_out_' fault.cause])
        why = gbd.calc.shared.say(['size_out_' fault.cause], gbd.calc.shared.short(fault.value, fault.limit), ...
            gbd.calc.shared.short(fault.limit));
    else
        why = gbd.calc.shared.say('size_out_check', {k.name_tr, k.name_en});
    end
    s = sprintf(T.goal_why_fails, n(d.mass), why{1 + strcmp(lang, 'en')});
    return
elseif d.is_reference                       % the lightest design itself
    s = sprintf(T.goal_why_lightest, n(d.mass));
    if ~isempty(same)                       % nothing found is quieter for certain
        dB = @(x) amount(x, g.unit, lang);
        less = same.reference - same.value;
        if less > 0
            s = [s ' ' sprintf(T.goal_why_same, dB(less), dB(same.limit))];
        else
            s = [s ' ' T.goal_why_quietest];
        end
    end
    return
end
if strcmp(q.goal, 'mix')
    parts{end + 1} = sprintf(T.goal_why_mix, n(d.value));
else
    unit = @(x) amount(x, g.unit, lang);
    parts{end + 1} = sprintf(T.goal_why_value, T.(['goal_measure_' q.goal]), unit(d.value), unit(ref.value));
end
c = X.causes;
switch q.goal
    case 'overhaul'
        if ~isempty(c)
            parts{end + 1} = sprintf(T.goal_why_life, c(1).(['name_' lang]), n(100 * c(1).change));
        end
    case 'margin'
        if ~isempty(c)
            parts{end + 1} = sprintf(T.goal_why_margin, c(1).(['name_' lang]), n(c(1).change));
        end
    otherwise
        words = arrayfun(@(x) causeText(x, T, unitOf(q, g), lang), c(1:min(2, numel(c))), 'UniformOutput', false);
        if numel(words) == 2
            parts{end + 1} = sprintf(T.goal_why_two, words{:});
        elseif isscalar(words)
            parts{end + 1} = sprintf(T.goal_why_one, words{1});
        end
end
if ~strcmp(q.goal, 'mass') && d.mass > ref.mass
    parts{end + 1} = sprintf(T.goal_why_mass, n(d.mass), n(d.mass - ref.mass));
end
diffs = differences(d, ref, T, lang);
if ~isempty(diffs)
    parts{end + 1} = sprintf(T.goal_why_design, strjoin(diffs, ', '));
elseif ~any(strcmp(d.roles, 'lightest'))
    parts{end + 1} = T.goal_why_teeth;
end
s = strjoin(parts, ' ');
end

function u = unitOf(q, g)
% The unit of the causes: that of the measure, none for the score of a combined goal.
u = g.unit;
if strcmp(q.goal, 'mix')
    u = '–';
end
end

function s = causeText(x, T, unit, lang)
row = 'goal_why_less';
if x.change > 0
    row = 'goal_why_more';
end
s = sprintf(T.(row), x.(['name_' lang]), amount(abs(x.change), unit, lang));
end

function c = causesOf(d, ref, q)
% The parts of the measure that moved most in the direction asked for.
c = struct('name_tr', {}, 'name_en', {}, 'change', {});
if strcmp(q.goal, 'mix')
    p = d.parts;
    if isempty(p)
        return
    end
    [~, k] = sort([p.value]);
    for j = k([p(k).value] < 0)
        c(end + 1) = struct('name_tr', gbd.ui.str(['goal_measure_' p(j).id], 'tr'), ...
            'name_en', gbd.ui.str(['goal_measure_' p(j).id], 'en'), 'change', p(j).value); %#ok<AGROW>
    end
    return
end
a = d.M.(q.goal).items;
b = ref.M.(q.goal).items;
if any(strcmp(q.goal, {'overhaul', 'margin'}))
    [~, k] = sort([a.value], 'descend');    % the bearing or check that ends it
    for j = k
        c(end + 1) = struct('name_tr', a(j).name_tr, 'name_en', a(j).name_en, 'change', a(j).value); %#ok<AGROW>
    end
    return
end
if strcmp(q.goal, 'quiet')                  % what each mesh adds to the difference in dB
    P = @(m) 10^(m.value / 10);
    [pa, pb] = deal(P(d.M.quiet), P(ref.M.quiet));
    per = 10 / log(10) / pb;                % its limit for two equal sound powers
    if pa ~= pb
        per = 10 * log10(pa / pb) / (pa - pb);
    end
    for j = 1:numel(a)
        a(j).value = a(j).value * pa * per;
    end
    for j = 1:numel(b)
        b(j).value = b(j).value * pb * per;
    end
end
keys = unique([{a.key}, {b.key}], 'stable');
for key = reshape(keys, 1, [])
    [i, j] = deal(find(strcmp({a.key}, key{1}), 1), find(strcmp({b.key}, key{1}), 1));
    x = 0;
    if ~isempty(i)
        x = a(i).value;
        name = a(i);
    end
    if ~isempty(j)
        x = x - b(j).value;
        name = b(j);
    end
    c(end + 1) = struct('name_tr', name.name_tr, 'name_en', name.name_en, 'change', x); %#ok<AGROW>
end
if isempty(c)
    return
end
[~, k] = sort([c.change]);
c = c(k);
c = c([c.change] < 0);
end

function w = differences(d, ref, T, lang)
% How the design differs from the lightest one, in words.
w = {};
n = @(x) gbd.ui.fmt(x, lang);
if ~strcmp(d.arch, ref.arch)
    w{1} = sprintf(T.goal_diff_arch, d.arch, ref.arch);
    return
end
[A, B] = deal(partsOf(d), partsOf(ref));
if ~isequal([A.planetary.N], [B.planetary.N])
    w{end + 1} = sprintf(T.goal_diff_planets, strjoin(string([A.planetary.N]), '/'), strjoin(string([B.planetary.N]), '/'));
end
stages = unique({A.meshes.entry}, 'stable');
for k = 1:numel(stages)
    a = A.meshes(strcmp({A.meshes.entry}, stages{k}));
    b = B.meshes(strcmp({B.meshes.entry}, stages{k}));
    [a, b] = deal(a(1), b(1));
    if a.mn ~= b.mn
        w{end + 1} = sprintf(T.goal_diff_module, k, n(a.mn), n(b.mn)); %#ok<AGROW>
    end
    if a.b ~= b.b
        w{end + 1} = sprintf(T.goal_diff_width, k, n(a.b), n(b.b)); %#ok<AGROW>
    end
end
end

function P = partsOf(d)
P = gbd.arch.parts(struct('ok', true, 'arch', d.arch, 'R', struct('best', d.L, 'in', d.in)));
end
