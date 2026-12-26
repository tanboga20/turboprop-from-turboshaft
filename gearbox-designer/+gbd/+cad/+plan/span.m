function s = span(id, b, design)
%SPAN The bearing span of a shaft in the plan beside that of the shaft calculation.
%   s = gbd.cad.plan.span(id, b, design): shaft (its part id), cad_mm, the distance of the
%   middle planes of the first and the last roller of b (gbd.cad.plan.bearingRow), and
%   design_mm.

r = b(strcmp({b.kind}, 'roller'));
mid = [r.z] + [r.B] / 2;
s = struct('shaft', id, 'cad_mm', max(mid) - min(mid), 'design_mm', design);
end
