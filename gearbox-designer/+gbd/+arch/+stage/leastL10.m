function L = leastL10(in)
%LEASTL10 The basic life a roller planet bearing needs [h].
%   L = gbd.arch.stage.leastL10(in) = L_10,req/a_S with the life factor a_S of its steel
%   (in.a_steel.planet, gbd.arch.steelFactors), L_10,req itself for catalogue steel. The basic
%   life L_10 of ISO 281 knows nothing of the steel, so the steel counts on this side.

L = in.L10_req;
if isfield(in, 'a_steel')
    L = L / in.a_steel.planet;
end
end
