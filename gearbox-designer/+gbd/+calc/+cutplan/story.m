function Y = story(~, out)
%STORY What the cutting plan does, step by step, for its report.
%   Y = gbd.calc.cutplan.story(in, out) for the inputs in and their result out
%   (gbd.calc.cutplan.compute), with the fields of gbd.calc.tell. The texts:
%   data/strings/storycutplan.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
value = @(id) out.rows(strcmp(ids, id)).value;
s = gbd.calc.step();
fit = out.checks(strcmp({out.checks.id}, 'fit'));
if ~strcmp(fit.state, 'not_evaluated')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text', fit.limit, fit.value));
end
if has('bars')
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text', value('pieces'), value('bars')));
    s(end + 1) = gbd.calc.step(none, say('2_least', value('lower')));
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), '«f_{k}» + «f_{u}» + «f_{r}»', 'scrap');
    if value('bars') == value('lower')
        t = say('lead_proven', value('pieces'), value('bars'));
    else
        t = say('lead_open', value('pieces'), value('bars'), value('lower'));
    end
elseif strcmp(fit.state, 'finding')
    t = say('lead_long');
else
    t = say('lead_none');
end
Y = gbd.calc.tell('storycutplan', t, s, {'fit', 'fit'; 'minimum', 'minimum'}, {});
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storycutplan_' key], varargin{:});
end
