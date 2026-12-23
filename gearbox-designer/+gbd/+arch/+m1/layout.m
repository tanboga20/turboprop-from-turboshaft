function L = layout(t, s1, s2, in)
%LAYOUT The shafts, bearings and masses of one M1 design, by the legacy layout.
%   L = gbd.arch.m1.layout(t, s1, s2, in) is legacy rgb_layout(t, s1, s2, in) with the loads of
%   the propeller that it does not know:
%     - at limit load the moment by gbd.arch.layout.limitMoment, with the 1P moment, in the
%       place of M_gyro;
%     - the design bending moment of the propeller shaft, in.M_shaft, where it is given: the
%       propeller shaft and its bearings are then those of gbd.arch.layout.propShaft, the
%       masses of the shaft, its flange and its bearings change with it (legacy rgb_mass), and
%       with them misc, total and checks_ok.
%     - the shafts whose diameters another condition than the strength sets, in.sized
%       (gbd.size.shafts, by gbd.arch.layout.forShaft): their bearings and masses follow.
%   Without them L is that of rgb_layout to the last bit. [] when a shaft finds no diameter.

own = in;
own.M_gyro = gbd.arch.layout.limitMoment(in);
L = rgb_layout(t, s1, s2, own);
sized = isfield(in, 'sized');
if isempty(L) || ~isfield(in, 'M_shaft') && ~sized
    return
end
[prop, L0] = deal(L.prop, L);
if isfield(in, 'M_shaft') || sized && isfield(in.sized, 'prop')
    prop = gbd.arch.layout.propShaft(gbd.arch.layout.forShaft(in, 'prop'));
end
if isempty(prop)
    L = [];
    return
end
[shaft, bearings] = propMass(prop.sh, in);
[shaft0, bearings0] = propMass(L.prop.sh, in);
for key = {'inp', 'mid'}                    % a shaft with diameters of its own
    if ~sized || ~isfield(in.sized, key{1})
        continue
    end
    x = rgb_layout(t, s1, s2, gbd.arch.layout.forShaft(own, key{1}));
    if isempty(x)
        L = [];
        return
    end
    L.(key{1}) = x.(key{1});
    len = s1.b + in.span1_extra + 60;       % as rgb_layout counts it
    [new, old] = deal(L.(key{1}).sh, L0.(key{1}).sh);
    shaft = shaft + rgb_mass('shaft', in, new.d_o, new.d_i, len) - rgb_mass('shaft', in, old.d_o, old.d_i, len);
    bearings = bearings + 3 * (rgb_mass('bearing', in, new.d_o, 1) - rgb_mass('bearing', in, old.d_o, 1));
end
m = L.mass;
subtotal = m.total - m.misc + (shaft - shaft0) + (bearings - bearings0);
m.shafts = m.shafts + shaft - shaft0;
m.bearings = m.bearings + bearings - bearings0;
m.misc = in.misc_share * subtotal;
m.total = subtotal + m.misc;
L.mass = m;
L.prop = prop;
L.checks_ok = all([L.inp.roller.DN, L.mid.roller.DN, prop.QJ.DN] <= in.DN_max) ...
    && L.inp.ncr_ok && L.mid.ncr_ok && prop.ncr_ok;
end

function [shaft, bearings] = propMass(sh, in)
% The masses of the propeller shaft with its flange and of its three bearings, as rgb_layout
% counts them [kg].
shaft = rgb_mass('shaft', in, sh.d_o, sh.d_i, in.prop_span + 0.5 * in.prop_overhang + 50) ...
    + rgb_mass('flange', in, sh.d_o);
bearings = 2 * rgb_mass('bearing', in, sh.d_o, 1) + rgb_mass('bearing', in, sh.d_o, 1.2);
end
