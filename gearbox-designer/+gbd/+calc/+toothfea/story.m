function Y = story(in, out)
%STORY What the finite element analysis of the tooth root does, step by step, for its report.
%   Y = gbd.calc.toothfea.story(in, out) for the inputs in and their result out
%   (gbd.calc.toothfea.compute), with the fields of gbd.calc.tell. The texts:
%   data/strings/storytoothfea.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && isfinite(out.rows(strcmp(ids, id)).value);
value = @(id) out.rows(strcmp(ids, id)).value;
short = @(id) gbd.calc.shared.short(value(id));
s = gbd.calc.step();
if has('F_t')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text'), '2000 «T_1» cos(«\beta»°)/(«z_1» «m_n»)', 'F_t');
    s(end + 1) = gbd.calc.step(none, say('1_point'));
end
if has('sF0_iso')
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text'), '«Y_F/f_\varepsilon» «Y_S»', 'Y_iso');
    s(end + 1) = gbd.calc.step(none, say('2_stress'), '«F_t»/(«b» «m_n») «Y_{FS,ISO}»', 'sF0_iso');
end
if has('sF0_fea')
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text', value('nodes'), short('angle')));
    s(end + 1) = gbd.calc.step(none, say('3_stress'), '«F_t»/(«b» «m_n») «Y_{FS,FEA}»', 'sF0_fea');
    s(end + 1) = gbd.calc.step(none, say('3_mesh', short('convergence')));
end
if has('difference')
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text'), '100 («\sigma_{F0,FEA}»/«\sigma_{F0,ISO}» - 1)', 'difference');
    word = {'lead_near', 'lead_far'};
    t = say(word{1 + any(strcmp({out.checks.state}, 'finding'))}, short('sF0_fea'), short('sF0_iso'), ...
        gbd.calc.shared.short(abs(value('difference'))));
    if abs(value('difference')) < 0.1               % no difference worth a number
        t = say('lead_same', short('sF0_iso'));
    end
elseif has('sF0_iso')
    t = say('lead_iso', short('sF0_iso'));
else
    t = say('lead_none');
end
Y = gbd.calc.tell('storytoothfea', t, s, {'root_difference', 'difference'; 'mesh_convergence', 'mesh'}, {});
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storytoothfea_' key], varargin{:});
end
