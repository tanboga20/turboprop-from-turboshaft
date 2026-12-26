function v = padValues(p)
%PADVALUES The ratings of a pad p (gbd.agb.pads) under the names of the accessory table.
%   n_lo and n_hi are its speed range, or its rated speed twice when it has no range.

v = struct('n_lo', p.n_lo, 'n_hi', p.n_hi, 'T', p.T, 'T_over', p.T_over_Nm, ...
    'T_static', p.T_static_Nm, 'M_over', p.M_over_Nm);
if isnan(v.n_lo) || isnan(v.n_hi)
    [v.n_lo, v.n_hi] = deal(p.n_rpm);
end
end
