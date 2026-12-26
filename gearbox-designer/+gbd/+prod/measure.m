function [v, why, M] = measure(part, quantity, opts)
%MEASURE A quantity of a part that decides whether it can be made as planned.
%   [v, why, M] = gbd.prod.measure(part, quantity, opts)
%
%   part a gbd.cad.newPart. v is the value, NaN where the part does not give it; why is then
%   the reason {tr, en}, {'', ''} otherwise. opts, every field optional:
%     heat       the heat treatment of the part (gbd.prod.heat)
%     bearings   the bearings that sit on the part, a struct array with designation, '' for
%                one that is not selected (gbd.prod.bearingsOn)
%     hob_D_mm   outside diameter of the hob; without it that of data/production/hobs.csv
%   Quantities:
%     rim_ratio       metal under the tooth root over the tooth height (of a gear with a
%                     web its rim, of a ring the metal outside the root circle)
%     width_ratio     face width over pitch diameter
%     hob_run         length [mm] from the end of the teeth to the shoulder that comes
%                     closest to the hob; M.limit is gbd.prod.hobRun of this shoulder and
%                     1.016 mm of clearance
%     shoulder_gap    least length [mm] from the end of the teeth to a shoulder
%     grind_wheel     diameter [mm] of the largest profile grinding wheel that clears the
%                     shoulders, from the same relation
%     tooth_count     number of teeth; M.limit the least number a rack cuts without undercut,
%                     2 (h - rho (1 - sin a) - x) cos(beta)/sin²(a_t), h - rho (1 - sin a) = 1
%     tip_thickness   normal tooth thickness at the tip circle over the module
%                     (gbd.calc.gearpair.geometry)
%     case_share      largest case depth after grinding over the module
%     fillet_radius   fillet [mm] of the shoulders of a shaft; M.limit the smallest of the
%                     largest fillets the makers of its bearings allow
%                     (data/production/bearing_chamfers.csv)
%     chamfer         chamfer [mm] at the ends of a shaft or pin
%     wall_thickness  wall [mm] of a casting
%     bore_depth      length of the part over the diameter of its bore
%     slenderness     length over diameter of a shaft, a gear cut on its shaft or a pin
%     bore_reach      length over diameter of the pin holes of a carrier, both plates together
%     edge_distance   distance from the axis of a flange bolt to the edge of the flange over
%                     the diameter of the bolt; at a retaining ring that of its screws to the
%                     nearer edge
%     ring_wall       thinnest wall of a turned ring or liner over its outside diameter
%   Fields of M:
%     applies    false where the question does not arise, as a hob beside no shoulder or
%                for a part without teeth; v is then NaN and why empty
%     limit      the limit that follows from the part, NaN for none
%     limit_why  why this limit is not known {tr, en}
%     from       the sizes the value comes from {tr, en}
%     fix        a function that gives the size to ask for from the limit, for the advice
%     fix_up     true where this size is a least one, false for a largest one, [] for the
%                sense of the rule
%     source     the source of the limit {tr, en} where it is not that of the rule
%   Error gbd:prod:quantity for an unknown quantity.

if nargin < 3 || isempty(opts)
    opts = struct();
end
v = NaN;
why = {'', ''};
M = struct('applies', true, 'limit', NaN, 'limit_why', {{'', ''}}, 'from', {{'', ''}}, 'fix', @(limit) limit, ...
    'fix_up', [], 'source', {{'', ''}});
say = @gbd.calc.shared.say;
g = part.gear;
size_of = @(name) param(part, name);
OF_TEETH = {'rim_ratio', 'width_ratio', 'hob_run', 'shoulder_gap', 'grind_wheel', 'tooth_count', ...
    'tip_thickness', 'case_share'};
if isempty(g) && any(strcmp(quantity, OF_TEETH))
    M.applies = false;
    return
