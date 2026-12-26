function M = measures(res, ids, opt)
%MEASURES How good a design is for each goal.
%   M = gbd.goal.measures(res)
%   M = gbd.goal.measures(res, ids, opt)
%
%   res is a run result or a design in that form (gbd.goal.asResult), ids the goals to
%   measure (cellstr, all that are available by default; not 'mix', which gbd.goal.mix makes
%   of the others). M has a field for each, a struct with
%     value    the measure in the unit of gbd.goal.catalog, NaN when it cannot be calculated
%     items    what it is made of: a struct array with key, name_tr, name_en and value, in the
%              unit of the measure (of overhaul the share of each bearing in the failures, of
%              quiet that of each mesh in the sound power, of margin the reserve of the check
%              that ends it)
%     note_tr, note_en   why there is no value; with one '', or what it leaves out (cost)
%   The measures:
%     mass        the mass estimate of the search [kg] (L.mass.total)
%     efficiency  the power lost at the maximum continuous power [% of it]
%                 (gbd.calc.efficiency.designLosses with the flank roughness opt.Ra, 0.3 µm)
%     overhaul    the time to the first overhaul [h]: how long opt.pct of the gearboxes run
%                 without a fatigued bearing (gbd.maint.life; the percentage the maintenance
%                 page proposes), with the lightest catalogue bearing that fits every main
%                 position (gbd.goal.mainBearings)
%     size        the envelope of the housing [mm]: opt.size 'diameter' (D_z), 'length' (L_g)
%                 or 'offset' (the distance of the propeller axis from the engine axis; 0 for a
%                 coaxial architecture), of the layout of the design; the housing of the CAD
%                 model has its flanges and bosses besides
%     cost        what the shop charges for the made parts of one gearbox of a lot [TRY]
%                 (gbd.prod.plan with the settings opt.prod). Only the lines with a price count:
%                 the general price list has none for the material, forging, casting, plating
%                 and some tests, and the note names them. It is the same list for every design,
%                 so two of them can be compared by the work they need, not by their full
%                 cost. Bought parts never count: their price hangs on the designation
%     margin      load reserve [×] (gbd.goal.reserve)
%     quiet       noise index in cruise [dB] (gbd.calc.noise.index)

G = gbd.goal.catalog();
if nargin < 2 || isempty(ids)
    ids = {G([G.available]).id};
    ids = ids(~strcmp(ids, 'mix'));
end
if nargin < 3
    opt = struct();
end
d = struct('Ra', gbd.calc.efficiency.conditions().Ra, 'pct', [], 'size', 'diameter', 'prod', []);
for f = reshape(fieldnames(opt), 1, [])
    d.(f{1}) = opt.(f{1});
end
opt = d;
if isempty(opt.pct)
    opt.pct = proposed();
end
M = struct();
L = res.R.best;
none = struct('key', {}, 'name_tr', {}, 'name_en', {}, 'value', {});
for id = reshape(cellstr(ids), 1, [])
    m = struct('value', NaN, 'items', none, 'note_tr', '', 'note_en', '');
    switch id{1}
        case 'mass'
            m.value = L.mass.total;
            m.items = massItems(L, none);
        case 'efficiency'
            D = gbd.calc.efficiency.designLosses(res, struct('Ra', opt.Ra));
            if D.complete
                m.value = 100 * D.P_loss / D.P_in;
            else
                [m.note_tr, m.note_en] = deal(D.missing(1).reason_tr, D.missing(1).reason_en);
            end
            m.items = lossItems(D, none);
        case 'overhaul'
            life = gbd.maint.life(res, gbd.goal.mainBearings(res));
            m.value = gbd.maint.life('period', life, opt.pct / 100);
            [m.note_tr, m.note_en] = deal(life.note_tr, life.note_en);
            for i = life.items
                if i.share > 0
                    m.items(end + 1) = item(i.key, i.label_tr, i.label_en, i.share);
                end
            end
        case 'size'
            x = L.key.offset;
            x(isnan(x)) = 0;
            v = struct('diameter', L.env.D_z, 'length', L.env.L_g, 'offset', x);
            m.value = v.(opt.size);
        case 'cost'
            m = costOf(res, opt.prod, m);
        case 'margin'
            [m.value, first] = gbd.goal.reserve('design', res);
            if ~isempty(first)
                [tr, en] = checkName(res, first);
                m.items(1) = item([first.part ' ' first.quantity], tr, en, first.k);
            end
        case 'quiet'
            op = gbd.calc.noise.point(res.R.in, 1000 * res.params.P_MC_kW);
            [m.value, m.items] = noiseOf(res, op, none);
        otherwise
            error('gbd:goal:unknown', 'There is no measure of the goal "%s".', id{1});
    end
    M.(id{1}) = m;
end
end

