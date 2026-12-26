function Cu = cuEstimate(kind, C0, Dpw)
%CUESTIMATE The rough estimate of the fatigue load limit of a bearing [N].
%   Cu = gbd.calc.bearing.cuEstimate(kind, C0, Dpw): kind 'ball' or 'roller', C0 the static
%   rating [N], Dpw the pitch diameter [mm]; NaN for one that is not known. ISO 281:2007,
%   B.3.3, (B.18) to (B.21).

if isnan(Dpw)
    Cu = NaN;
elseif strcmp(kind, 'ball')
    Cu = C0 / 22;
    if Dpw > 100
        Cu = Cu * (100 / Dpw)^0.5;
    end
else
    Cu = C0 / 8.2;
    if Dpw > 100
        Cu = Cu * (100 / Dpw)^0.3;
    end
end
end
