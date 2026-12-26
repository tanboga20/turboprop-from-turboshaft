function out = life(what, varargin)
%LIFE The fatigue life of the bearings of a design, one by one and all together.
%   L = gbd.maint.life(res)
%   L = gbd.maint.life(res, brg)
%   L = gbd.maint.life('set', L10_h, kind, count)
%   R = gbd.maint.life('reliability', L, t_h)
%   t_h = gbd.maint.life('period', L, R)
%
%   res   a gbd.run result; brg the bearings chosen for it (gbd.cad.bearingSelections), []
%         for none. The second form takes lives L10_h [h] as they are, with the kind
%         'roller' (default) or 'ball' of each and how many there are of it (default 1).
%   L has the fields
%     items       one per bearing part: key (of gbd.arch.parts; 'stageK_planets' for the
%                 planet bearings), label_tr, label_en, kind ('roller', 'ball' or 'plain'),
%                 count, L10_h [h], e, basis, designation, note_tr, note_en and share, its
%                 part in the failures of the set. basis:
%                   selected   the published rating C of the chosen bearing, from the
%                              catalogue or the aircraft table, under the design's duty:
%                              L10 = L10_req (C/C_req)^p
%                   required   no bearing is chosen yet: the least life the design asks for
%                   design     planet rollers, which the design sizes itself: the life of
%                              the most heavily loaded planet over the duty
%                   plain      a plain bearing, which has no fatigue life: NaN
%                   unloaded   a bearing no load reaches: Inf
%     L10_h       the life of the set [h]: 90 % of the boxes reach it without a fatigued
%                 bearing; NaN when no life is known
%     e           the slope of its scatter (Weibull) at that life
%     n           the bearings counted, n_required those of them not chosen yet
%     note_tr, note_en   what the life of the set rests on, '' without a design
%   R(t) is the chance that the box runs t hours without a fatigued bearing, and the period
%   the time at which that chance has fallen to R (0 < R < 1, otherwise NaN).
%
%   The box runs on while every bearing does, so the chances multiply:
%     R(t) = exp(-ln(1/0.9) Σ n_i (t/L_i)^e_i)
%   which for one slope is L_set = (Σ n_i L_i^-e)^(-1/e). e is 9/8 for roller and 10/9 for
%   ball bearings. Source of both: Zaretsky and others, NASA/TM-2007-215019, equations (3)
%   and (11), Table 1 (slopes 1.125 and 1.11). The gears are left out: in that table the
%   nine gears together last 16,680 h, the bearings 774 h. The basic life L10 is used, without
%   the factors for the oil and its cleanliness.
%   Error gbd:maint:life for an unknown word.

if ischar(what) || isstring(what)
    switch char(what)
        case 'set'
            out = setOf(given(varargin{:}));
        case 'reliability'
            [L, t] = varargin{:};
            out = nan(size(t));
            k = counted(L.items);
            if any(k)
                out = arrayfun(@(x) exp(-log(1 / 0.9) * sum(damage(L.items(k), x))), t);
            end
        case 'period'
            [L, R] = varargin{:};
            out = arrayfun(@(x) periodOf(L.items, x), R);
        otherwise
            error('gbd:maint:life', 'life: unknown word ''%s''.', char(what));
    end
    return
end
brg = [];
if ~isempty(varargin)
    brg = varargin{1};
end
out = setOf(ofDesign(what, brg));
end

function L = setOf(items)
% The bearings as a set.
L = struct('items', items, 'L10_h', NaN, 'e', NaN, 'n', 0, 'n_required', 0, 'note_tr', '', 'note_en', '');
k = counted(items);
L.L10_h = periodOf(items, 0.9);
if any(k)
    share = damage(items(k), L.L10_h);
    L.e = sum(share .* [items(k).e]);
    shares = num2cell(share);
    [L.items(k).share] = shares{:};
    L.n = sum([items(k).count]);
    required = k & strcmp({items.basis}, 'required');
    L.n_required = sum([items(required).count]);
    note = gbd.calc.shared.say('maint_life_set', L.n);
    if L.n_required > 0
        least = floor(items(find(required, 1)).L10_h);
        more = gbd.calc.shared.say('maint_life_required', L.n_required, least);
        if ~any(strcmp({items.basis}, 'selected'))
            more = gbd.calc.shared.say('maint_life_required_all', least);
        end
        note = strcat(note, {' '}, more);
        if any(k & strcmp({items.basis}, 'design'))
            note = strcat(note, {' '}, gbd.calc.shared.say('maint_life_design'));
        end
    end
    [L.note_tr, L.note_en] = note{:};
end
end

function k = counted(items)
% The bearings with a life that ends; one the box holds none of does not count.
k = isfinite([items.L10_h]) & [items.L10_h] > 0 & [items.count] > 0;
end

