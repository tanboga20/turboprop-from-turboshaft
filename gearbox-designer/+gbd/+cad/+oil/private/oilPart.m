function p = oilPart(id, kind, material, name)
%OILPART A part of the oil system with its axis, its group and its names, still without shape.
%   p = oilPart(id, kind, material, name): name the dictionary row of its name; the builder
%   adds the rest.

p = gbd.cad.newPart(id, kind);
p.group = 5;
p.make_buy = 'make';
p.material = material;
p.qty = 1;
p.name_tr = gbd.ui.str(name, 'tr');
p.name_en = gbd.ui.str(name, 'en');
p.refs = struct('name', {'AXIS_Z', 'REF_A'}, 'type', {'line', 'plane'}, 'z', {NaN, 0}, 'use', {'axis', 'axial'}, ...
    'center', {[0 0], [0 0]});
end
