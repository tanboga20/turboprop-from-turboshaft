function L = layout(t, s1, s2, in)
%LAYOUT The shafts and bearings of one M1 design, by rgb_layout.
%   L = gbd.arch.m1.layout(t, s1, s2, in) is rgb_layout(t, s1, s2, in) with the loads of
%   the propeller that it does not know:
%     - at limit load the moment by gbd.arch.layout.limitMoment, with the 1P moment, in the
%       place of M_gyro;
%     - the design bending moment of the propeller shaft, in.M_shaft, where it is given: the
%       propeller shaft and its bearings are then those of gbd.arch.layout.propShaft, and
%       checks_ok takes them;
%     - the shafts whose diameters another condition than the strength sets, in.sized
%       (gbd.size.shafts, by gbd.arch.layout.forShaft): their bearings follow.
%     - the steel of the bearings (gbd.arch.layout.steelRating);
%     - the rim of the ring the user gives (gbd.arch.stage.ringMass);
%     - how much wider the housing is for its oil (gbd.arch.layout.sumpGrowth).
%   The masses of rgb_layout are left out: the mass of a design is that of its drawn parts
%   (gbd.arch.layout.drawnMass). Without the loads and the diameters the rest is that of
%   rgb_layout to the last bit. [] when a shaft finds no diameter.

own = in;
own.M_gyro = gbd.arch.layout.limitMoment(in);
own.m_accessory = 0;            % rgb_layout reads it for its own mass, which is left out
L = gbd.arch.layout.steelRating(rgb_layout(t, s1, s2, own), in);
if isempty(L)
    return
end
L = rmfield(L, 'mass');
if isfield(in, 'ring_rim')
    [~, L.env.D_h] = gbd.arch.stage.ringMass(in, s2.dr, s2.m, s2.b);
    L.env.D_z = max(s1.g.d2 + 2 * s1.mn, L.env.D_h) + 30;
end
L.env.D_z = L.env.D_z + gbd.arch.layout.sumpGrowth(in);
sized = isfield(in, 'sized');
if ~isfield(in, 'M_shaft') && ~sized
    return
end
prop = L.prop;
if isfield(in, 'M_shaft') || sized && isfield(in.sized, 'prop')
    prop = gbd.arch.layout.propShaft(gbd.arch.layout.forShaft(in, 'prop'));
end
if isempty(prop)
    L = [];
    return
end
for key = {'inp', 'mid'}                    % a shaft with diameters of its own
    if ~sized || ~isfield(in.sized, key{1})
        continue
    end
    x = gbd.arch.layout.steelRating(rgb_layout(t, s1, s2, gbd.arch.layout.forShaft(own, key{1})), in);
    if isempty(x)
        L = [];
        return
    end
    L.(key{1}) = x.(key{1});
end
L.prop = prop;
L.checks_ok = all([L.inp.roller.DN, L.mid.roller.DN, prop.QJ.DN] <= in.DN_max) ...
    && L.inp.ncr_ok && L.mid.ncr_ok && prop.ncr_ok;
end
