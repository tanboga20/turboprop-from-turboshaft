function f = heatFactor(T_C, steel)
%HEATFACTOR What the heat of a bearing leaves of its load rating [-].
%   f = gbd.calc.bearing.heatFactor(T_C, steel) for bearing temperatures T_C [°C]: the rating C counts
%   as f C, so the life gets the factor f^p. steel is
%     'normal', 'S1'   bearing steel made stable for 150 and for 200 °C: 1 up to 150 °C, 0.95 at 175,
%                      0.90 at 200, 0.75 at 250 °C, straight lines between, 0.75 above (NSK, Technical
%                      Insight TI/E/0102, Table "Temperature factor")
%     'M50'            1: at 260 °C its hardness has fallen from 62 to 59 HRC, still above the
%                      58 HRC a bearing needs (NASA TM-102529, Eq. (2), Table 4)
%   NaN for a temperature that is NaN.

if strcmp(steel, 'M50')
    f = ones(size(T_C));
    f(isnan(T_C)) = NaN;
    return
end
f = interp1([150 175 200 250], [1 0.95 0.90 0.75], min(max(T_C, 150), 250));
f(isnan(T_C)) = NaN;
end
