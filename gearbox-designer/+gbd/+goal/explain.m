function X = explain(d, ref, q)
%EXPLAIN Why a design was chosen for a goal, and what it gains and loses against the lightest.
%   X = gbd.goal.explain(d, ref, q)
%
%   d is a design of gbd.goal.search and ref its reference, the lightest design; q what was
%   asked for (gbd.goal.spec). X has the fields
%     why_tr, why_en   whole sentences: its measure of the goal beside that of the lightest
%             design; the two largest causes of the difference (the parts of the measure that
%             changed most in its favour, of a combined goal the measures; the bearing that
%             fails first for the overhaul, the check that ends the load reserve); and how the
%             design differs: arrangement, planet counts, teeth, modules, widths
%     causes  1xn struct array of those causes, the largest first: name_tr, name_en, change
%             (in the unit of the measure, below 0 for less)
%     trade   1xm struct array, one per measure both designs have: id, name_tr, name_en, unit,
%             value, reference, change [%] and better (1 a gain, -1 a loss, 0 within 0.5 %;
%             of the noise within gbd.calc.noise.resolution when the app has it)
%   The texts are the rows goal_why_* and goal_measure_* of data/strings/goal.csv.

G = gbd.goal.catalog();
X = struct('why_tr', '', 'why_en', '', 'causes', causesOf(d, ref, q), 'trade', []);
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
X.why_tr = whyIn(d, ref, q, X, 'tr');
X.why_en = whyIn(d, ref, q, X, 'en');
end

function s = whyIn(d, ref, q, X, lang)
T = gbd.ui.str(lang);
g = gbd.goal.catalog(q.goal);
n = @(x) gbd.ui.fmt(x, lang, 'Significant', 3);
parts = {};
if d.is_reference                           % the lightest design itself
    s = sprintf(T.goal_why_lightest, n(d.mass));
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
        words = arrayfun(@(x) causeText(x, T, n, lang), c(1:min(2, numel(c))), 'UniformOutput', false);
        if numel(words) == 2
            parts{end + 1} = sprintf(T.goal_why_two, words{:});
        elseif isscalar(words)
            parts{end + 1} = sprintf(T.goal_why_one, words{1});
        end
end
diffs = differences(d, ref, T, lang);
if ~isempty(diffs)
    parts{end + 1} = sprintf(T.goal_why_design, strjoin(diffs, ', '));
elseif ~any(strcmp(d.roles, 'lightest'))
    parts{end + 1} = T.goal_why_teeth;
end
s = strjoin(parts, ' ');
end

function s = causeText(x, T, n, lang)
row = 'goal_why_less';
if x.change > 0
    row = 'goal_why_more';
end
s = sprintf(T.(row), x.(['name_' lang]), n(abs(x.change)));
end

function s = amount(x, unit, lang)
% A value with its unit: '%1,13' and '1.13 %', '78,5 kg' (gbd.ui.withUnit), '1,42 kat'.
v = gbd.ui.fmt(x, lang, 'Significant', 3);
if strcmp(unit, '×')
    s = sprintf(gbd.ui.str('goal_times', lang), v);
else
    s = gbd.ui.withUnit(v, unit, lang);
end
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
