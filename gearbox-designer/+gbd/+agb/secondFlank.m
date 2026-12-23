function YM = secondFlank(R, YS)
%SECONDFLANK The mean stress factor of a tooth root that bends both ways.
%   YM = gbd.agb.secondFlank(R, YS) is the factor Y_M on the bending limit of a tooth
%   whose two flanks carry load: a gear that drives an accessory with the flank its main
%   mesh leaves free, or an idler. R [-] is the stress ratio of the flank looked at: -1.2
%   times the load per face width of the other flank over its own (0: one flank only; -1.2:
%   an idler, whose two loads are equal), YS [-] the stress correction factor Y_S of the
%   tooth:
%     Y_M = 1/(1 - R (1 - M)/(1 + M)),  M = 0.8 - 0.15 Y_S
%   for case-carburised steel and a long life. R and YS are numbers or arrays of one size.
%   Source: ISO 6336-3, Annex B, as the earlier T700 study applies it (run_step26.m of
%   turboprop-from-turboshaft).

M = 0.8 - 0.15 * YS;
YM = 1 ./ (1 - R .* (1 - M) ./ (1 + M));
end
