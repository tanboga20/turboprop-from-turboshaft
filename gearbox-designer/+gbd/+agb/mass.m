function m = mass(X, t, A, in, m_reducer)
%MASS The mass of an accessory gearbox, item by item [kg].
%   m = gbd.agb.mass(X, t, A, in, m_reducer) for a train X of gbd.agb.sizeTrain on the
%   take-off t, the accessories A (gbd.agb.duties), the inputs of the design in and the mass
%   of the reducer m_reducer (res.R.best.mass.total) has the fields
%     gears        discs filled as private/gearMass has it
%     shafts       hollow shafts as long as the box is deep, and the sleeve; where the box
%                  stands on a shaft of the reducer, what that shaft has to grow by to reach
%                  through it (longer)
%     longer       that length [mm], 0 for a drive shaft of its own
%     bearings     of the catalogue
%     quills       those of the accessories as they are drawn (gbd.agb.quillShape), and that
%                  to the reducer
%     housing      rho wall factor (2A + P H), the outline A, P of the tips, bearing seats and
%                  pads with their metal, H the depth and the way from the rear face of the
%                  reducer past its bearing bosses: the relation and factors of the mass model
%                  of the reducer
%     pads         studs, seal and seal cover of each pad (rule pad_mass)
%     misc         the share misc_share for oil jets, tubes, bolts, as for the reducer
%     total        their sum
%     accessories  the accessories themselves, those whose mass is known; not in the total
%     n_unknown    how many of them have no known mass
%     reducer      m_reducer
%     allowance    what the mass of the reducer already holds for accessory drives: its item
%                  m_accessory with the share misc_share of it; 0 for most engines
%     both         reducer - allowance + total: the two gearboxes together

r = gbd.agb.rules();
rho = in.rho_steel;
W = X.W;
G = W.gears;
m = struct('gears', sum(gearMass([G.z] .* [G.mn], [G.b], r, rho)), 'shafts', 0, 'bearings', 0, 'quills', 0, ...
    'housing', 0, 'pads', numel(A) * r.pad_mass, 'misc', 0, 'total', 0, 'longer', longer(X, t, r), 'accessories', 0, 'n_unknown', 0, ...
    'reducer', m_reducer, 'allowance', (1 + in.misc_share) * in.m_accessory, 'both', 0);
for j = 1:numel(X.shafts)
    s = X.shafts(j);
    if s.own
        m.shafts = m.shafts + rho * pi / 4 * (s.s.sh.d_o^2 - s.d_i^2) * X.depth;
        m.bearings = m.bearings + s.b.mass;
    end
end
if m.longer > 0
    m.shafts = m.shafts + rho * pi / 4 * t.d_o^2 * (1 - in.shaft_bore^2) * m.longer;
end
m.quills = rho * sum(arrayfun(@(a) a.q.V, A));
if ~isempty(X.quill)
    m.quills = m.quills + X.quill.mass;
end
way = X.depth;
if strcmp(t.side, 'rear')
    way = way - t.z + X.standoff;
end
[~, area, len] = gbd.cad.hullOutline(circlesOf(X, A, r));
m.housing = in.rho_al * r.wall * r.housing_factor * (2 * area + len * way);
m.misc = in.misc_share * (m.gears + m.shafts + m.bearings + m.quills + m.housing + m.pads);
m.total = m.gears + m.shafts + m.bearings + m.quills + m.housing + m.pads + m.misc;
known = [A.m];
m.n_unknown = sum(isnan(known));
m.accessories = sum(known(~isnan(known)));
m.both = m.reducer - m.allowance + m.total;
end

function L = longer(X, t, r)
% How much longer the shaft of the reducer gets that runs through the box [mm]: behind the
% reducer the coupling of the engine has to come out of the far wall, in front of it the
% propeller flange moves by what the box is deeper than its room (gbd.agb.coupling).
L = 0;
if strcmp(t.drive, 'own')
    return
end
L = X.depth + 2 * r.wall;
if strcmp(t.side, 'rear')
    L = L - t.z + X.standoff;
else
    L = max(0, L + gbd.cad.rule('running_clearance') - gbd.cad.rule('flange_gap'));
end
end