function d = damage(items, t)
% n (t/L)^e of each: 1 in all at the life of the set.
d = [items.count] .* (t ./ [items.L10_h]) .^ [items.e];
end

function t = periodOf(items, R)
% The time at which the reliability is R; Newton's method on logarithms, where the sum is
% nearly a straight line (exactly one for equal slopes).
t = NaN;
items = items(counted(items));
if isempty(items) || ~(R > 0 && R < 1)
    return
end
goal = log(log(1 / R) / log(1 / 0.9));
x = log(min([items.L10_h]));
for k = 1:100
    d = damage(items, exp(x));
    step = (log(sum(d)) - goal) * sum(d) / sum(d .* [items.e]);
    x = x - step;
    if abs(step) < 1e-14
        break
    end
end
t = exp(x);
end

% ---------------------------------------------------------------- the bearings

function items = given(L10_h, kind, count)
% Lives given as numbers.
if nargin < 2
    kind = 'roller';
end
if nargin < 3
    count = 1;
end
kind = cellstr(kind);
items = newItem();
for k = 1:numel(L10_h)
    items(k) = newItem(sprintf('given%d', k), {'', ''}, kind{min(k, end)}, count(min(k, end)), L10_h(k), 'given', '', {'', ''});
end
end

function items = ofDesign(res, brg)
% The main bearings of the design in the order of its parts, then the planet bearings.
items = newItem();
P = gbd.arch.parts(res);
for b = P.bearings
    % the design sizes one roller for the two alike ones of a gear shaft, and one idler
    % shaft for its two alike ones
    count = 1;
    if endsWith(b.key, '_roller')
        count = 2;
    end
    if startsWith(b.key, 'idler')
        count = 2 * count;
    end
    kind = 'roller';
    if strcmp(b.type, 'QJ')
        kind = 'ball';
    end
    L10 = b.in.L10_req;
    basis = 'required';
    name = '';
    note = gbd.calc.shared.say('maint_note_required', floor(L10));
    row = chosen(b, brg);
    if b.ref.C_req == 0
        L10 = Inf;
        basis = 'unloaded';
        note = gbd.calc.shared.say('maint_note_unloaded');
    elseif ~isempty(row)
        L10 = b.in.L10_req * (row.C / b.ref.C_req)^b.ref.p;
        basis = 'selected';
        name = char(row.designation);
        note = strcat(gbd.calc.shared.say('maint_note_selected', name), {' '}, ...
            gbd.calc.shared.say('maint_note_life', floor(L10)));
    end
    items(end + 1) = newItem(b.key, {b.label_tr, b.label_en}, kind, count, L10, basis, name, note); %#ok<AGROW>
end
for s = P.planetary
    label = gbd.calc.shared.say(['maint_part_planet_' s.bearing], erase(s.key, 'stage'));
    if strcmp(s.bearing, 'plain')
        items(end + 1) = newItem([s.key '_planets'], label, 'plain', s.N, NaN, 'plain', '', ...
            gbd.calc.shared.say('maint_note_plain')); %#ok<AGROW>
    else
        hours = s.ref.brg.L10_mission * (s.in.L10_req / gbd.arch.stage.leastL10(s.in));
        if isfield(s.ref.brg, 'L_nm')       % with tilt, clearance and oil
            hours = min(hours, s.ref.brg.L_nm);
        end
        items(end + 1) = newItem([s.key '_planets'], label, 'roller', s.N, hours, 'design', '', ...
            strcat(gbd.calc.shared.say('maint_note_design'), {' '}, ...
            gbd.calc.shared.say('maint_note_life', floor(hours)))); %#ok<AGROW>
    end
end
end

function row = chosen(b, brg)
% The row of the bearing chosen for a part (gbd.calc.bearing.rowOf), [] for none.
row = [];
if isempty(brg)
    return
end
position = regexprep(b.key, {'^inp_', '_QJ$'}, {'pinion_', '_qj'});
k = find(ismember({brg.position}, {position, regexprep(position, '_(in|out)$', '')}), 1, 'last');
if isempty(k)
    return
end
row = gbd.calc.bearing.rowOf(brg(k).designation);
end

function i = newItem(key, label, kind, count, L10_h, basis, designation, note)
% One bearing part; without arguments the empty list.
if nargin == 0
    i = struct('key', {}, 'label_tr', {}, 'label_en', {}, 'kind', {}, 'count', {}, 'L10_h', {}, 'e', {}, ...
        'basis', {}, 'designation', {}, 'note_tr', {}, 'note_en', {}, 'share', {});
    return
end
slope = struct('roller', 9 / 8, 'ball', 10 / 9, 'plain', NaN);
i = struct('key', key, 'label_tr', label{1}, 'label_en', label{2}, 'kind', kind, 'count', count, ...
    'L10_h', L10_h, 'e', slope.(kind), 'basis', basis, 'designation', designation, 'note_tr', note{1}, ...
    'note_en', note{2}, 'share', 0);
end
