function m = physics(x, kind)
%PHYSICS How a metal of a design conducts heat, expands and gives way.
%   m = gbd.mat.physics(id, like)   of a grade of gbd.mat.data('grades')
%   m = gbd.mat.physics(p)          of the part p of a part plan: its grade
%   m = gbd.mat.physics(in, kind)   of the parts of a kind (gbd.mat.of: 'gear', 'ring', 'pin', 'shaft',
%                                   'carrier', 'housing', 'bearing'), in the inputs of a run (R.in)
%   Fields of m:
%     id            the grade; the class of the material where a part has no grade
%     k, cp, alpha  [W/(m·K)], [J/(kg·K)], [1/K] (gbd.therm.material). A mean expansion up to more than
%                   250 °C is not taken: no part here gets that hot, and it is too large
%     E, nu         [MPa], [-] (gbd.therm.elastic)
%     rho           [kg/m³]
%     limit         the highest stress a fit may cause in it [MPa]. A casting that has none of its
%                   own: its yield strength over the casting factor of 1.25, as for A357
%     filled        the names of the values nobody gives for the grade, a cellstr. They are those of a
%                   metal of the same kind (assumption of the app)
%     like          the id of that metal, '' when nothing is missing: the class of the steels of
%                   such a part ('carb_steel', 'nitr_steel', 'bearing_steel'), or like where it is
%                   given; A357 for aluminium, WE43 for magnesium, TI64 for titanium
%   Error gbd:therm:material for an id the library does not have.

if ischar(x) || isstring(x)
    id = char(x);
    class = 'carb_steel';
    if nargin > 1
        class = kind;
    end
elseif isfield(x, 'material')
    [id, class] = deal('', x.material);
    if isfield(x, 'grade')
        id = char(x.grade);
    end
else
    id = gbd.mat.of(x, kind);
    class = 'carb_steel';
    if strcmp(kind, 'ring')
        class = 'nitr_steel';
    elseif strcmp(kind, 'bearing')
        class = 'bearing_steel';
    end
end
if isempty(id)
    id = class;
end
persistent kept of
[~, stamp] = gbd.mat.data('values');
if isempty(kept) || ~strcmp(of, stamp)
    [kept, of] = deal(containers.Map(), stamp);
end
key = [id '/' class];
if ~isKey(kept, key)
    kept(key) = read(id, class);
end
m = kept(key);
end

function m = read(id, class)
own = both(id);
names = {'k', 'cp', 'alpha', 'E', 'nu', 'rho'};
filled = names(cellfun(@(f) isnan(own.(f)), names));
m = struct('id', id, 'k', own.k, 'cp', own.cp, 'alpha', own.alpha, 'E', own.E, 'nu', own.nu, 'rho', own.rho, ...
    'limit', own.limit, 'filled', {filled}, 'like', '');
if any(strcmp(id, {'carb_steel', 'nitr_steel', 'bearing_steel', 'a357'}))
    return
end
family = gbd.mat.grade(id).family;
if isnan(m.limit) && any(strcmp(family, {'aluminium', 'magnesium'}))
    m.limit = gbd.mat.value(id, 'Rp02', 20) / gbd.audit.limit('liner_cold', 'W');
end
if isempty(filled)
    return
end
switch family
    case 'aluminium'
        class = 'a357';
    case 'magnesium'
        class = 'WE43';
    case 'titanium'
        class = 'TI64';
    otherwise
        if ~any(strcmp(class, {'nitr_steel', 'bearing_steel'}))
            class = 'carb_steel';
        end
end
like = both(class);
for f = filled
    m.(f{1}) = like.(f{1});
end
m.like = class;
end

function m = both(id)
m = gbd.therm.elastic(id);
q = gbd.therm.material(id);
x = gbd.mat.takes(id, 'thermal');
if x.alpha_hi > 250
    q.alpha = NaN;
end
[m.k, m.cp, m.alpha, m.rho] = deal(q.k, q.cp, q.alpha, q.rho);
end
