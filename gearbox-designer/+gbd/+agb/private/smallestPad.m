function id = smallestPad(T, a)
%SMALLESTPAD The smallest standard pad that carries an accessory.
%   id = smallestPad(T, a) for the table T of gbd.agb.pads() and an accessory a of
%   gbd.agb.list: the pad has to carry its torque, or its power at its speed, its overhung
%   moment and its mass as far as they are known; of two of one size the one with the lower
%   rating. Only standards in force are offered. '' when there is none. Pads of starters go
%   to starters only.

isStart = endsWith(T.id, 'S') | T.use_en == "Starter";
omega = (a.n_lo + a.n_hi) / 2 * pi / 30;
ok = (T.T_Nm * (1 + 1e-5) >= a.T | T.P_kW * 1000 * (1 + 1e-5) >= a.T * omega) & ~isnan(T.outline_mm) ...
    & T.status == "active" & isStart == strcmp(a.kind, 'starter');
if ~isnan(a.M_over)
    ok = ok & T.M_over_Nm * (1 + 1e-5) >= a.M_over;
end
if ~isnan(a.m)
    ok = ok & T.m_max_kg >= a.m;
end
T.spare = max(T.T_Nm, T.P_kW * 1000 / omega);              % the torque it could deliver
T = sortrows(T(ok, :), {'outline_mm', 'spare', 'M_over_Nm', 'id'});
id = '';
if height(T) > 0
    id = char(T.id(1));
end
end
