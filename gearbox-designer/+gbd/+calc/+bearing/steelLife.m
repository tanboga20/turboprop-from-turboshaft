function a = steelLife(a_ISO, a_S)
%STEELLIFE The life factor of the oil and that of the steel together [-].
%   a = gbd.calc.bearing.steelLife(a_ISO, a_S) = max(a_ISO, a_S min(a_ISO, 1)), for a_ISO of
%   gbd.calc.bearing.aiso and a_S of gbd.calc.bearing.steel. The life is a_1 a L_10.
%   An a_ISO above 1 already stands for clean steel in clean oil, so the two are not multiplied: the
%   larger one counts. A poor oil film (a_ISO below 1) takes its share from the better steel too.
%   A bearing maker's chart shows the same (Lynwander, Gear Drive Systems, Figure 4.15a): with a
%   thick film the factor is 4 for ordinary and at most 7 for vacuum-melted steel. NaN stays NaN.

a = max(a_ISO, a_S .* min(a_ISO, 1, 'includenan'), 'includenan');
end
