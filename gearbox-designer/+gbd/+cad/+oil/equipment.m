function p = equipment(id, E)
%EQUIPMENT A bought part of the oil system as the room it takes.
%   p = gbd.cad.oil.equipment(id, E), a part of gbd.cad.newPart: E of gbd.cad.oil.envelope.
%   Lengths in mm. The part is bought and representative, and its names say that the size is
%   an envelope. It has no material and no mass: both are its maker's.
%
%   Frame: Z the axis, z = 0 the face on the housing or the manifold. A cylinder; the pump has
%   its splined shaft end below z = 0, the flange on the accessory gearbox from there and its
%   body on it. Volume in closed form. Surfaces: mount (flange_face), body (envelope), of the
%   pump also spline (spline_seat) and its ports (oil_port).

p = oilPart(id, 'equipment', '', ['cad_part_oil_' E.kind]);
for lang = {'tr', 'en'}
    f = ['name_' lang{1}];
    p.(f) = sprintf('%s (%s)', p.(f), gbd.ui.str('cad_envelope', lang{1}));
end
p.make_buy = 'buy';
p.representative = true;
[D, L] = deal(E.D, E.L);
source = {['rule:' E.kind '_D'], ['rule:' E.kind '_L']};
rz = [0 0; D / 2 0; D / 2 L; 0 L];
V = pi / 4 * D^2 * L;
faces = {'mount', 'flange_face', NaN, 0, 0, [0 0]; 'body', 'envelope', D, 0, L, [0 0]};
if any(strcmp(E.kind, {'pump', 'tank'}))
    source = repmat({'calc:gbd.calc.lube.compute'}, 1, 2);
end
rows = {'D', D, 'mm', source{1}; 'L', L, 'mm', source{2}};
if strcmp(E.kind, 'pump')
    t = E.pad_t;
    rz = [0, -E.spline_L; E.spline_d / 2, -E.spline_L; E.spline_d / 2, 0; E.pad_D / 2, 0; E.pad_D / 2, t; ...
        D / 2, t; D / 2, t + L; 0, t + L];
    V = pi / 4 * (E.spline_d^2 * E.spline_L + E.pad_D^2 * t + D^2 * L);
    faces{2, 4} = t;
    faces{2, 5} = t + L;
    faces(end + 1, :) = {'spline', 'spline_seat', E.spline_d, -E.spline_L, 0, [0 0]};
    for q = E.ports
        faces(end + 1, :) = {q.id, 'oil_port', q.d_mm, t + q.at(2), t + q.at(2), [q.at(1) 0]}; %#ok<AGROW>
    end
    rows = [rows; {'V_d', E.V_d(1), 'cm³', 'calc:gbd.calc.lube.compute'; 'V_d_scavenge', E.V_d(2), 'cm³', ...
        'calc:gbd.calc.lube.compute'; 'module', E.m, 'mm', 'rule:pump_width'; 'z', E.z, '–', 'rule:pump_z'; ...
        'pad_D', E.pad_D, 'mm', 'rule:pump_pad'; 'pad_t', t, 'mm', 'rule:pump_pad_t'; ...
        'spline_d', E.spline_d, 'mm', 'rule:pump_shear'; 'rpm', E.rpm, 'rpm', 'calc:gbd.calc.lube.compute'; ...
        'torque', E.T_Nm, 'N·m', 'calc:gbd.calc.lube.compute'}];
elseif strcmp(E.kind, 'tank')
    rows(end + 1, :) = {'volume', E.V_mm3 / 1e6, 'L', 'calc:gbd.calc.lube.tank'};
end
p.profile = turned(rz);
p = made(p, rows, faces, {'Body', 'Shaft', struct('profile', p.profile)}, V);
end
