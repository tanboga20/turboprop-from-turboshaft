function Y = story(in, out)
%STORY What the fits calculation does, step by step, for its report.
%   Y = gbd.calc.fits.story(in, out) for the inputs in and their result out
%   (gbd.calc.fits.compute), with the fields of gbd.calc.tell, for a hole and a shaft or
%   for the ring of a rolling bearing. The texts: data/strings/storyfits.csv.

ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
value = @(id) out.rows(strcmp(ids, id)).value;
none = {'', ''};
mode = char(in.fits_mode);
s = gbd.calc.step();
if has('Pmax')
    s(end + 1) = gbd.calc.step(say('1_title'), say(['1_text_' mode]));
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text'), '«ES» - «ei»', 'P20max');
    s(end + 1) = gbd.calc.step(none, say('2_tight'), '«EI» - «es»', 'P20min');
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), ...
        '1000 «D» («\alpha_h» («T_h» - 20) - «\alpha_s» («T_s» - 20))', 'dP');
    s(end + 1) = gbd.calc.step(none, say('3_sum'), '«c_{max,20}» + «\Delta c_T»', 'Pmax');
    s(end + 1) = gbd.calc.step(none, none, '«c_{min,20}» + «\Delta c_T»', 'Pmin');
    s(end + 1) = gbd.calc.step(none, say('3_mean'), '(«c_{max}» + «c_{min}»)/2', 'Pmean');
    kind = gbd.calc.fits.kindOf(value('Pmax'), value('Pmin'));
    number = @(x) gbd.calc.shared.short(abs(x));
    switch kind
        case 'clearance'
            t = say('lead_clearance', number(value('Pmin')), number(value('Pmax')));
        case 'interference'
            t = say('lead_interference', number(value('Pmax')), number(value('Pmin')));
        otherwise
            t = say('lead_transition', number(value('Pmax')), number(value('Pmin')));
    end
    failed = out.checks(strcmp({out.checks.state}, 'finding'));
    if ~isempty(failed)
        t = strcat(t, {' '}, say(['lead_' failed(1).id]));
    end
else
    t = say('lead_none');
end
if strcmp(mode, 'iso')
    unused = {'ring_class', 'ring_load', 'brg_kind', 'PC'};
elseif strcmp(mode, 'inner')
    unused = {'hole_class', 'fit_wanted'};
else
    unused = {'shaft_class', 'fit_wanted'};
end
Y = gbd.calc.tell('storyfits', t, s, {'fit_kind', 'kind'; 'ring_tight', 'tight'; 'ring_play', 'play'}, unused);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyfits_' key], varargin{:});
end
