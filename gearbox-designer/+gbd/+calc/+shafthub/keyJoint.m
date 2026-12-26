function r = keyJoint(T, d, l, form, K)
%KEYJOINT The surface pressures and the shear of a parallel key connection.
%   r = gbd.calc.shafthub.keyJoint(T, d, l, form, K) for the torque T [N·m] on a shaft of
%   diameter d [mm] with one parallel key of length l [mm], form 'A' (round ends) or 'B'
%   (straight ends), its dimensions from the key table K (gbd.calc.shafthub.keys: the row
%   whose step holds d, over d_lo up to d_hi). r has the fields
%     found            true when the table has a row for d
%     b, h, t1, t2     the key and keyway of that row [mm]
%     l_tr             the length that carries: l - b for form A, l for form B
%                      (Springer Handbook of Mechanical Engineering, 2nd ed. 2021, 15.4.1,
%                      p. 553)
%     p_shaft          2000 T/(d t1 l_tr), the pressure on the keyway flank in the shaft
%                      [MPa] (the same, (15.85), p. 552)
%     p_hub            2000 T/(d (h - t1) l_tr), the pressure on the key flank in the hub
%                      [MPa], over the key's height above the shaft ((15.84), p. 552)
%     tau              2000 T/(d b l_tr), the shear of the key [MPa] (ITU course note
%                      Mil-Gobek, V. Temiz, p. 100)
%   One key carries alone (bearing factor 1, (15.84)). Without a row for d the
%   dimensions and the results are NaN; with l_tr <= 0 (a form A key no longer than its
%   width) the results are NaN.
%   Error gbd:shafthub:form for a form other than 'A' or 'B' (a programming error:
%   compute checks the choice first).

if ~any(strcmp(form, {'A', 'B'}))
    error('gbd:shafthub:form', 'The form of a parallel key is ''A'' or ''B''.');
end
hit = find(K.d_lo < d & K.d_hi >= d, 1);
r = struct('found', ~isempty(hit), 'b', NaN, 'h', NaN, 't1', NaN, 't2', NaN, 'l_tr', NaN, ...
    'p_shaft', NaN, 'p_hub', NaN, 'tau', NaN);
if isempty(hit)
    return
end
r.b = K.b(hit);
r.h = K.h(hit);
r.t1 = K.t1(hit);
r.t2 = K.t2(hit);
r.l_tr = l;
if strcmp(form, 'A')
    r.l_tr = l - r.b;
end
if ~(r.l_tr > 0)
    return
end
Tn = 2000 * T;                 % N·m to the circumferential force times d [N·mm]
r.p_shaft = Tn / (d * r.t1 * r.l_tr);
r.p_hub = Tn / (d * (r.h - r.t1) * r.l_tr);
r.tau = Tn / (d * r.b * r.l_tr);
end
