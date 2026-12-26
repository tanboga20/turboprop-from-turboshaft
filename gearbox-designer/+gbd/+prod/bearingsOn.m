function B = bearingsOn(P, id)
%BEARINGSON The bearings that sit on a part of a part plan.
%   B = gbd.prod.bearingsOn(P, id): P the output of gbd.cad.partPlan, id that of a part. B is
%   a struct array of the field bearing of the parts that sit on it (P.layout.seats), 1x0
%   for none: opts.bearings of gbd.prod.measure and gbd.prod.dfm.

B = struct('position', {}, 'd', {}, 'D', {}, 'B', {}, 'source', {}, 'designation', {}, 'catalog_ref', {}, ...
    'order', {});
B = reshape(B, 1, 0);
seats = P.layout.seats;
for part = P.parts(strcmp({P.parts.kind}, 'bearing'))
    if any(strcmp({seats.part}, part.id) & strcmp({seats.on}, id))
        n = numel(B) + 1;
        for f = fieldnames(B).'
            B(n).(f{1}) = part.bearing.(f{1});
        end
    end
end
end
