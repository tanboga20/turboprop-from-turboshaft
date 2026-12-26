function p = manualPart(kind, v)
%MANUALPART A part from a few sizes, for the production tools without a design.
%   p = gbd.prod.manualPart(kind, v)   v a struct or a table of one row
%   T = gbd.prod.manualPart()          the sizes each kind takes: a table with kind, field,
%                                      unit and required
%
%   Lengths in mm, angles in degrees. Fields of v by kind, those in brackets optional:
%     gear      z, mn, b, bore, [alpha_n 20, beta 0, hand 'right' of a helical one, x 0, da]
%     ring      z, mn, b, [D_out by rule('ring_outer_modules'), alpha_n, beta, hand, x, da]
%     pin       d, L, [bore by rule('pin_bore_ratio')]
%     shaft     d_o, L, [d_i 0]
%     carrier   D, L, wall (of a plate), [volume_mm3]
%     housing   D, L, wall, [volume_mm3]
%   and for each kind [id 'manual_<kind>', name the name of the kind, qty 1]. A field that is
%   missing, empty or NaN counts as not given, so the rows of one table with the columns of
%   every kind will do.
%   Gear, ring and pin are the parts of gbd.cad.part of these sizes, a shaft is that of one
%   diameter without stations. A carrier or housing has no features; its volume is the one
%   given or, with the finding manual_volume, that of its two plates or of a cylindrical
%   shell closed at one end. The parameters have the source 'input:<field>'.
%   Error gbd:prod:manual for an unknown kind and for a missing or bad size, which it
%   names; gbd:cad:* where the sizes make no part.

SIZES = {
    'gear', 'z', '–', true; 'gear', 'mn', 'mm', true; 'gear', 'b', 'mm', true; 'gear', 'bore', 'mm', true
    'gear', 'alpha_n', '°', false; 'gear', 'beta', '°', false; 'gear', 'x', '–', false; 'gear', 'da', 'mm', false
    'ring', 'z', '–', true; 'ring', 'mn', 'mm', true; 'ring', 'b', 'mm', true; 'ring', 'D_out', 'mm', false
    'ring', 'alpha_n', '°', false; 'ring', 'beta', '°', false; 'ring', 'x', '–', false; 'ring', 'da', 'mm', false
    'pin', 'd', 'mm', true; 'pin', 'L', 'mm', true; 'pin', 'bore', 'mm', false
    'shaft', 'd_o', 'mm', true; 'shaft', 'L', 'mm', true; 'shaft', 'd_i', 'mm', false
    'carrier', 'D', 'mm', true; 'carrier', 'L', 'mm', true; 'carrier', 'wall', 'mm', true
    'carrier', 'volume_mm3', 'mm³', false
    'housing', 'D', 'mm', true; 'housing', 'L', 'mm', true; 'housing', 'wall', 'mm', true
    'housing', 'volume_mm3', 'mm³', false};
if nargin == 0
    p = cell2table(SIZES, 'VariableNames', {'kind', 'field', 'unit', 'required'});
    return
end
mine = SIZES(strcmp(SIZES(:, 1), kind), :);
if isempty(mine)
    error('gbd:prod:manual', 'A part of the kind ''%s'' cannot be entered by hand.', char(kind));
end
if istable(v)
    v = table2struct(v);
end
s = struct();                              % the sizes given
for k = 1:size(mine, 1)
    [name, required] = mine{k, [2 4]};
    x = given(v, name);
    if isempty(x) && required
        error('gbd:prod:manual', 'The part needs a value for %s.', name);
    elseif ~isempty(x) && ~(isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x) ...
            && (x > 0 || any(strcmp(name, {'x', 'beta', 'd_i', 'bore'})) && (x >= 0 || strcmp(name, 'x'))))
        error('gbd:prod:manual', 'The value of %s cannot be used.', name);
    end
    s.(name) = x;
end
if isfield(s, 'z') && s.z ~= round(s.z)
    error('gbd:prod:manual', 'The value of z must be a whole number.');
end
id = char(given(v, 'id'));
if isempty(id)
    id = ['manual_' kind];
end

