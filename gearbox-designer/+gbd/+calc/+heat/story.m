function Y = story(in, out)
%STORY What the case hardening calculation does, step by step, for its report.
%   Y = gbd.calc.heat.story(in, out) for the inputs in and their result out
%   (gbd.calc.heat.compute), with the fields of gbd.calc.tell, for carburizing or
%   nitriding. The texts: data/strings/storyheat.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && isfinite(out.rows(strcmp(ids, id)).value);
value = @(id) out.rows(strcmp(ids, id)).value;
short = @(id) gbd.calc.shared.short(value(id));
carb = strcmp(char(in.heat_process), 'carburize');
s = gbd.calc.step();
if has('bH')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text'), '4 «p_0» «R» (1 - 0.3^2)/(1000 «E»)', 'bH');
    s(end + 1) = gbd.calc.step(none, say('1_below'), '0.786 «b_H»', 'z');
    s(end + 1) = gbd.calc.step(none, say('1_need'), '«k» «z_{max}»', 'need');
end
if has('depth_lo')
    s(end + 1) = gbd.calc.step(say('2_title'), say(['2_' char(in.heat_process)]));
    if carb && has('c_lo')
        s(end + 1) = gbd.calc.step(none, none, '0.2835 «m_n»^0.7016', 'c_lo');
        s(end + 1) = gbd.calc.step(none, none, 'min(0.4730 «m_n»^0.6198, 0.4 «m_n», 6)', 'c_hi');
        s(end + 1) = gbd.calc.step(none, say('2_tip'), '0.56 «s_{an}»', 'c_tip');
    end
    if ~carb && has('n_deep') && value('need') > 0.6
        s(end + 1) = gbd.calc.step(none, say('2_deep'), 'max(0.6, min(0.2 «m_n», 1))', 'n_deep');
    end
    s(end + 1) = gbd.calc.step(none, say('2_chosen', short('depth_lo'), short('depth_hi')));
end
if carb && has('before_lo')
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), '«d_{min}» + «q»', 'before_lo');
    s(end + 1) = gbd.calc.step(none, none, '«d_{max}» + «q»', 'before_hi');
    if has('time')
        s(end + 1) = gbd.calc.step(none, say('3_time', in.Tc_C, short('time')));
    end
end

if has('depth_lo')
    t = say(['lead_' char(in.heat_process)], short('depth_lo'), short('depth_hi'));
    failed = out.checks(strcmp({out.checks.state}, 'finding'));
    if ~isempty(failed)
        t = strcat(t, {' '}, say(['lead_' failed(1).id]));
    end
else
    t = say('lead_none');
end
unused = {};
if ~carb
    unused = {'stock_mm', 'Tc_C', 'Cs_pct', 'C0_pct', 'core_HRC'};
end
Y = gbd.calc.tell('storyheat', t, s, {'depth_low', 'low'; 'depth_high', 'high'; 'depth_load', 'load'; 'tip_through', 'tip'
    'surface_hardness', 'surface'; 'core_hardness', 'core'}, unused);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyheat_' key], varargin{:});
end
