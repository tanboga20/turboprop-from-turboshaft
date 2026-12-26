function p = pads(id)
%PADS The standard drive pads accessories bolt to.
%   T = gbd.agb.pads()     every pad: the table data/agb/pads.csv (gbd.agb.data)
%   p = gbd.agb.pads(id)   one pad as a struct, for instance 'AND20002-XII-K' or 'MS3326-2'
%
%   p has the columns of the table, texts as char:
%     status         'active', 'superseded' by a later revision, 'inactive' for new design or
%                    'cancelled'. The AND pads are of the last two: they stay here for the
%                    accessories that have them
%     T_Nm, P_kW     rated torque [N·m] or rated power [kW]: a standard gives one of them
%     n_rpm          rated speed [rpm]; n_lo and n_hi its range, NaN where it is not given
%     T_over_Nm, T_static_Nm   short overload and static torque [N·m]
%     m_max_kg, M_over_Nm      largest mass [kg] and overhung moment [N·m] of the accessory
%     spline_z, spline_m_mm    teeth and module [mm] of the spline
%     studs, stud, bolt_circle_mm, pilot_mm    studs, their thread, bolt circle and pilot
%     outline_mm     diameter of the circle around the flange of the pad [mm]
%   and two of its own:
%     T              torque the pad delivers at its rated speed [N·m]: T_Nm, or P_kW over
%                    that speed
%     spline_d_mm    pitch diameter of the spline [mm], teeth times module
%   A value the document does not give is NaN. Error gbd:agb:pad for an unknown id.

T = gbd.agb.data('pads');
if nargin == 0
    p = T;
    return
end
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:agb:pad', 'Unknown drive pad: %s.', char(string(id)));
end
p = table2struct(T(k, :));
for f = reshape(fieldnames(p), 1, [])
    if isstring(p.(f{1}))
        p.(f{1}) = char(p.(f{1}));
    end
end
p.T = p.T_Nm;
if isnan(p.T)
    p.T = p.P_kW * 1000 / (p.n_rpm * pi / 30);
end
p.spline_d_mm = p.spline_z * p.spline_m_mm;
end
