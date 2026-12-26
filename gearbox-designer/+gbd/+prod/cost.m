function K = cost(part, r, B, h, opts)
%COST The time and the cost of one piece of a part, line by line.
%   K = gbd.prod.cost(part, r, B, h)
%   K = gbd.prod.cost(part, r, B, h, opts)
%     part, r, B, h   the part, its route, its blank and its heat treatment ([] for none)
%     opts            every field optional
%       rate_mode   'general' (default): the fees of data/production/rates.csv, a price of
%                   rates counts before them; 'shop': the prices of rates alone, nothing is
%                   filled in from the general model
%       rates       the price list: a table with item, price and source (gbd.prod.readShop);
%                   an empty price (NaN) is missing, 0 is a price
%       currency    of the price list ['TRY']. The fees of the general model are in TRY and
%                   are never converted: with another currency they are missing
%       batch       gearboxes whose parts are made together [1]. A lot is batch times the
%                   quantity of the part; it shares the set-up, and the furnace loads and
%                   coupons it needs (gbd.prod.loads)
%       times       the operation times of the shop (gbd.prod.opTime)
%       furnace     the size of its furnace (gbd.prod.loads)
%       grade       the material (gbd.prod.grade); it names the material on the price list
%   K has the fields of gbd.prod.shape('cost'). Its lines, in the order of the route:
%     an operation of the shop   its time [min per piece] at the hourly rate of its machine
%     a service                  forging, ring rolling and casting by the mass of the blank,
%                                plating and coating by the piece; no time of the shop
%     a coupon                   microhardness after carburizing or nitriding, a tensile test
%                                after quenching and tempering or T6: one per furnace load, an
%                                assumption
%     the bearing, the material  by the piece; by the mass of the blank
%   time_min is the sum of the times. time_lo and time_hi are the sums of the ranges of the
%   operations (gbd.prod.opTime): every one of them fast, every one slow. cost_lo and cost_hi
%   are the cost at these times. cost is the sum of the lines, NaN as soon as one price
%   is missing: a sum of the rest would look like the cost. missing names those items, each
%   once; the id item is its row of the price list. An operation whose time is not known is
%   there as time_<operation>, and time_min is NaN too.
%   assumed counts the lines whose time or price rests on an assumption, label says where the
%   prices come from (gbd.prod.costLabel). Not in the cost: special tools, fixtures,
%   programming, assembly, transport, tax and profit (dictionary: cost_scope).

if nargin < 5
    opts = struct();
end
opts = costOptions(opts);
run = opts.batch * max([part.qty, 1]);
coupon = struct('carburize', 'test_hardness', 'nitride', 'test_hardness', 'quench_temper', 'test_tensile', ...
    'heat_t6', 'test_tensile');            % the test of each heat treatment
O = gbd.prod.data('operations');
L = gbd.prod.shape('lines');
gone = gbd.prod.shape('missing');
for o = reshape(r.ops, 1, [])
    if O.time_model(O.op == o.op) == "service"
        add(service(o, part, B), {'', ''});
    else
        t = gbd.prod.opTime(o.op, part, r, B, h, struct('run', run, 'times', opts.times, ...
            'furnace', {opts.furnace}));
        s = blankLine(o.machine, (t.main + t.aux + t.setup) / 60, 'h');
        [s.op, s.machine, s.main_min, s.aux_min, s.setup_min] = deal(o.op, o.machine, t.main, t.aux, t.setup);
        [s.lo_min, s.hi_min] = deal(t.lo, t.hi);
        add(s, {t.source_tr, t.source_en});
    end
    if isfield(coupon, o.op)
        s = blankLine(coupon.(o.op), gbd.prod.loads(part, blankAt(r, B, o.op), o.op, run, opts.furnace) / run, 'sample');
        s.op = o.op;
        add(s, say('cost_source_coupon'));
    end
end
if ~strcmp(part.make_buy, 'buy')
    s = blankLine(['material_' materialOf(part, opts.grade)], B.mass_kg, 'kg');
    add(s, {'', ''});
end

