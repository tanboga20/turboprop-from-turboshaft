function [M_alt, M_lim] = propMoments(in)
%PROPMOMENTS The bending moments of the propeller alone at the outer bearing [N·m].
%   [M_alt, M_lim] = gbd.arch.layout.propMoments(in), in the legacy-form inputs
%   (gbd.arch.baseInputs), is the moment of the propeller's own loads at the outer
%   bearing of the propeller shaft (legacy rgb_layout.m:58-59):
%     M_alt = M_1P + m_prop g a                for fatigue: the steady 1P moment and the
%                                              1 g weight
%     M_lim = nz_gyro m_prop g a + M_gyro      at limit load (LD-05): the weight at the
%                                              load factor and the gyroscopic moment
%   with a = prop_overhang [mm]. A carrier-driven propeller shaft takes them as its
%   moments (gbd.arch.layout.propShaft); one that also carries a gear takes the larger of
%   them and the gear's moment with half of them (gbd.arch.layout.gearPropShaft).

a = in.prop_overhang;
M_alt = in.m_prop * in.g * a / 1e3 + in.M_1P;
M_lim = in.m_prop * in.nz_gyro * in.g * a / 1e3 + in.M_gyro;
end