function p = proposed()
% The percentage the maintenance page proposes.
persistent kept
if isempty(kept)
    kept = gbd.maint.reliability().proposed;
end
p = kept;
end

function i = item(key, tr, en, value)
i = struct('key', key, 'name_tr', tr, 'name_en', en, 'value', value);
end

function I = massItems(L, I)
% The groups of the mass breakdown: gears and carriers, shafts, bearings, housing, the rest.
m = L.mass;
f = fieldnames(m);
own = {'shafts', 'bearings', 'housing', 'coupling', 'fasteners', 'total', 'prop_shaft', 'drawn'};
gears = sum(cellfun(@(x) m.(x), setdiff(f, own)));
v = {'gears', gears; 'shafts', m.shafts; 'bearings', m.bearings; 'housing', m.housing; 'rest', m.coupling + m.fasteners};
for k = 1:size(v, 1)
    I(end + 1) = item(v{k, 1}, gbd.ui.str(['goal_part_' v{k, 1}], 'tr'), gbd.ui.str(['goal_part_' v{k, 1}], 'en'), v{k, 2}); %#ok<AGROW>
end
end

function I = lossItems(D, I)
% The losses by kind, in percent of the power.
for kind = {'mesh', 'bearing', 'windage'}
    P = [D.items(strcmp({D.items.kind}, kind{1})).P];
    I(end + 1) = item(kind{1}, gbd.ui.str(['goal_part_' kind{1}], 'tr'), gbd.ui.str(['goal_part_' kind{1}], 'en'), ...
        100 * sum(P(~isnan(P))) / D.P_in); %#ok<AGROW>
end
end

function [tr, en] = checkName(res, first)
% The check of gbd.goal.reserve that ends the reserve, in words.
P = gbd.arch.parts(res);
tag = '';
e = P.meshes(strcmp({P.meshes.key}, first.part));
if ~isempty(e) && ~isempty(e.tag)
    tag = [',' e.tag];
end
name = regexprep(first.quantity, {'^([^,]+)', '^S_F(\d)'}, {['$1' tag], 'S_F,$1'});
[tr, en] = gbd.diff.quantity(name, regexp([first.part ' '], '^stage\d|^[^ ]+', 'match', 'once'), numel(unique({P.meshes.entry})));
if isempty(tr)
    [tr, en] = deal(first.quantity);
end
end

function [v, I] = noiseOf(res, op, I)
% The noise index in cruise and the share of each mesh in the sound power behind it.
[v, D] = gbd.calc.noise.index(gbd.calc.noise.meshes(res.arch, res.R.best, op.mc), op.cruise / op.mc);
P = gbd.arch.parts(res).meshes;
if isnan(v) || numel(P) ~= numel(D)
    return
end
p = arrayfun(@(x) sum(10.^(x.level / 10)), D);
for k = 1:numel(P)
    I(end + 1) = item(P(k).key, P(k).label_tr, P(k).label_en, p(k) / sum(p)); %#ok<AGROW>
end
end

function m = costOf(res, settings, m)
% The cost of the lines with a price, by part, and what has none.
Q = gbd.prod.plan(gbd.cad.partPlan(res), settings, res);
total = 0;
lost = cell(0, 2);
for q = Q.items
    if strcmp(q.part.make_buy, 'buy')
        continue
    end
    L = reshape(q.cost.lines, 1, []);
    priced = ~isnan([L.price]);
    if isempty(q.route.ops) || any(isnan([L(priced).cost]))     % a time that is not known
        [m.note_tr, m.note_en] = deal(sprintf(gbd.ui.str('goal_cost_none', 'tr'), q.part.name_tr), ...
            sprintf(gbd.ui.str('goal_cost_none', 'en'), q.part.name_en));
        return
    end
    c = sum([L(priced).cost]) * max([q.part.qty, 1]);
    total = total + c;
    m.items(end + 1) = item(q.part.id, q.part.name_tr, q.part.name_en, c);
    for x = L(~priced)
        lost(end + 1, :) = {x.item_tr, x.item_en}; %#ok<AGROW>
        if startsWith(x.item, 'material_')
            lost(end, :) = {gbd.ui.str('goal_cost_material', 'tr'), gbd.ui.str('goal_cost_material', 'en')};
        end
    end
end
if isempty(m.items)
    return
end
m.value = total;
[m.note_tr, m.note_en] = deal(gbd.ui.str('goal_cost_all', 'tr'), gbd.ui.str('goal_cost_all', 'en'));
if ~isempty(lost)
    [~, k] = unique(lost(:, 1), 'stable');
    m.note_tr = sprintf(gbd.ui.str('goal_cost_known', 'tr'), strjoin(lost(k, 1), '; '));
    m.note_en = sprintf(gbd.ui.str('goal_cost_known', 'en'), strjoin(lost(k, 2), '; '));
end
end
