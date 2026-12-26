function lead = alikeSurfaces(S, T)
%ALIKESURFACES The surfaces of a part that share one callout.
%   lead = alikeSurfaces(S, T): S the surfaces of the part, T its proposals
%   (gbd.cad.drw.proposals). lead(k) is the place in S of the surface that is drawn for S(k):
%   k itself for most. The pin holes of a carrier are drawn once, and so are two bearing seats
%   of a housing that lie on both sides of the plane of its axes. Of such a group those with
%   the same class, frames and roughness go together, the largest number of them; a surface
%   the user gave other tolerances than the rest has lead 0: it becomes a note.

lead = 1:numel(S);
place = cell(size(S));
for k = lead
    place{k} = S(k).id;
    c = S(k).center;
    if strcmp(S(k).type, 'pin_bore')
        place{k} = 'pin_bore';
    elseif any(strcmp(S(k).type, {'bearing_seat_housing', 'liner_bore'})) && abs(c(1)) > 1e-6
        place{k} = sprintf('%.4f ', S(k).d, S(k).z0, S(k).z1, c(2), abs(c(1)));
    end
end
[~, ~, group] = unique(place, 'stable');
for g = unique(group(:)).'
    in = find(group == g).';
    if isscalar(in)
        continue
    end
    sign = cell(size(in));
    for k = 1:numel(in)
        sign{k} = signOf(S(in(k)).id, T);
    end
    [~, ~, kind] = unique(sign, 'stable');
    same = in(kind == mode(kind));
    lead(in) = 0;
    lead(same) = same(1);
end
end

function s = signOf(id, T)
% The class, the frames and the roughness of a surface in one text.
f = T.frames(strcmp({T.frames.surfaceId}, id));
text = arrayfun(@(x) sprintf('%s %s %.6g %s %s %s', x.characteristic, x.zone, x.value_mm, x.modifier, x.pattern, ...
    strjoin(x.datumRefs, '|')), f, 'UniformOutput', false);
fit = T.fits(strcmp({T.fits.surfaceId}, id));
Ra = T.surfaces(strcmp({T.surfaces.surfaceId}, id));
s = strjoin([{fit.class}, reshape(sort(text), 1, []), {sprintf('%.4g ', [Ra.Ra])}], '; ');
end
