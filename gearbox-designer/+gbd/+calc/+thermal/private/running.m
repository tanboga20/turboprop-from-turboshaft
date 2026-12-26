function base = running(in)
%RUNNING The part of an operating point that all points of the temperature page share.
%   base = running(in) for the inputs in of gbd.calc.thermal.spec has the fields flows, T_ref,
%   T_feed, T_air, T_engine and flow of an operating point (gbd.therm.operate); f_T and f_n, the
%   shares of torque and speed, are left to the point.

base = struct('flows', struct('oil', char(in.thermal_oil)), 'T_ref', in.Tref_C, 'T_feed', in.Tin_C, 'T_air', in.Tair_C, ...
    'T_engine', in.Teng_C, 'flow', in.flow_pct / 100);
end
