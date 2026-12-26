function Y = story(in, out)
%STORY What the blade calculation does, step by step, for its report.
%   Y = gbd.calc.blade.story(in, out) for the inputs in and their result out
%   (gbd.calc.blade.compute), with the fields of gbd.calc.tell. The formulas are those a reader
%   can follow by hand; the sums along the blade are told in words. The texts:
%   data/strings/storyblade.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
value = @(id) out.rows(strcmp(ids, id)).value;
short = @(id) gbd.calc.shared.short(value(id));
state = @(id) out.checks(strcmp({out.checks.id}, id)).state;
s = gbd.calc.step();
if has('T_cr')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text'), ...
        'sqrt((«V_{3}»/3.6)^2 + (pi «D» «n_{p}» «n_{3}/n_{p}»/(100*60))^2)', 'v_cr');
    way = 'form';
    if strcmp(in.bl_way, 'own')
        way = 'own';
    end
    s(end + 1) = gbd.calc.step(say('2_title'), say(['2_' way]));
    if strcmp(state('power'), 'pass')
        s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), '100 «T_{3}» («V_{3}»/3.6)/(1000 «P_{3}»)', 'eta_cr');
    end
    if has('need_cr')
        s(end + 1) = gbd.calc.step(say('4_title'), say('4_text'), '9.80665 «m»/(«L/D» «N»)', 'need_cr');
    end
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text'), '2 «B» «m_{b}»', 'm');
    s(end + 1) = gbd.calc.step(say('6_title'), say('6_text'));
    if strcmp(state('power'), 'pass')
        s(end + 1) = gbd.calc.step(none, none, '1000 «P_{1}»/(2 pi «n_{p}»/60)', 'Q');
    end
end

if any(strcmp({out.checks.state}, 'finding'))
    t = say('lead_fail');
elseif has('eta')
    t = say('lead', short('eta'), short('T_cr'), short('T_to'));
else
    t = say('lead_open');
end
meaning = {'power', 'power'; 'width', 'width'; 'tip', 'tip'; 'stress', 'stress'; 'thrust', 'thrust'};
meaning = meaning(ismember(meaning(:, 1), {out.checks.id}), :);
Y = gbd.calc.tell('storyblade', t, s, meaning, gbd.calc.blade.unused(in));
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyblade_' key], varargin{:});
end
