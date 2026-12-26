function p = bearing(id, d, D, B, kind, sel, opts)
%BEARING The envelope of a rolling bearing: a ring with the bearing's boundary dimensions.
%   p = gbd.cad.part.bearing(id, d, D, B, kind)              no bearing selected
%   p = gbd.cad.part.bearing(id, [], [], [], kind, sel)      a selected bearing
%   p = gbd.cad.part.bearing(id, d, D, B, kind, sel, opts)
%
%   kind: 'roller' or 'qj' (four-point contact ball) on a shaft, 'planet_rollers' for the
%   rollers between a planet and its pin (a plain planet bearing has none and no such part).
%   d, D, B [mm]: bore, outer diameter and width by the rule of the mass model, or for the
%   planet rollers the pin, the planet's bore and the roller length of the design. The part
%   is then representative, and its names say so.
%   sel: the selection of the bearing calculator, with designation, d, D, B and
%   catalog_ref, [] for none. Its sizes are taken in place of d, D, B, its designation joins the
%   names.
%   opts, every field optional: qty and src of gbd.cad.part.gear; rollers, a struct with Z
%   and D_w [mm], the rollers of the planet bearing of the design.
%
%   The part (gbd.cad.newPart) turns about Z, from z = 0 to B: a solid ring with 45°
%   chamfers of rule('shoulder_fillet') on its four edges, which clear the fillet of the
%   shaft shoulder. Feature 'Ring' (Shaft, args.profile). References: AXIS_Z, and REF_A at
%   z = 0, a side face of the outer ring.
%   Mass: rule('bearing_fill') times the ring of these sizes without chamfers, as in the
%   mass model; with opts.rollers that of the Z rollers of length B. fill is the mass over
%   that of the volume of the part, so it lies a little above the rule.
%   p.bearing.position is the id without 'brg_', 'planet' for the planet rollers (with the
%   digit of the stage when the id ends in one). p.bearing.order is '' here, that of a plan
%   comes from gbd.cad.plan.orders.
%   Error gbd:cad:bearing for an unknown kind or sizes that make no ring.

if nargin < 6
    sel = [];
end
if nargin < 7
    opts = struct();
end
if ~any(strcmp(kind, {'roller', 'qj', 'planet_rollers'}))
    error('gbd:cad:bearing', 'Unknown kind of bearing: %s.', char(kind));
end
source = 'representative';
designation = '';
catalog = '';
from = {'', '', ''};
if ~isempty(sel)
    source = 'catalog';
    designation = char(sel.designation);
    catalog = char(sel.catalog_ref);
    [d, D, B] = deal(sel.d, sel.D, sel.B);
    from = repmat({['catalog:' designation]}, 1, 3);
    opts.src = struct();                   % the sizes no longer come from the design
end
if isempty(sel) && ~strcmp(kind, 'planet_rollers')
    from(2:3) = massModel(d, D, B);
end
c = gbd.cad.rule('shoulder_fillet');
if ~(isscalar(d) && isscalar(D) && isscalar(B) && d > 0 && (D - d) / 2 > 2 * c && B > 2 * c)
    error('gbd:cad:bearing', 'The bearing %s has no ring with d = %s, D = %s and B = %s mm.', ...
        char(id), num2str(d), num2str(D), num2str(B));
end

p = gearStart(id, 'bearing', 'bearing_steel', opts);
p.make_buy = 'buy';
p.group = 9;
p.representative = isempty(sel);
for lang = {'tr', 'en'}
    f = ['name_' lang{1}];
    add = designation;
    if p.representative
        add = ['(' gbd.ui.str('cad_representative', lang{1}) ')'];
    end
    p.(f) = strtrim([p.(f) ' ' add]);
end
position = regexprep(p.id, {'^brg_', '^planet_rollers'}, {'', 'planet'});
p.bearing = struct('position', position, 'd', d, 'D', D, 'B', B, 'source', source, ...
    'designation', designation, 'catalog_ref', catalog, 'order', '');
p.refs(end + 1) = struct('name', 'REF_A', 'type', 'plane', 'z', 0, 'use', 'axial');
p = gearParam(p, opts, 'd', d, 'mm', from{1});
p = gearParam(p, opts, 'D', D, 'mm', from{2});
p = gearParam(p, opts, 'B', B, 'mm', from{3});
p = gearParam(p, opts, 'chamfer', c, 'mm', 'rule:shoulder_fillet');

fill = gbd.cad.rule('bearing_fill');
steel = fill * pi / 4 * (D^2 - d^2) * B;
if isfield(opts, 'rollers') && ~isempty(opts.rollers) && isempty(sel)
    R = opts.rollers;
    steel = R.Z * pi / 4 * R.D_w^2 * B;
    p = gearParam(p, opts, 'Z', R.Z, '–');
    p = gearParam(p, opts, 'D_w', R.D_w, 'mm');
else
    p = gearParam(p, opts, 'fill', fill, '–', 'rule:bearing_fill');
end
[ri, ro] = deal(d / 2, D / 2);
p = gearBody(p, 'Ring', gearPath([ri + c, 0; ro - c, 0; ro, c; ro, B - c; ro - c, B; ri + c, B; ri, B - c; ri, c]), 0);
p.fill = steel / p.volume_mm3;
p.mass_kg = p.mass_kg * p.fill;
end

function from = massModel(d, D, B)
% The rules of the mass model as the sources of D and B where these follow them.
from = {'', ''};
near = @(a, b) isequal(size(a), size(b)) && all(abs(a - b) < 1e-9 * abs(b));
if near(D, gbd.cad.rule('bearing_D_slope') * d + gbd.cad.rule('bearing_D_offset'))
    from{1} = 'rule:bearing_D_slope';
end
w = gbd.cad.rule('bearing_B_ratio') * D;
if near(B, w) || near(B, w * gbd.cad.rule('bearing_kB_qj'))
    from{2} = 'rule:bearing_B_ratio';
end
end
