function e = extent(X, A, Y)
%EXTENT The size of an accessory gearbox and how far it reaches [mm].
%   e = extent(X, A, Y) for a train X of gbd.agb.sizeTrain with the accessories A on the site
%   Y has the fields
%     height, width   of the box with its joint flange, up and across, seen along the shafts
%     length          of the box along its shafts, from outer wall to outer wall
%     above, below    its highest and its lowest point over the propeller axis; below is
%                     negative where the box hangs under the axis
%     reach           the largest distance of the box or of an accessory from that axis
%     free            the same of the reducer with its joint flange: a nacelle has to hold it
%                     anyway
%     beyond          how much further the box reaches than the reducer, 0 when it does not

r = gbd.agb.rules();
C = circlesOf(X, A, r);
flange = gbd.cad.rule('housing_flange_width');
R = C(:, 3) / 2 + flange;
S = X.W.shafts([X.W.shafts.acc] > 0);
xy = vertcat(S.xy);
R_acc = reshape([A([S.acc]).D], [], 1) / 2;
O = Y.outline;
e = struct('height', max(C(:, 2) + R) - min(C(:, 2) - R), 'width', max(C(:, 1) + R) - min(C(:, 1) - R), ...
    'length', X.depth + 2 * r.wall, 'above', max(C(:, 2) + R), 'below', min(C(:, 2) - R), ...
    'reach', max([vecnorm(C(:, 1:2), 2, 2) + R; vecnorm(xy, 2, 2) + R_acc]), ...
    'free', max(vecnorm(O(:, 1:2), 2, 2) + O(:, 3) / 2) + Y.flange, 'beyond', 0);
e.beyond = max(e.reach - e.free, 0);
end
