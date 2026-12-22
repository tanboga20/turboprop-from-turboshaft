function o = plainOptions(in)
%PLAINOPTIONS The options of the plain planet bearing of a run.
%   o = gbd.arch.stage.plainOptions(in) is the default options of
%   gbd.arch.stage.plainPlanet with the allowable mean pressure, the oil inlet temperature
%   and the allowable outlet temperature of the legacy-form inputs in (in.p_plain_MPa,
%   in.T_oil_in_C, in.T_oil_out_C: gbd.arch.baseInputs), when in has them. The sizing, the trace and the calculators take the clearance, the oil, its
%   feed and the limits from here.

o = gbd.arch.stage.plainPlanet();
if isfield(in, 'p_plain_MPa')
    o.p_lim_MPa = in.p_plain_MPa;
end
if isfield(in, 'T_oil_in_C')
    o.T_en = in.T_oil_in_C;
end
if isfield(in, 'T_oil_out_C')
    o.T_lim_C = in.T_oil_out_C;
end
end
