function h = heat(part, g, opts)
%HEAT The heat treatment a part needs, why, and what it does to the part.
%   h = gbd.prod.heat(part, g)
%   h = gbd.prod.heat(part, g, opts)
%
%   part a gbd.cad.newPart, g its material (gbd.prod.grade); the material decides the
%   treatment. [] for a bought part, whose maker treats it. opts, every field optional:
%     res        the gbd.run result the part comes from: gives the load of a gear or a planet
%                pin and the ISO 6336-5 quality of the design's steel
%     p0, R, E   the contact by hand instead [MPa, mm, MPa] (gbd.prod.neededDepth)
%     k          depth over that of the largest shear stress (2)
%     quality    'ML', 'MQ' or 'ME'; without res or a value MQ
%     depth_lo, depth_hi   the depth of the drawing, after grinding [mm]
%     stock      metal the grinding takes off per flank or per side [mm]: gbd.prod.groundCase
%                for a carburized gear, 0.15 for another carburized part, 0 for a nitrided
%                one, 0.05 above 0.6 mm of nitriding depth
%     T_C, Cs    carburizing temperature (927 °C) and carbon of the surface (0.80 %)
%   Fields of h (gbd.prod.shape('heat')): process, the heat_class of g; depth_lo, depth_hi,
%   limit_HV, stock, before_lo, before_hi and time_h of gbd.prod.caseDesign (NaN for a part
%   without a hard layer; time_h is NaN for nitriding, the workshop gives it); case_HRC and
%   core_HRC of the grade; iso_grade, '' for a part without teeth; source_tr, source_en.
%   checks: 'process' says why the part gets this treatment, a finding when the grade does
%   not suit the part (gbd.prod.gradeChecks); 'distortion' how the treatment changes the
%   shape and what is done about it, its value the stock. For a carburized gear it is a
%   finding when the stock is too thin to clean the flanks or takes too much of the hard
%   layer, its limit the one it breaks, else the least; between them those of
%   gbd.prod.caseDesign.
%   Without a load the depth of a tooth follows its module alone. A planet pin gets the 1.0 to
%   1.5 mm (assumption of the app), and the check 'wall' looks whether a hollow one is thick
%   enough for it; a carburized part without teeth or rollers has no rule, its depth must be
%   given.
%   Defaults: furnace and carbon from the Pyrowear 53 data sheet of Carpenter, stock from
%   gbd.prod.grindStock and Aubert & Duval, GKH brochure, p. 12 (0.05 mm). Up to 0.6 mm no
%   stock is left for the white layer of nitriding: the furnace keeps it below 0.010 mm, which
%   the route and the inspection plan ask for.

h = [];
if strcmp(part.make_buy, 'buy')
    return
end
o = struct('res', [], 'p0', NaN, 'R', NaN, 'E', NaN, 'k', 2, 'quality', '', 'depth_lo', [], 'depth_hi', [], ...
    'stock', [], 'T_C', 927, 'Cs', 0.80);
if nargin > 2 && ~isempty(opts)
    for f = reshape(fieldnames(opts), 1, [])
        if ~isempty(opts.(f{1}))
            o.(f{1}) = opts.(f{1});
        end
    end
end
process = g.heat_class;
h = struct('process', process, 'depth_lo', NaN, 'depth_hi', NaN, 'limit_HV', [NaN, NaN], 'stock', NaN, ...
    'before_lo', NaN, 'before_hi', NaN, 'case_HRC', [g.case_HRC_lo, g.case_HRC_hi], ...
    'core_HRC', [g.core_HRC_lo, g.core_HRC_hi], 'iso_grade', '', 'time_h', NaN, 'checks', [], ...
    'source_tr', '', 'source_en', '');

% ---------------------------------------------------------------- the hard layer
key = process;
if strcmp(process, 'carburize') && isempty(part.gear)
    key = 'carburize_part';               % no window of a tooth in it
