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
if has('index')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text', short('v')));
    s(end + 1) = gbd.calc.step(none, say('1_rough'), 'min(3, 50/(50 - 1.11 «Ra»/0.0254))', 'rough');
    s(end + 1) = gbd.calc.step(none, say('1_rise', short('w')), '0.01599715 «w»^0.75 «k_S» «Z_t» sqrt(«n_1»)', 'dT');
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text', in.Tb_C), '«T_b» + «\Delta T»', 'index');
    s(end + 1) = gbd.calc.step(none, say('2_risk', short('risk'), short('mu')));
end
if has('energy')
    if has('energy_limit')
        s(end + 1) = gbd.calc.step(say('3_title'), say('3_text', short('energy'), short('energy_limit')));
    end
end
if has('lambda')
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text', short('h')));
    s(end + 1) = gbd.calc.step(none, say('4_sigma'), 'sqrt(2) * 1.11 «Ra»', 'sigma');
    s(end + 1) = gbd.calc.step(none, say('4_ratio'), '«h_{min}»/«\sigma»', 'lambda');
end
if has('relief')
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text', short('relief')));
end

state = @(id) char([out.checks(strcmp({out.checks.id}, id)).state]);
if ~has('index')
    t = say('lead_none');
elseif strcmp(state('index'), 'pass') && strcmp(state('energy'), 'pass')
    t = say('lead_good', short('index'), in.Tindex_C);
elseif strcmp(state('index'), 'finding') && ~strcmp(state('energy'), 'pass')
    t = say('lead_bad', short('index'), in.Tindex_C);
else
    t = say('lead_unsure', short('index'), in.Tindex_C);
end
Y = gbd.calc.tell('storyfilm', t, s, {'index', 'index'; 'energy', 'energy'; 'lambda', 'lambda'}, {});
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyfilm_' key], varargin{:});
end
