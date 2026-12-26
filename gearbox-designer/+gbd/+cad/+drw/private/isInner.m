function yes = isInner(part, s)
%ISINNER A cylinder of a turned part that is a bore: the material lies outside it.
%   yes = isInner(part, s): s a surface of the part (gbd.cad.newPart). False for a plane and for a
%   part that is not turned.

yes = false;
if isempty(part.profile) || ~isfinite(s.d)
    return
end
rz = profilePolygon(reshape(part.profile, 1, []));
z = (s.z0 + s.z1) / 2;
at = @(steps) steps(find(steps(:, 1) <= z & steps(:, 2) >= z, 1), 3);
yes = abs(at(innerSteps(rz)) - s.d / 2) < 1e-6 && at(outerSteps(rz)) > s.d / 2 + 1e-6;
end
