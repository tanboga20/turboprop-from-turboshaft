function E = envelope(kind, lube)
%ENVELOPE The outer size of a bought part of the oil system, or of the pump and the tank.
%   E = gbd.cad.oil.envelope(kind) for 'filter', 'regulator', 'thermostat', 'sample', 'chip',
%   'breather' and 'drain': D and L [mm], a cylinder that holds the part, from
%   gbd.cad.oil.size.
%   E = gbd.cad.oil.envelope('tank', lube) and ('pump', lube) from the lubrication calculation
%   (gbd.cad.oil.supply).
%
%   Tank: the cylinder with L = tank_ratio D that holds V_tank: D = (4 V/(pi tank_ratio))^(1/3).
%   Also V_mm3.
%   Pump: one unit with three pairs of gears on one shaft: supply, rear and front scavenge.
%   It is driven by the accessory gearbox, so it has a flange (pad) and a splined shaft end
%   of its own and no gear in this gearbox.
%     V_d       displacement [cm³] of each pair: the supply pair that of the calculation, the
%               scavenge pairs k_s/2 times it each
%     m, z, b   module, tooth count and face widths [mm]. Two gears with a tip and a root one
%               module from the pitch circle move the ring between tip and root circle of one
%               gear per turn, V_d = 2 pi m² z b. The module is the smallest of the
%               ISO 54 row that keeps b within pump_width m
%     D, L      cylinder round both gears and the walls; length of the body: the gears and
%               the four plates between and beside them
%     pad_D, pad_t, spline_d, spline_L   flange and shaft end [mm]
%     rpm, T_Nm speed and torque. The shaft carries pump_factor times the torque at
%               pump_shear: d = (16 T/(pi tau))^(1/3)
%     ports     struct array id, d_mm, at [r z] in the frame of the pump: suction,
%               pressure, scavenge_rear, scavenge_front, return
%   NaN sizes where the calculation gave no flow. Error gbd:cad:oil:envelope for an unknown
%   kind.

size_ = @(id) gbd.cad.oil.size(id);
switch kind
    case {'filter', 'regulator', 'thermostat', 'sample', 'chip', 'breather', 'drain'}
        E = struct('kind', kind, 'D', size_([kind '_D']), 'L', size_([kind '_L']));
    case 'tank'
        V = lube.V_tank * 1e6;
        D = (4 * V / (pi * size_('tank_ratio')))^(1 / 3);
        E = struct('kind', kind, 'D', D, 'L', size_('tank_ratio') * D, 'V_mm3', V);
    case 'pump'
        E = pump(lube, size_);
    otherwise
        error('gbd:cad:oil:envelope', 'Unknown part of the oil system: %s.', char(kind));
end
end

function E = pump(lube, size_)
V = lube.V_d * [1, lube.in.kscav / 2, lube.in.kscav / 2] * 1000;            % mm³
z = size_('pump_z');
for m = [1 1.25 1.5 2 2.5 3 4 5 6 8 10 12]
    b = V / (2 * pi * m^2 * z);
    if max(b) <= size_('pump_width') * m
        break
    end
end
wall = size_('pump_wall');
D = m * z + m * (z + 2) + 2 * wall;                      % over both gears, side by side
L = sum(b) + 4 * wall;
T = lube.P_pumps * 1000 / (2 * pi / 60 * lube.in.npump_rpm);
d = max(size_('pump_spline_min'), ceil((16 * size_('pump_factor') * T * 1e3 / (pi * size_('pump_shear')))^(1 / 3)));
if ~isfinite(T)
    d = NaN;
end
at = cumsum([wall, b(1:2) + wall]) + b / 2;               % the middle of each pair
bores = [lube.in.ds_mm, lube.in.dp_mm, lube.in.dr_mm, lube.in.dr_mm, lube.in.dr_mm];
ports = struct('id', {'suction', 'pressure', 'scavenge_rear', 'scavenge_front', 'return'}, ...
    'd_mm', num2cell(bores), 'at', {[D / 2, at(1)], [-D / 2, at(1)], [D / 2, at(2)], [D / 2, at(3)], [-D / 2, mean(at(2:3))]});
E = struct('kind', 'pump', 'D', D, 'L', L, 'V_d', V / 1000, 'm', m, 'z', z, 'b', b, ...
    'pad_D', D + 2 * size_('pump_pad'), 'pad_t', size_('pump_pad_t'), 'spline_d', d, 'spline_L', 1.5 * d, ...
    'rpm', lube.in.npump_rpm, 'T_Nm', T, 'ports', ports);
end
