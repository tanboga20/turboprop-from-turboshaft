function w = meshFinding(why)
%MESHFINDING The reason a gear pair of the accessory train fails, as a finding.
%   w = gbd.agb.meshFinding(why) writes the reason why of gbd.agb.mesh in both languages
%   (gbd.agb.finding): the quantity with its value and limit, and what to change.

args = {why.value, why.limit};
switch why.code
    case 'speed'
        w = gbd.agb.finding('mesh_speed', '', 'warning', args, {});
    case 'geometry'
        w = gbd.agb.finding(['mesh_' why.quantity], '', 'warning', args, {});
    otherwise
        name = gbd.calc.shared.say(['agbtrain_' why.quantity]);
        cases = {'case_rated', 'case_endless', 'case_static'};
        w = gbd.agb.finding('mesh_strength', '', 'warning', ...
            [{why.b, gbd.calc.shared.say(['agbtrain_' cases{why.load_case}]), name}, args], {});
end
end
