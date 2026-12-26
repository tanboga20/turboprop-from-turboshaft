function r = footRead(m, on, H)
%FOOTREAD Whether the stress of the noses is read between every two ribs.
%   r = gbd.calc.housingfea.footRead(m, on, H): m the mesh of the half housing x >= 0
%   (gbd.calc.housingfea.solidMesh), on its nodes at which a stress is read
%   (gbd.calc.housingfea.readable), H the housing (gbd.calc.housingfea.readHousing).
%   With large elements a place between two ribs may have no node of its own
%   (gbd.calc.housingfea.gaps). The largest stress of the housing would then be missing without a word.
%   Fields of r: places, their number; unread, how many are not read; where, struct array of
%   those with side ('front' or 'back'), part ('wall', 'nose' or 'ring') and angle, that of the middle
%   of the gap [deg] from the x axis.

X = m.X(:, 1:m.n_corner);
[at, side, part, angle] = gbd.calc.housingfea.gaps(H, X(:, on(1:m.n_corner)));
open = reshape(find(~any(at, 2)), 1, []);
r = struct('places', numel(angle), 'unread', numel(open), 'where', ...
    struct('side', side(open), 'part', part(open), 'angle', num2cell(angle(open))));
end
