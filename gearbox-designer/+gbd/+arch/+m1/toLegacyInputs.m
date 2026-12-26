function in = toLegacyInputs(S)
%TOLEGACYINPUTS Inputs of the sizing functions of M1 from the design parameters.
%   in = gbd.arch.m1.toLegacyInputs(S)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct). in is gbd.arch.baseInputs(S), the mapping of the
%   parameters onto rgb_inputs() that every architecture shares (torques, speeds,
%   propeller loads, planet counts, bearing life, gear steel and criteria; its header
%   lists them), with the tooth-count search ranges of M1 from rgb_inputs: z1_range,
%   u1_range, zs_range and zp_range, and the helix angle of the first stage from
%   stage1_tooth (gbd.arch.stage.helixAngle): 'helical' gives rgb_inputs.beta1 (15 deg),
%   'spur' gives 0. A spur first stage changes nothing else: its other factors are those
%   of the helical stage (rgb_inputs), as the trace of M1 says. Its fields stand in the order of
%   rgb_inputs, the fields of a plain planet bearing (gbd.arch.baseInputs) after them.
%   With the values of the T700 example, in equals rgb_inputs()
%   without its m_max and m_accessory (gbd.arch.baseInputs) exactly.
%   Errors: gbd:arch:steel when gear_steel names no gear steel grade,
%   gbd:arch:tooth when stage1_tooth is neither 'helical' nor 'spur'.

base = rmfield(rgb_inputs(), {'m_max', 'm_accessory'});
in = gbd.arch.baseInputs(S);
for f = {'z1_range', 'u1_range', 'zs_range', 'zp_range'}
    in.(f{1}) = base.(f{1});
end
in.beta1 = gbd.arch.stage.helixAngle(S.stage1_tooth);
own = setdiff(fieldnames(in), fieldnames(base), 'stable');
in = orderfields(in, [fieldnames(base); own]);
end