end
source = say(['heat_from_' key]);
own = gbd.calc.check();
D = [];
if any(strcmp(process, {'carburize', 'nitride'}))
    [q, more] = layerOf(part, g, o);
    if strcmp(q.contact, 'tooth')
        h.iso_grade = q.quality;
    end
    if isempty(o.stock) && strcmp(process, 'carburize') && ~isempty(part.gear)
        [D, q.stock] = gbd.prod.groundCase(q, part.gear.d, part.gear.alpha_n);
    else
        D = gbd.prod.caseDesign(q);
        if isempty(o.stock) && strcmp(process, 'nitride') && D.depth_hi > 0.6
            q.stock = 0.05;                % the thick layer leaves a skin to grind off
            D = gbd.prod.caseDesign(q);
        end
    end
    for f = {'depth_lo', 'depth_hi', 'limit_HV', 'before_lo', 'before_hi', 'time_h'}
        h.(f{1}) = D.(f{1});
    end
    h.stock = q.stock;
    own = [D.checks, wall(part, h)];
    for t = more
        source = strcat(source, {' '}, say(t{1}));
    end
elseif strcmp(part.kind, 'pin')            % hard all through: the rollers run on the bare steel
    q = layerOf(part, g, o);
    D = gbd.prod.caseDesign(q);
    own = D.checks(strcmp({D.checks.id}, 'surface_hardness'));
end
[h.source_tr, h.source_en] = source{:};

% ---------------------------------------------------------------- why, and what it does
W = gbd.prod.gradeChecks(part, g, o.res);
W = W(startsWith({W.code}, 'materials_class'));
if isempty(W)
    args = {};
    if strcmp(process, 'through')
        args = {hardness(h.core_HRC)};
    end
    why = say(['heat_why_' process '_' part.kind], args{:});
    first = gbd.calc.check('process', say('heat_check_process'), 'pass', NaN, NaN, '–', why);
else
    first = gbd.calc.check('process', say('heat_check_process'), 'finding', NaN, NaN, '–', ...
        strcat({W(1).msg_tr, W(1).msg_en}, {' '}, {W(1).action_tr, W(1).action_en}));
end
h.checks = [first, own, distortion(part, h, D)];
end

function [q, more] = layerOf(part, g, o)
% The input of gbd.prod.caseDesign for a part, and the keys of the sources to be added.
more = {};
q = struct('process', g.heat_class, 'contact', 'none', 'quality', 'MQ', 'mn', NaN, 'san', NaN, 'p0', o.p0, ...
    'R', o.R, 'E', o.E, 'k', o.k, 'HV', gbd.prod.hrcToHv(g.case_HRC_lo), 'core', [g.core_HRC_lo, g.core_HRC_hi], ...
    'depth_lo', o.depth_lo, 'depth_hi', o.depth_hi, 'stock', o.stock, 'T_C', o.T_C, 'Cs', o.Cs, 'C0', g.C_pct, 'why', {{}});
switch g.heat_class
    case 'nitride'
        q.HV = g.case_HV;
    case 'through'
        q.HV = gbd.prod.hrcToHv(g.core_HRC_lo);
end
given = ~isempty(o.depth_lo) || ~isempty(o.depth_hi);
c = [];
switch part.kind
    case {'gear', 'ring'}
        q.contact = 'tooth';
        q.mn = part.gear.mn;
        q.san = gbd.prod.tipThickness(part.gear);
        c = gearLoad(o.res, part);
        if ~isempty(o.quality)
            q.quality = o.quality;
        elseif ~isempty(c)
            q.quality = c.quality;
        elseif strcmp(q.process, 'carburize')
            more{end + 1} = 'heat_from_quality';
        end
    case 'pin'
        q.contact = 'race';
        c = pinLoad(o.res, part);
        if ~isempty(c) && c.plain
            q.contact = 'film';
        end
        if strcmp(q.process, 'carburize') && ~given
            [q.depth_lo, q.depth_hi] = deal(1.0, 1.5);
            more{end + 1} = 'heat_from_pin';
        end
end
if ~isempty(c) && isnan(o.p0)
    [q.p0, q.R, q.E] = deal(c.p0, c.R, c.E);
end
if given
    more{end + 1} = 'heat_from_user';
end
if isempty(q.stock)
    q.stock = 0.15 * strcmp(q.process, 'carburize');
