function J = jointSize(bolt)
%JOINTSIZE What a bolt of the housing joint asks of the flanges.
%   J = gbd.cad.plan.jointSize(bolt): bolt a struct with thread ('M8') and class ('10.9', ISO
%   898-1), [] for the least one, M6 8.8. Fields of J, lengths in mm:
%     thread, class
%     d       the diameter of the bolt
%     hole    the clearance hole, ISO 273, medium series (gbd.calc.bolt.tables)
%     width   the width of the flange: 1.5 bolt diameters on both sides of the bolt, that of
%             an M6 being rule('housing_flange_width')
%     pitch   the largest distance of two bolts, rule('housing_bolt_pitch')

if isempty(bolt)
    bolt = struct('thread', 'M6', 'class', '8.8');
end
T = gbd.calc.bolt.tables();
T = T(T.size == string(bolt.thread), :);
J = struct('thread', bolt.thread, 'class', bolt.class, 'd', T.d, 'hole', T.Dh_medium, ...
    'width', gbd.cad.rule('housing_flange_width') * T.d / 6, 'pitch', gbd.cad.rule('housing_bolt_pitch'));
end
