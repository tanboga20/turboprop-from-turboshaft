function c = gearLoad(res, part)
%GEARLOAD The load of a gear of the part plan in the design it comes from.
%   c = gearLoad(res, part): gbd.prod.meshLoad of the mesh of the gbd.run result res whose
%   gear has the teeth, module and width of part; of several (a planet has two) the one that
%   asks for the deepest case. [] without a design or for a gear the design does not have.

c = [];
if isempty(part.gear)
    return
end
G = part.gear;
for m = reshape(gbd.arch.parts(res).meshes, 1, [])
    z = [m.z1, m.z2];
    for i = 1:2
        if z(i) == G.z && (m.internal && i == 2) == G.internal && abs(m.mn - G.mn) < 1e-9 && abs(m.b - G.b) < 1e-6
            d = gbd.prod.meshLoad(m, i);
            if isempty(c) || d.p0 * d.R / d.E > c.p0 * c.R / c.E
                c = d;
            end
        end
    end
end
end