end
switch char(quantity)
    case 'rim_ratio'
        rim = size_of('rim');
        if strcmp(part.kind, 'ring')
            rim = (size_of('D_out') - g.df) / 2;
        elseif isnan(rim)
            rim = (g.df - gbd.prod.envelope(part).d) / 2;
        end
        height = abs(g.da - g.df) / 2;
        v = rim / height;
        M.from = say('dfm_from_rim', num(rim), num(height));
        M.fix = @(limit) limit * height;
    case 'width_ratio'
        v = g.b / g.d;
        M.from = say('dfm_from_width', num(g.b), num(g.d));
        M.fix = @(limit) limit * g.d;
    case 'hob_run'
        [z, r] = shoulders(part);
        D = hobDiameter(g.mn, opts);
        M.applies = ~isempty(z);
        if ~M.applies
            return
        end
        need = arrayfun(@(r) gbd.prod.hobRun(r - g.df / 2, D, 2 * r, g.beta), r) + 1.016;
        [~, k] = min(z - need);
        if isnan(D)
            [~, k] = min(z);
            M.limit_why = say('dfm_why_hob', num(g.mn));
        end
        v = z(k);
        M.limit = need(k);
        M.from = say('dfm_from_shoulder', num(2 * r(k)), num(g.df), num(D));
        if isnan(D)
            M.from = {'', ''};
        end
    case 'shoulder_gap'
        [z, r] = shoulders(part);
        M.applies = ~isempty(z);
        if M.applies
            [v, k] = min(z);
            M.from = say('dfm_from_gap', num(2 * r(k)), num(g.df));
        end
    case 'grind_wheel'
        [z, r] = shoulders(part);
        M.applies = ~isempty(z);
        if ~M.applies
            return
        end
        h = r - g.df / 2;
        c = cosd(g.beta)^2;
        D = c * (z.^2 ./ h + 2 * r) - 2 * r + h;
        high = D < 2 * h;                  % a shoulder higher than the axis of the wheel
        D(high) = 2 * z(high);
        [v, k] = min(D);
        M.from = say('dfm_from_wheel', num(z(k)), num(2 * r(k)));
    case 'tooth_count'
        v = g.z;
        G = geometryOf(g);
        slope = sin(G.alpha_t)^2 / (2 * cos(G.beta));
        M.limit = g.z + (G.x_min1 - g.x) / slope;
        M.limit_why = say('dfm_why_involute');
        M.from = say('dfm_from_teeth', num(g.x), num(g.beta));
        M.fix = @(limit) ceil(limit - 1e-9);
    case 'tip_thickness'
        G = geometryOf(g);
        s = G.s_an1;
        if g.internal
            s = G.s_an2;
        end
        v = s / g.mn;
        why = say('dfm_why_involute');
        M.from = say('dfm_from_tip', num(s), num(g.mn));
        M.fix = @(limit) limit * g.mn;
    case 'case_share'
        why = say('dfm_why_heat');
        if isfield(opts, 'heat') && ~isempty(opts.heat)
            v = opts.heat.depth_hi / g.mn;
            M.from = say('dfm_from_case', num(opts.heat.depth_hi), num(g.mn));
        end
        M.fix = @(limit) limit * g.mn;
    case 'fillet_radius'
        v = size_of('fillet');
        M.applies = ~isnan(v);             % a shaft without a shoulder has none
        [M.limit, M.limit_why, M.from, M.source] = filletLimit(v, opts);
    case 'chamfer'
        v = size_of('end_chamfer');
        if strcmp(part.kind, 'pin')
            v = size_of('chamfer');
        elseif strcmp(part.kind, 'gear')
            M.applies = ~isnan(v);         % the ends of a disc are its tooth faces
        end
    case 'wall_thickness'
        v = size_of('wall');
    case 'bore_depth'
        E = gbd.prod.envelope(part);
        M.applies = E.d > 0;
        if M.applies
            v = E.L / E.d;
            M.from = say('dfm_from_bore', num(E.L), num(E.d));
            M.fix = @(limit) E.L / limit;
            M.fix_up = true;
        end
    case 'slenderness'
        E = gbd.prod.envelope(part);
        d = size_of('d_o');
        if strcmp(part.kind, 'pin')
            d = E.D;
        end
        M.applies = ~isnan(d);             % a disc is not slender
        v = E.L / d;
        M.from = say('dfm_from_length', num(E.L), num(d));
        M.fix = @(limit) limit * d;
    case 'bore_reach'
        s = part.surfaces(strcmp({part.surfaces.type}, 'pin_bore'));
        if ~isempty(s)
            [v, k] = max(([s.z1] - [s.z0]) ./ [s.d]);
            M.from = say('dfm_from_bore', num(s(k).z1 - s(k).z0), num(s(k).d));
            M.fix = @(limit) limit * s(k).d;
        end
    case 'edge_distance'
        [width, hole] = deal(size_of('flange_w'), size_of('d_bolt_hole'));
        if strcmp(part.kind, 'retainer')
            hole = size_of('d_hole');
            width = min(size_of('D_out') - size_of('D_bc'), size_of('D_bc') - size_of('bore'));
        end
        if ~isnan(width) && ~isnan(hole)
            B = gbd.calc.bolt.tables();
            k = find(abs(B.Dh_medium - hole) < 1e-6, 1);
            if isempty(k)
                why = say('dfm_why_thread', num(hole));
            else
                d = B.d(k);
                v = width / 2 / d;
                M.from = say('dfm_from_edge', num(width / 2), char(B.size(k)));
                M.fix = @(limit) 2 * limit * d;
                if strcmp(part.kind, 'retainer')
                    M.fix = @(limit) limit * d;        % from the axis, not the whole width
                end
            end
        end
    case 'ring_wall'
        [t, D] = thinnestWall(part);
        v = t / D;
        M.from = say('dfm_from_wall', num(t), num(D));
        M.fix = @(limit) limit * D;
    otherwise
        error('gbd:prod:quantity', 'Unknown quantity of a part: %s.', char(quantity));
end
if ~M.applies
    [v, M.limit] = deal(NaN);
end
if ~isnan(v) || ~M.applies
    why = {'', ''};
elseif isempty(why{1})
    why = say('dfm_why_size');
end
end

