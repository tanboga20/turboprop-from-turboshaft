function V = tank(p)
%TANK The volume of the oil tank.
%   V = gbd.calc.lube.tank(p) for a struct p with the fields
%     Q          flow the pump draws [L/min]
%     t_dwell    time the oil stays in the tank, to let its air out [s]
%     V_lines    oil that fills the lines [L]
%     V_held     oil held by the gearbox, the filter and the cooler while running [L]
%     q_cons     oil consumption [L/h] over the flight t_flight [h]
%     V_reserve  reserve and the oil the pump cannot draw [L]
%     expansion  share of the tank left empty for expansion [-]
%   gives V_dwell = Q t_dwell, V_cons = q_cons t_flight, their sum with the other volumes
%   V_oil, and V_tank = V_oil/(1 - expansion), all in L.
%   The parts are those of the earlier project (calc/agb_lube/lube_sizing.m).

V = struct('V_dwell', p.Q * p.t_dwell / 60, 'V_cons', p.q_cons * p.t_flight, 'V_oil', NaN, 'V_tank', NaN);
V.V_oil = V.V_dwell + V.V_cons + p.V_lines + p.V_held + p.V_reserve;
V.V_tank = V.V_oil / (1 - p.expansion);
end
