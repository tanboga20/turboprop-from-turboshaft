function v = judge(ix, en, v_pitch, limit)
%JUDGE The verdict on the scuffing of a gear mesh from its two calculations.
%   v = gbd.calc.film.judge(ix, en, v_pitch, limit)
%     ix        the index, gbd.calc.film.index
%     en        the friction energy, gbd.calc.film.energy
%     v_pitch   speed of the pitch circle [m/s]
%     limit     the highest index allowed [°C]
%   v has the fields
%     class     'low' up to 136 °C, 'medium' up to 170 °C, 'high' above: the classes of the
%               survey (P. Lynwander, Gear Technology, May/June 1985)
%     scoring   'pass' or 'finding': the index against limit
%     energy    'pass' or 'finding': the energy against that of gears that scuffed in tests;
%               'not_evaluated' above the highest speed tested
%     state     the two together: 'pass' when both pass; 'high' when the index fails, and the
%               energy too or the mesh runs at 60 m/s or less; 'unsure' when only one of them fails
%               otherwise; 'not_evaluated' when the index passes and there is no test at this speed
%   Only above 60 m/s can the energy speak for a mesh whose index fails: there the test gears
%   carried more again than the index lets them (J. Vorgerd et al., Forsch. Ingenieurwes. 86, 2022,
%   Fig. 2), below it the two agree.
%   The page of the oil film and the page of the temperatures both judge scuffing here, so that
%   they cannot disagree.

v = struct('class', 'low', 'scoring', 'not_evaluated', 'energy', 'not_evaluated', 'state', 'not_evaluated');
if ~ix.ok || ~en.ok
    return
end
if ix.T > (338 - 32) / 1.8
    v.class = 'high';
elseif ix.T > (276 - 32) / 1.8
    v.class = 'medium';
end
word = {'finding', 'pass'};
v.scoring = word{1 + (ix.T <= limit)};
if ~isnan(en.limit)
    v.energy = word{1 + (en.E <= en.limit)};
end
FAST = 60;                                  % m/s
if strcmp(v.scoring, 'pass')
    v.state = v.energy;
    if strcmp(v.energy, 'finding')
        v.state = 'unsure';
    end
elseif v_pitch > FAST && ~strcmp(v.energy, 'finding')
    v.state = 'unsure';
else
    v.state = 'high';
end
end
