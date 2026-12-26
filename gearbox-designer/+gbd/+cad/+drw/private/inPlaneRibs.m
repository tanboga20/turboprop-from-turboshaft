function L = inPlaneRibs(part)
%INPLANERIBS The ribs of a housing that lie in the plane x = 0 through its axis.
%   L = inPlaneRibs(part): rows [z_wall y_wall z_tip y_tip] [mm], the free edge of each; its other
%   two edges are the wall and the nose. A plate that is cut along its own plane is drawn without
%   hatching, so that it does not look like solid metal all round the nose.

L = zeros(0, 4);
for f = part.features(startsWith({part.features.name}, 'Rib_'))
    a = f.args;
    if abs(cosd(a.angle)) < 1e-9
        s = sign(sind(a.angle));
        L(end + 1, :) = [a.z(1), s * a.r(2), a.z(2), s * a.r(3)]; %#ok<AGROW>
    end
end
end
