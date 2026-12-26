function p = gearStart(id, kind, material, opts)
%GEARSTART A part that is made, with its material, group, number and axis.
%   p = gearStart(id, kind, material, opts): a gbd.cad.newPart with the material, make_buy
%   'make', qty (opts.qty, 1), group (opts.group, else 2 for an id that ends in the digit
%   2 and 1 for any other) and the reference AXIS_Z.

p = gbd.cad.newPart(id, kind);
p.material = material;
p.make_buy = 'make';
p.qty = 1;
if isfield(opts, 'qty') && ~isempty(opts.qty)
    p.qty = opts.qty;
end
p.group = 1 + (p.id(end) == '2');
if isfield(opts, 'group') && ~isempty(opts.group)
    p.group = opts.group;
end
p.refs(end + 1) = struct('name', 'AXIS_Z', 'type', 'line', 'z', NaN, 'use', 'axis');
end
