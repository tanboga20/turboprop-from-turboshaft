function in = toLegacyInputs(S)
%TOLEGACYINPUTS Inputs of the legacy M1 sizing engine from the design parameters.
%   in = gbd.arch.m1.toLegacyInputs(S)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct). in is gbd.arch.baseInputs(S), the mapping of the
%   parameters onto legacy rgb_inputs() that every architecture shares (torques, speeds,
%   propeller loads, planet counts, bearing life, gear steel and criteria; its header
%   lists them), with the tooth-count search ranges of M1 from rgb_inputs: z1_range,
%   u1_range, zs_range and zp_range, and the helix angle of the first stage from
%   stage1_tooth: 'helical' keeps rgb_inputs.beta1 (15 deg), 'spur' sets beta1 = 0. A
%   spur first stage changes nothing else: its other factors are those of the helical
%   stage (rgb_inputs), as the trace of M1 says. Its fields stand in the order of
%   rgb_inputs. With the values of the turboprop-from-turboshaft study, in equals
%   rgb_inputs() exactly.
%   Errors: gbd:arch:steel when gear_steel names no contact fatigue limit,
%   gbd:arch:tooth when stage1_tooth is neither 'helical' nor 'spur'.

base = rgb_inputs();
in = gbd.arch.baseInputs(S);
for f = {'z1_range', 'u1_range', 'zs_range', 'zp_range'}
    in.(f{1}) = base.(f{1});
end
switch char(S.stage1_tooth)
    case 'helical'                          % rgb_inputs.beta1
    case 'spur'
        in.beta1 = 0;
    otherwise
        error('gbd:arch:tooth', 'stage1_tooth must be ''helical'' or ''spur''; got ''%s''.', ...
            char(S.stage1_tooth));
end
in = orderfields(in, base);
end
