function m = boxMass(parts, own, prop, env, in, bores)
%BOXMASS The mass breakdown of a gearbox design: its parts, its shafts, bearings, housing and the rest.
%   m = gbd.arch.layout.boxMass(parts, own, prop, env, in)
%   m = gbd.arch.layout.boxMass(parts, own, prop, env, in, bores)
%
%   The tail of the rough mass model (legacy rgb_mass, as rgb_layout sums it) that the
%   architectures with a propeller shaft share (M0, M2, M3, M4). parts is a struct of the
%   architecture's own part masses [kg] (sun, planets, ring, carrier, those of two stages,
%   or a pinion and a gear), kept in its order; own the masses of its own shafts [kg] (the
%   input quill shaft, an intermediate shaft, a pinion shaft), added in turn, [] for
%   none; prop the propeller shaft of gbd.arch.layout.propShaft or gearPropShaft (its sh,
%   the size_shaft output), [] for none; env the housing envelope with a, D_z and L_g
%   [mm]; in the legacy-form inputs. bores (optional, [] by default) holds the outer
%   diameters [mm] of the own shafts on bearings (M0's pinion shaft, M3's input and idler
%   shafts), each with two roller bearings and a QJ of width factor 1 on its bore
%   (rgb_layout.m:84-87); an own shaft that
%   floats without a bearing in the gearbox (the sun shafts of M2 and M4) has none.
%   m holds the fields of parts, then
%     prop_shaft  the propeller shaft with its flange (gbd.arch.layout.propShaftMass)
%     shafts      the own shafts, then the propeller shaft and its flange
%     bearings    the bearings of the own shafts of bores in turn, then the propeller
%                 shaft's two rollers and its QJ (rgb_layout.m:88): two bearings of width
%                 factor 1 and one of 1.2 on its bore
%     housing     rgb_mass('housing') of the envelope
%     accessory   the accessory drives, in.m_accessory
%     misc        the share in.misc_share of the subtotal, the sum of the fields above
%                 but prop_shaft, in that order
%     total       the subtotal plus misc
%   gbd.arch.m0.run, gbd.arch.m2.run, gbd.arch.m3.run and gbd.arch.m4.run build their
%   designs' masses with it, and M2 and M3 their lower bounds of the pruning: the same call
%   without their own shafts.

m = parts;
subtotal = 0;
for f = reshape(fieldnames(parts), 1, [])
    subtotal = subtotal + parts.(f{1});
end
shafts = 0;
for x = reshape(own, 1, [])
    shafts = shafts + x;
end
if nargin < 6
    bores = [];
end
m.prop_shaft = 0;
m.bearings = 0;
for d = reshape(bores, 1, [])               % two roller bearings and a QJ per shaft
    m.bearings = m.bearings + (2 * rgb_mass('bearing', in, d, 1) + rgb_mass('bearing', in, d, 1));
end
if ~isempty(prop)
    d = prop.sh.d_o;
    [m.prop_shaft, shaft, flange] = gbd.arch.layout.propShaftMass(prop.sh, in);
    shafts = shafts + shaft + flange;
    m.bearings = m.bearings + (2 * rgb_mass('bearing', in, d, 1) + rgb_mass('bearing', in, d, 1.2));
end
m.shafts = shafts;
m = orderfields(m, [reshape(fieldnames(parts), 1, []), {'prop_shaft', 'shafts', 'bearings'}]);
m.housing = rgb_mass('housing', in, env.a, env.D_z, env.L_g);
m.accessory = in.m_accessory;
subtotal = subtotal + m.shafts + m.bearings + m.housing + m.accessory;
m.misc = in.misc_share * subtotal;
m.total = subtotal + m.misc;
end