switch kind
    case {'gear', 'ring'}
        G = struct('z', s.z, 'mn', s.mn, 'alpha_n', 20, 'b', s.b, 'beta', s.beta, 'x', s.x, 'da', s.da);
        if ~isempty(s.alpha_n)
            G.alpha_n = s.alpha_n;
        end
        if ~isempty(s.beta) && s.beta ~= 0
            G.hand = char(given(v, 'hand'));
            if isempty(G.hand)
                G.hand = 'right';
            end
        end
        if strcmp(kind, 'gear')
            p = gbd.cad.part.gear(id, G, struct('bore', s.bore));
        else
            opts = struct();
            if isempty(s.D_out)
                beta = max([s.beta, 0]);
                s.D_out = s.mn * (s.z / cosd(beta) + gbd.cad.rule('ring_outer_modules'));
                opts.src.D_out = 'rule:ring_outer_modules';
            end
            p = gbd.cad.part.ring(id, G, s.D_out, opts);
        end
    case 'pin'
        if isempty(s.bore)
            s.bore = gbd.cad.rule('pin_bore_ratio') * s.d;
        end
        p = gbd.cad.part.pin(id, s.d, s.L, s.bore);
    case 'shaft'
        if isempty(s.d_i)
            s.d_i = 0;
        end
        p = gbd.cad.part.shaft(id, struct('d_o', s.d_o, 'd_i', s.d_i, 'flange', [], ...
            'stations', struct('z0', 0, 'z1', s.L, 'role', 'free', 'D_brg', NaN)));
        for k = find(startsWith({p.params.source}, 'spec.'))
            p.params(k).source = ['input:' strrep(extractAfter(p.params(k).source, 'spec.'), 'stations', 'L')];
        end
    otherwise
        p = body(id, kind, s);
end
p.qty = 1;
if ~isempty(given(v, 'qty'))
    p.qty = given(v, 'qty');
end
name = char(given(v, 'name'));
if ~isempty(name)
    [p.name_tr, p.name_en] = deal(name);
elseif isempty(p.name_tr)
    p.name_tr = gbd.ui.str(['production_kind_' kind], 'tr');
    p.name_en = gbd.ui.str(['production_kind_' kind], 'en');
end
end

function x = given(v, name)
% A field of v, [] where it is not given.
x = [];
if isfield(v, name)
    x = v.(name);
    if iscell(x)
        x = x{1};
    end
    if isstring(x)
        x = char(x);
    end
    if isnumeric(x) && isscalar(x) && isnan(x)
        x = [];
    end
end
end

function p = body(id, kind, s)
% A carrier or a housing half of three sizes: no features, the volume given or a plain shape.
p = gbd.cad.newPart(id, kind);
p.make_buy = 'make';
[D, L, w] = deal(s.D, s.L, s.wall);
if strcmp(kind, 'carrier')
    p.group = 1;
    p.material = 'carb_steel';
    fits = 2 * w <= L;
    V = pi / 4 * D^2 * 2 * w;
else
    p.group = 4;
    p.material = 'a357';
    fits = 2 * w < D && w < L;
    V = pi / 4 * (D^2 * L - (D - 2 * w)^2 * (L - w));
    p.surfaces(end + 1) = struct('id', 'joint', 'type', 'joint_face', 'd', NaN, 'z0', L, 'z1', L, 'center', [0 0]);
end
if ~fits
    error('gbd:prod:manual', 'The value of wall cannot be used: the walls are thicker than the part.');
end
p.params = struct('name', {'D', 'L', 'wall'}, 'value', {D, L, w}, 'unit', 'mm', ...
    'source', {'input:D', 'input:L', 'input:wall'});
if isempty(s.volume_mm3)
    key = ['production_finding_manual_' kind];
    p.findings = struct('code', 'manual_volume', 'msg_tr', gbd.ui.str(key, 'tr'), 'msg_en', gbd.ui.str(key, 'en'));
else
    if s.volume_mm3 > pi / 4 * D^2 * L
        error('gbd:prod:manual', 'The value of volume_mm3 cannot be used: it is above that of the cylinder D x L.');
    end
    V = s.volume_mm3;
    p.params(end + 1) = struct('name', 'volume_mm3', 'value', V, 'unit', 'mm³', 'source', 'input:volume_mm3');
end
p.volume_mm3 = V;
p.mass_kg = V * gbd.cad.material(p.material).rho * p.fill;
p.refs = struct('name', 'AXIS_Z', 'type', 'line', 'z', NaN, 'use', 'axis');
end
