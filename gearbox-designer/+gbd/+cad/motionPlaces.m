function M = motionPlaces(X, time)
%MOTIONPLACES Where the instances of the moving assembly stand at a time of the simulation.
%   M = gbd.cad.motionPlaces(X, time): X of gbd.cad.motionPlan, time in seconds, during
%   which the propeller makes time/X.turn_s turns. M has a row of 12 numbers for each of
%   X.instances, its axes and its position [mm]. Every shaft turns about its own axis; a
%   planet and what the carrier carries go round with the carrier, and the planet also turns
%   about its own axis.

names = {X.instances.name};
M = vertcat(X.instances.M);
head = [{X.joints.instance}, {X.ground}];
[~, body] = ismember(names, head);
[tied, k] = ismember(names, {X.ties.instance});
[~, body(tied)] = ismember({X.ties(k(tied)).onto}, head);
turn = time / X.turn_s * 360;
for i = 1:numel(names)
    if body(i) > numel(X.joints)
        continue                           % the housing and what stands in it
    end
    j = X.joints(body(i));
    on = body(strcmp(names, j.onto));
    if on <= numel(X.joints)               % a planet: about its axis, then round with the carrier
        c = X.joints(on);
        M(i, :) = turned(M(i, :), turn * j.turns(1) / j.turns(2), M(i, 10:11));
        j = c;
    end
    at = X.instances(strcmp(names, j.instance)).M(10:11);
    M(i, :) = turned(M(i, :), turn * j.turns(1) / j.turns(2), at);
end
end

function m = turned(m, angle, centre)
% The place m turned by the angle [deg] about the line through centre along Z.
R = [cosd(angle), sind(angle); -sind(angle), cosd(angle)];      % for rows [x y]
for k = [1 4 7]
    m(k:k + 1) = m(k:k + 1) * R;
end
m(10:11) = (m(10:11) - centre) * R + centre;
end
