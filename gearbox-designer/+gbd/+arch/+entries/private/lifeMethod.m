function c = lifeMethod(lang, mission)
%LIFEMETHOD How the life factors of the gears of a stage come about, as its guide says it.
%   c = lifeMethod(lang, mission) is the paragraph of the method of a gear stage, in lang
%   'tr' or 'en': over the mission (mission true) the damage sum of ISO 6336-6, without one
%   the factors of the full load for the whole life. k is the gear in the rows of lifeRows.

cycles = ['N_L,k = 60·L_h·' gbd.ui.str('gearlife_per_minute', lang)];
if mission
    c = [gbd.ui.str('gearlife_method_mission', lang) newline cycles ...
        ',  Σ t_i·N_L,k/N(Z_NT,k·√τ_i) = 1,  Σ t_i·N_L,k/N(Y_NT,k·τ_i) = 1'];
else
    c = [gbd.ui.str('gearlife_method_full', lang) newline cycles];
end
end
