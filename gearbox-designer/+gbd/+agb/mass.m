function m = mass(X, t, A, in, m_reducer)
%MASS The mass of an accessory gearbox, item by item [kg].
%   m = gbd.agb.mass(X, t, A, in, m_reducer) for a train X of gbd.agb.sizeTrain on the
%   take-off t, the accessories A (gbd.agb.duties), the inputs of the design in and the mass
%   of the reducer m_reducer (res.R.best.mass.total) has the fields
%     gears        discs filled as private/gearMass has it
%     shafts       hollow shafts as long as the box is deep, and the sleeve
%     bearings     of the catalogue
%     quills       those of the accessories, 40 mm long, and that to the reducer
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
    'housing', 0, 'pads', numel(A) * r.pad_mass, 'misc', 0, 'total', 0, 'accessories', 0, 'n_unknown', 0, ...
    'reducer', m_reducer, 'allowance', (1 + in.misc_share) * in.m_accessory, 'both', 0);
for j = 1:numel(X.shafts)
    s = X.shafts(j);
    if s.own
        m.shafts = m.shafts + rho * pi / 4 * (s.s.sh.d_o^2 - s.d_i^2) * X.depth;
        m.bearings = m.bearings + s.b.mass;
    end
end
m.quills = sum(arrayfun(@(a) rho * pi / 4 * a.q.d_body^2 * 40, A));
if ~isempty(X.quill)
    m.quills = m.quills + X.quill.mass;
end
way = X.depth;
if strcmp(t.side, 'rear')
    way = way - t.z;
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
