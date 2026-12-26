function Se = endurance(body, t)
%ENDURANCE The fatigue limit of the core of a gear body t mm thick [MPa], by the rule of shaft_check.
%   body with R_m [MPa], width [mm] and k_e. The size factor takes the round bar as strong as this
%   section, d = 0.808 sqrt(t b) (Shigley).

d = 0.808 * sqrt(t * body.width);
if d <= 51
    kb = 1.24 * max(d, 2.8)^(-0.107);
else
    kb = 1.51 * d^(-0.157);
end
Se = min(0.5 * body.Rm, 700) * 1.38 * body.Rm^(-0.067) * kb * body.ke;
end
