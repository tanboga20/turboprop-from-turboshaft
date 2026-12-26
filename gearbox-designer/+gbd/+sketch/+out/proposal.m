function [scale, size1] = proposal(M)
%PROPOSAL The scale and the paper a drawing would fit on.
%   [scale, size1] = gbd.sketch.out.proposal(M): scale is the largest of
%   gbd.sketch.paperScales at which it fits on the paper it has, NaN for none; size1 is the
%   smallest paper ('A4' to 'A0') on which it fits at the scale it has, '' for none.
%   A drawing in a fixed place on its paper (at) is judged as if it were centred.

M.paper.at = [];
F = gbd.sketch.geom.flat(M);
round1 = ismember({F.entities.type}, {'line', 'polyline', 'circle', 'arc'});
curves = gbd.sketch.geom.extent(F, find(round1));
F.entities(round1) = [];                            % the rest is as large as the scale makes it
scale = NaN;
for s = gbd.sketch.paperScales()
    N = F;
    N.paper.scale = s;
    if gbd.sketch.out.layout(N, joined(curves, N)).fits
        scale = s;
        break
    end
end
size1 = '';
box = joined(curves, F);
for f = reshape(fieldnames(gbd.sketch.paperSize()), 1, [])
    F.paper.size = f{1};
    if gbd.sketch.out.layout(F, box).fits
        size1 = f{1};
        return
    end
end
end

function b = joined(b, N)
c = gbd.sketch.geom.extent(N, 1:numel(N.entities));
if isempty(b)
    b = c;
elseif ~isempty(c)
    b = [min(b(1:2), c(1:2)), max(b(3:4), c(3:4))];
end
end
