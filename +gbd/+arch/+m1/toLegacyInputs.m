function in = toLegacyInputs(S)
%TOLEGACYINPUTS Inputs of the legacy M1 sizing engine from the design parameters.
%   in = gbd.arch.m1.toLegacyInputs(S)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct). in is gbd.arch.baseInputs(S), the mapping of the
%   parameters onto legacy rgb_inputs() that every architecture shares (torques, speeds,
%   propeller loads, planet counts, bearing life, gear steel and criteria; its header
%   lists them), with the tooth-count search ranges of M1 from rgb_inputs: z1_range,
%   u1_range, zs_range and zp_range. Its fields stand in the order of rgb_inputs. With
%   the values of the turboprop-from-turboshaft study, in equals rgb_inputs() exactly.
%   Error gbd:arch:steel when gear_steel names no contact fatigue limit.

base = rgb_inputs();
in = gbd.arch.baseInputs(S);
for f = {'z1_range', 'u1_range', 'zs_range', 'zp_range'}
    in.(f{1}) = base.(f{1});
end
in = orderfields(in, base);
end