[~, first] = unique({gone.item}, 'stable');
paid = [L.cost];
ends = {paid, paid};
timed = strcmp({L.unit}, 'h');
ends{1}(timed) = [L(timed).price] .* [L(timed).lo_min] / 60;
ends{2}(timed) = [L(timed).price] .* [L(timed).hi_min] / 60;
K = struct('lines', L, 'time_min', sum([L.main_min] + [L.aux_min] + [L.setup_min]), ...
    'time_lo', sum([L.lo_min]), 'time_hi', sum([L.hi_min]), ...
    'cost', sum(paid), 'cost_lo', sum(ends{1}), 'cost_hi', sum(ends{2}), ...
    'missing', gone(first), ...
    'assumed', nnz(contains({L.source_tr}, 'uygulamanın varsayımı', 'IgnoreCase', true)), ...
    'label_tr', '', 'label_en', '');
[K.label_tr, K.label_en] = gbd.prod.costLabel(L, opts);

    function add(s, timeSource)
        % A line with its price, its cost and its source; what it lacks joins gone.
        name = itemName(s.item, part, opts.grade);
        [s.item_tr, s.item_en] = name{:};
        [s.price, from] = priceOf(s.item, name, opts);
        s.cost = s.price * s.amount;
        s.missing = isnan(s.cost);
        if isnan(s.price) || (isnan(s.amount) && ~isnan(s.main_min))
            gone(end + 1) = struct('item', s.item, 'item_tr', s.item_tr, 'item_en', s.item_en, 'unit', s.unit);
        end
        if isnan(s.main_min)
            what = say('cost_item_time', {o.name_tr, o.name_en});
            gone(end + 1) = struct('item', ['time_' s.op], 'item_tr', what{1}, 'item_en', what{2}, 'unit', 'h');
            from = say('cost_missing_time', {o.name_tr, o.name_en}, from);
        end
        if ~isempty(timeSource{1})
            key = 'cost_source_time';
            if strcmp(s.unit, 'sample')
                key = 'cost_source_amount';
            end
            from = say(key, from, timeSource);
        end
        [s.source_tr, s.source_en] = from{:};
        s.basis = gbd.prod.basis(s.source_tr);
        L(end + 1) = orderfields(s, gbd.prod.shape('lines'));
    end
end

function s = blankLine(item, amount, unit)
s = struct('op', '', 'machine', '', 'main_min', 0, 'aux_min', 0, 'setup_min', 0, 'lo_min', 0, 'hi_min', 0, 'item', item, 'item_tr', '', ...
    'item_en', '', 'amount', amount, 'unit', unit, 'price', NaN, 'cost', NaN, 'missing', true, 'basis', '', ...
    'source_tr', '', 'source_en', '');
end

function s = service(o, part, B)
% The line of an operation that is done outside, or of a bought part.
s = blankLine(['service_' o.op], 1, 'piece');
if strcmp(o.op, 'buy')
    s.item = ['bearing_' bearingOf(part)];
elseif any(strcmp(o.op, {'forge', 'ring_roll', 'cast'}))
    [s.amount, s.unit] = deal(B.mass_kg, 'kg');
end
[s.op, s.machine] = deal(o.op, o.machine);
end

function id = materialOf(part, grade)
% The id of the material on the price list: the grade, or the material of the plan.
id = part.material;
if ~isempty(grade)
    id = grade.id;
end
id = regexprep(id, '\W', '_');
end

function id = bearingOf(part)
% The id of a bought part on the price list: its designation, or the part itself.
id = part.id;
if ~isempty(part.bearing) && ~isempty(part.bearing.designation)
    id = regexprep(part.bearing.designation, '\W', '_');
end
end

function t = itemName(item, part, grade)
% The name of an item of the price list, {tr, en}.
T = gbd.prod.data('rates');
k = find(T.item == item, 1);
if ~isempty(k)
    t = {char(T.name_tr(k)), char(T.name_en(k))};
elseif startsWith(item, 'material_')
    if isempty(grade)
        M = gbd.cad.material(part.material);
        t = say('cost_item_material', {M.name_tr, M.name_en});
    else
        t = say('cost_item_material', grade.name);
    end
elseif ~isempty(part.bearing) && ~isempty(part.bearing.designation)
    t = say('cost_item_bearing', part.bearing.designation);
else
    t = say('cost_item_unselected', {part.name_tr, part.name_en});
end
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end