function x = param(part, name)
% The value of a parameter of the part, NaN when it has none of that name.
x = NaN;
if ~isempty(part.params)
    k = find(strcmp({part.params.name}, name), 1);
    if ~isempty(k)
        x = part.params(k).value;
    end
end
end

function [t, D] = thinnestWall(part)
% The thinnest wall t of a turned ring, between its bore and its outside along the axis, and its
% outside diameter D [mm]; NaN for a part without a profile.
[t, D] = deal(NaN);
if ~isfield(part, 'profile') || isempty(part.profile)
    return
end
p = cat(3, part.profile.p);                % [r z] of the two ends of every edge
[r, z] = deal(squeeze(p(:, 1, :)), sort(squeeze(p(:, 2, :)), 1));
D = 2 * max(r(:));
along = abs(diff(r, 1, 1)) < 1e-9;         % the cylinders
at = uniquetol(z(:), 1e-6, 'DataScale', 1);
for m = (at(1:end - 1) + at(2:end)).' / 2
    here = r(1, along & z(1, :) < m & z(2, :) > m);
    if numel(here) > 1
        t = min(t, max(here) - min(here));
    end
end
end

function t = num(x)
% A number of an evidence sentence in both languages.
t = {gbd.ui.fmt(x, 'tr', 'Significant', 4), gbd.ui.fmt(x, 'en', 'Significant', 4)};
end

function [z, r] = shoulders(part)
% The corners of the outside of a gear that lie beyond its teeth and stand higher than the
% root circle: z their distance from the end of the teeth, r their radius [mm]; 1x0 for none.
[z, r] = deal(zeros(1, 0));
teeth = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
if isempty(teeth) || isempty(part.profile)
    return
end
P = cat(1, part.profile.p);
z = max(teeth.z0 - P(:, 2), P(:, 2) - teeth.z1).';
r = P(:, 1).';
tol = 1e-6;
own = abs(r - part.gear.da / 2) < tol & abs(z) < tol;    % the corners of the teeth themselves
on = z > -tol & r > part.gear.df / 2 + tol & ~own;
z = max(z(on), 0);
r = r(on);
end

function D = hobDiameter(mn, opts)
% The outside diameter of the hob of a module, NaN outside the table.
if isfield(opts, 'hob_D_mm') && ~isempty(opts.hob_D_mm)
    D = opts.hob_D_mm;
    return
end
T = gbd.prod.data('hobs');
D = T.D_mm(T.mn_lo <= mn & mn < T.mn_hi);
if isempty(D)
    D = NaN;
end
end

function G = geometryOf(g)
% The geometry of the gear beside a gear like it, of a ring beside a pinion of half its teeth.
p = struct('z1', g.z, 'z2', g.z, 'mn', g.mn, 'alpha_n', g.alpha_n, 'beta', g.beta, 'b', g.b, ...
    'x1', g.x, 'x2', g.x, 'internal', g.internal, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], ...
    'da1', g.da, 'da2', g.da);
if g.internal
    p.z1 = max(ceil(g.z / 2), 1);
    [p.x1, p.da1] = deal(0, []);
end
G = gbd.calc.gearpair.geometry(p);
end

function T = aircraftFillets(names, T)
% Rows for the table of bearing chamfers, T without its rows, of the aircraft rollers among
% names (gbd.calc.bearing.aero): the guide gives the largest fillet, not the chamfer itself.
for name = reshape(names, 1, [])
    size_ = regexp(char(name), '^RU[BZH] (\d{3})$', 'tokens', 'once');
    if isempty(size_)
        continue
    end
    A = gbd.calc.bearing.aero();
    a = A(A.designation == "RU " + size_{1}, :);
    if height(a) == 1
        source = string(gbd.calc.shared.say('dfm_aircraft_fillet', a.page));
        T = [T; table(name, NaN, a.r_max, source(1), source(2), a.source_url, a.read_date, ...
            'VariableNames', T.Properties.VariableNames)]; %#ok<AGROW>
    end
end
end

function [limit, why, from, source] = filletLimit(fillet, opts)
% The largest fillet the bearings on a shaft allow. One known bearing that asks for less
% than the fillet decides, whatever the others are.
say = @gbd.calc.shared.say;
limit = NaN;
[why, from, source] = deal({'', ''});
B = [];
if isfield(opts, 'bearings')
    B = opts.bearings;
end
T = gbd.prod.data('bearing_chamfers');
names = strings(1, 0);
if ~isempty(B)
    names = unique(string({B.designation}), 'stable');
end
T = [T; aircraftFillets(names, T([], :))];
[known, row] = ismember(names, T.designation);
if any(known)
    [least, k] = min(T.fillet_max_mm(row(known)));
    row = row(known);
    if all(known) || least < fillet
        limit = least;
        from = say('dfm_from_bearing', char(T.designation(row(k))));
        source = {char(T.source_tr(row(k))), char(T.source_en(row(k)))};
        return
    end
end
odd = names(~known & names ~= "");
why = say('dfm_why_no_bearing');
if ~isempty(odd) && ~any(names == "")
    why = say('dfm_why_bearing', char(odd(1)));
end
end
