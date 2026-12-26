function Y = story(in, out)
%STORY What the oil film calculation does, step by step, for its report.
%   Y = gbd.calc.film.story(in, out) for the inputs in and their result out
%   (gbd.calc.film.compute), with the fields of gbd.calc.tell. The texts:
%   data/strings/storyfilm.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
value = @(id) out.rows(strcmp(ids, id)).value;
short = @(id) gbd.calc.shared.short(value(id));
s = gbd.calc.step();
if has('contact')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text', short('v')));
    s(end + 1) = gbd.calc.step(none, say('1_friction', short('mu'), short('slide')));
    s(end + 1) = gbd.calc.step(none, say('1_rise', short('w'), short('flash')));
    tooth = say('2_tooth');
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text', gbd.calc.shared.short(in.Tteeth_C)), '«T_M» + «T_{fl}»', 'contact', ...
        'Values', [{'T_M', in.Tteeth_C, '°C'}, tooth]);
    if has('contact_max')
        s(end + 1) = gbd.calc.step(none, say('2_worst', short('contact_max')));
    end
    s(end + 1) = gbd.calc.step(none, say('2_risk', short('scuff'), short('scuff_low')));
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text', height(gbd.therm.provenGears())));
end
if has('lambda')
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text', short('h')));
    s(end + 1) = gbd.calc.step(none, say('4_sigma'), 'sqrt(2) * 1.11 «Ra»', 'sigma');
    s(end + 1) = gbd.calc.step(none, say('4_ratio'), '«h_{min}»/«\sigma»', 'lambda');
end
if has('relief')
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text', short('relief')));
end

if has('ff_A')
    s(end + 1) = gbd.calc.step(say('6_title'), say('6_text', short('ff_y')));
    s(end + 1) = gbd.calc.step(none, say('6_ratio', short('ff_tau'), short('ff_per')), ...
        '«\tau_{eff}»/«\tau_{per}» + 0.04', 'ff_A');
end
if has('mp_lam')
    s(end + 1) = gbd.calc.step(say('7_title'), say('7_text', short('mp_T')));
    s(end + 1) = gbd.calc.step(none, say('7_ratio', short('mp_h')), '«h_Y»/«Ra»', 'mp_lam');
    if has('mp_limit')
        s(end + 1) = gbd.calc.step(none, say('7_limit', short('mp_limit')));
    end
end

state = @(id) char([out.checks(strcmp({out.checks.id}, id)).state]);
worst = 'contact';
if has('contact_max')
    worst = 'contact_max';
end
if ~has('contact')
    t = say('lead_none');
elseif value('contact') > value('scuff')
    t = say('lead_bad', short('contact'), short('scuff'));
elseif strcmp(state('contact'), 'pass')
    t = say('lead_good', short('contact'), short(worst));
else
    t = say('lead_unsure', short('contact'), short(worst));
end
for id = {'flank_fracture', 'micropitting'}
    if has('contact') && strcmp(state(id{1}), 'finding')
        t = strcat(t, {' '}, say(['lead_' id{1}]));
    end
end
texts = {'contact', 'contact'; 'lambda', 'lambda'; 'flank_fracture', 'fracture'; 'micropitting', 'micro'; ...
    'flank_fracture_ring', 'fracture'; 'micropitting_ring', 'micro'};
unused = {};
if strcmp(char(in.pair_type), 'internal')
    unused = {'K_rest', 'mp_class', 'film_case', 'CHD_mm', 'HV_surface', 'HV_core'};
elseif strcmp(char(in.film_case), 'other')
    unused = {'CHD_mm', 'HV_surface', 'HV_core'};
end
Y = gbd.calc.tell('storyfilm', t, s, texts, unused);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyfilm_' key], varargin{:});
end