end
end

function c = wall(part, h)
% Whether tough steel is left inside the wall of a hollow carburized pin, whose bore hardens too.
% The share is that of a tooth tip, 0.56 of the thickness for the layers of both faces.
c = gbd.calc.check();
E = gbd.prod.envelope(part);
if ~(strcmp(part.kind, 'pin') && strcmp(h.process, 'carburize') && E.d > 0)
    return
end
[both, most] = deal(2 * h.before_hi, 0.56 * (E.D - E.d) / 2);
[state, key] = deal('pass', 'heat_ok_wall');
if both > most + 1e-9
    [state, key] = deal('finding', 'heat_bad_wall');
end
c = gbd.calc.check('wall', say('heat_check_wall'), state, both, most, 'mm', say(key, short((E.D - E.d) / 2), short(both), short(most)));
end

function c = distortion(part, h, D)
% What the treatment does to the shape of the part, and how the route takes care of it.
[stock, limit] = deal(NaN);
[state, args, key, why] = deal('pass', {}, h.process, {});
switch h.process
    case 'carburize'
        stock = h.stock;
        args = {short(stock)};
        key = 'carburize_other';
        if ~isempty(part.gear)
            [state, limit, why] = onFlanks(part.gear, h, D);
        end
    case 'nitride'
        stock = h.stock;
        if stock > 0
            key = 'nitride_stock';
            args = {short(stock)};
        end
    case 'through'
        if h.core_HRC(1) >= 58
            key = 'through_hard';
        end
end
unit = 'mm';
if isnan(stock)
    unit = '–';
end
if isempty(why)
    why = say(['heat_effect_' key], args{:});
end
c = gbd.calc.check('distortion', say('heat_check_distortion'), state, stock, limit, unit, why);
end

function [state, limit, why] = onFlanks(G, h, D)
% The stock on the flanks of the carburized gear G against what the distortion needs and what
% the hard layer D (gbd.prod.caseDesign) can give (gbd.prod.grindStock).
S = gbd.prod.grindStock(G.d, G.alpha_n, h.depth_lo);
why = say('heat_effect_carburize_small', short(h.stock));
if S.growth(2) > 0
    side = 'out';
    if G.internal
        side = 'in';
    end
    why = strcat(say('heat_effect_carburize_large', short(S.growth(1)), short(S.growth(2)), short(mean(S.growth))), ...
        {' '}, say(['heat_growth_' side], short(S.shift, 2)), {' '}, say('heat_growth_stock', short(h.stock), short(round(S.spread, 3), 2)));
end
if D.raised
    why = strcat(why, {' '}, say('heat_stock_raised', short(h.depth_lo)));
end
[state, limit] = deal('pass', S.least);
if h.stock < S.least - 1e-9
    state = 'finding';
    act = say('heat_stock_more');
    if S.least > S.most + 0.005 && 4 * S.least <= D.top - 0.1 + 1e-9
        act = say('heat_stock_deeper', short(4 * S.least));
    elseif S.least > S.most + 0.005
        act = say('heat_stock_module', short(4 * S.least), short(D.top));
    end
    why = strcat(say('heat_stock_low', short(h.stock), short(S.least)), {' '}, act);
elseif h.stock > S.most + 0.005 + 1e-9     % a fifth of the depth is a round number itself
    [state, limit] = deal('finding', S.most);
    act = say('heat_stock_less', short(min(S.take, floor(200 * S.most) / 200)));
    why = strcat(say('heat_stock_high', short(h.stock), short(S.most)), {' '}, act);
end
end

function t = hardness(x)
% A hardness band in words: '38–42', '–' when it is not known.
t = {'–', '–'};
if ~any(isnan(x))
    lo = short(x(1));
    hi = short(x(2));
    t = strcat(lo, '–', hi);
    if x(1) == x(2)
        t = lo;
    end
end
end

function t = short(x, n)
% A number in both languages with three digits, or n.
if nargin < 2
    n = 3;
end
t = {gbd.ui.fmt(x, 'tr', 'Significant', n), gbd.ui.fmt(x, 'en', 'Significant', n)};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
