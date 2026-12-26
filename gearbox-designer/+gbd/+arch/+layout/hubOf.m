function [D, L, mouth] = hubOf(P, L, room)
%HUBOF The hub over the spline at the end of a propeller shaft, as it is drawn.
%   [D, L, mouth] = gbd.arch.layout.hubOf(P, L, room): P gbd.arch.layout.propEnd of one shaft, L
%   the length the spline and the plate of the carrier ask for and room the largest diameter
%   between the planet pins [mm] (gbd.cad.plan.hubRoom), numbers or arrays. D is the diameter of
%   the hub of the carrier, mouth the least one of the coupling with the same spline.
%   One hub that is too tight gets longer, as in gbd.cad.plan.splineHub. In arrays it stays as
%   long as asked and as thick as the room, which is no more than it will weigh.

if ~isfinite(P.d)
    [D, L, mouth] = deal(NaN(size(L)));        % no shaft
    return
end
N = P.hub{1};
least = thinnest(N, L);
if isscalar(L) && isscalar(room) && ~(least <= room)
    H = gbd.cad.plan.splineHub(P.spline{1}.T_over, P.spline{1}, L, room);
    [L, least] = deal(H.L, H.least);
    D = H.D;
else
    D = min(max(least, min(N.full, room)), max(room, N.D(1)));
end
mouth = thinnest(N, L);
end

function D = thinnest(N, L)
% The thinnest hub that holds over the length L; the length each needs falls with its diameter.
k = 1 + sum(N.L(:) > reshape(L, 1, []), 1);
D = [N.D, NaN];
D = reshape(D(k), size(L));
end
