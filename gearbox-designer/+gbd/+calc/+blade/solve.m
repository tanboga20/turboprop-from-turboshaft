function s = solve(in)
%SOLVE The blade of the page and how it works in every flight point.
%   s = gbd.calc.blade.solve(in) for complete inputs in of gbd.calc.blade.spec has
%     .points  the flight points used, take-off first (gbd.blade.propose: points): climb and
%              loiter only with a speed
%     .ask     the inputs of gbd.blade.propose; [] for a test propeller
%     .P       the blade and its results as gbd.blade.propose gives them, for a test propeller
%              too: .B .R .eta .mean .body, .clBy 'form', .cl NaN
%   A test propeller keeps its shape: it is scaled to the diameter, and its blades are only
%   turned as a whole, as a propeller of constant speed does.
%   The weights .w of the points follow the main use bl_use: 1 for that point alone, or with
%   'mixed' the time shares.

names = {'takeoff', 'to'; 'climb', 'up'; 'cruise', 'cr'; 'loiter', 'lo'};
has = @(id) isfield(in, id) && ~isempty(in.(id)) && isfinite(in.(id));
craft = [];
if has('bl_m_kg') && has('bl_LD')
    craft = struct('m', in.bl_m_kg, 'LD', in.bl_LD, 'Vc', in.bl_cr_V / 3.6, 'hc', in.bl_cr_h, 'b', NaN, ...
        'engines', in.bl_engines);
    if has('bl_span_m')
        craft.b = in.bl_span_m;
    end
end
p = struct('id', {}, 'V', {}, 'h', {}, 'P', {}, 'rpm', {}, 'w', {}, 'need', {});
for k = 1:4
    [id, part] = names{k, :};
    f = @(x) in.(['bl_' part '_' x]);
    if ~has(['bl_' part '_V'])
        continue
    end
    q = struct('id', id, 'V', f('V') / 3.6, 'h', f('h'), 'P', 1000 * f('P'), 'rpm', in.bl_n_rpm, 'w', 0, 'need', NaN);
    if strcmp(id, 'cruise')
        q.rpm = in.bl_n_rpm * in.bl_cr_n / 100;
    end
    if strcmp(in.bl_use, id)
        q.w = 1;
    elseif strcmp(in.bl_use, 'mixed') && k > 1
        q.w = f('t') / 100;
    end
    if ~isempty(craft) && strcmp(id, 'climb') && has('bl_climb_ms')
        q.need = gbd.blade.needed(craft, q.V, q.h, in.bl_climb_ms);
    elseif ~isempty(craft) && ~strcmp(id, 'takeoff')
        q.need = gbd.blade.needed(craft, q.V, q.h);
    end
    p(end + 1) = q; %#ok<AGROW>
end
s.points = p;
s.ask = [];
if strcmp(in.bl_way, 'own')
    cl = NaN;
    if has('bl_lift')
        cl = in.bl_lift;
    end
    s.ask = struct('points', p, 'design', '', 'takeoff', 'takeoff', 'D', in.bl_D_m, 'blades', in.bl_blades, ...
        'family', in.bl_family, 'material', in.bl_material, 'cl', cl);
    s.P = gbd.blade.propose(s.ask);
else
    B = gbd.blade.form(form(in.bl_way), in.bl_D_m, in.bl_blades);
    for k = numel(p):-1:1
        A = gbd.blade.air(p(k).h);
        R(k) = gbd.blade.atPower(B, struct('V', p(k).V, 'rpm', p(k).rpm, 'P', p(k).P, 'rho', A.rho, 'a', A.a, 'mu', A.mu));
    end
    e = [R.eta];
    w = [p.w];
    s.P = struct('B', B, 'R', R, 'eta', e, 'mean', sum(w .* e) / sum(w), 'design', '', 'cl', NaN, ...
        'clBy', 'form', 'tried', [], 'body', gbd.blade.body(B, in.bl_material, p(1).rpm, R(1)));
end
end

function id = form(way)
% The published blade of the choice bl_way.
if strcmp(way, 'clark')
    id = "5868-9";
else
    id = "10-3-062-045";
end
end
