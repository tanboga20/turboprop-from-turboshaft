function Y = story(in, out)
%STORY What the torsion calculation does, step by step, for its report.
%   Y = gbd.calc.torsion.story(in, out) for the inputs in and their result out
%   (gbd.calc.torsion.compute), with the fields of gbd.calc.tell. The texts:
%   data/strings/storytorsion.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && isfinite(out.rows(strcmp(ids, id)).value);
value = @(id) out.rows(strcmp(ids, id)).value;
short = @(id) gbd.calc.shared.short(value(id));
shares = has('share');                  % the vibration is judged by what it does
share = {};
if shares
    share = {gbd.calc.shared.short(value('share'), 100), gbd.calc.shared.short(value('share_most'), 100)};
end
s = gbd.calc.step();
if has('mode1')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text', nnz(~cellfun(@isempty, regexp(ids, '^mode\d+$', 'once')))));
    s(end + 1) = gbd.calc.step(none, say('1_first', short('mode1')));
end
if has('excitation1')
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text', in.nlo_pct, in.nhi_pct));
    if has('distance')
        distance = out.rows(strcmp(ids, 'distance')).value;
        word = {'2_margin', '2_inside'; '2_wide', '2_within'};
        s(end + 1) = gbd.calc.step(none, say(word{1 + shares, 1 + (distance < 0)}, ...
            gbd.calc.shared.short(abs(distance), in.margin_pct), in.margin_pct));
    end
    if shares
        s(end + 1) = gbd.calc.step(none, say('2_push', in.prop_pct, in.gear_pct));
        s(end + 1) = gbd.calc.step(none, say('2_share', share{:}));
    end
end
if has('stop_peak')
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text', in.tstop_s));
    s(end + 1) = gbd.calc.step(none, say('3_grow'), '«T_{stop}»/«T_{qs}»', 'stop_daf');
    s(end + 1) = gbd.calc.step(none, say('3_yield'), ...
        '«R_{e}»/sqrt(3) * π («d_{o}»^4 - «d_{i}»^4)/(16000 «d_{o}»)', 'yield');
end
if has('step_ratio')
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text', in.kstep, in.tramp_s));
    s(end + 1) = gbd.calc.step(none, say('4_ratio', short('step_ratio'), in.Kover));
end
second = ~strcmp(char(in.compare), 'none');
if second && has('sim_stop')
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text', short('sim_stop'), short('stop_peak')));
    if has('gap_stop')
        s(end + 1) = gbd.calc.step(none, say('5_gap', in.backlash_mm, short('gap_stop')));
    end
end

state = @(id) char([out.checks(strcmp({out.checks.id}, id)).state]);
if ~isfinite(out.headline.value)
    t = say('lead_none');
elseif shares && strcmp(state('vibration'), 'finding')
    word = {'lead_shaken', 'lead_unsure'};
    t = say(word{1 + any(strcmp(out.unsure, 'vibration'))}, share{:});
elseif strcmp(state('resonance'), 'finding')
    t = say('lead_near');
elseif strcmp(state('stop_torque'), 'finding') || strcmp(state('stop_backlash'), 'finding')
    t = say('lead_stop');
elseif strcmp(state('step_factor'), 'finding')
    t = say('lead_step');
elseif shares
    t = say('lead_calm', share{:});
else
    t = say('lead_good', gbd.calc.shared.short(out.headline.value, in.margin_pct), in.margin_pct);
end
unused = {};
if ~second
    unused = {'backlash_mm'};
end
Y = gbd.calc.tell('storytorsion', t, s, {'vibration', 'vibration'; 'resonance', 'resonance'; 'stop_torque', 'stop'; 'step_factor', 'step'
    'simscape_difference', 'second'; 'stop_backlash', 'gap'}, unused);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storytorsion_' key], varargin{:});
end
