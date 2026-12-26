function [tr, en] = chosenText(why)
%CHOSENTEXT Why a chosen design is not valid with these inputs, in Turkish and English.
%   [tr, en] = gbd.arch.select.chosenText(why)
%
%   why is what stops the design: {cause, reading} of gbd.arch.select.chosenDesign, a cause
%   of gbd.arch.select.causes with its reading (gbd.arch.select.reading), {'layout'}, which
%   has none, or {'teeth'}, tooth counts that break a rule of the search. Whole sentences
%   (the rows goal_stop_* of data/strings/goal.csv), the check with its value and its
%   limit, each rounded away from the other, in the number format of each language.

tr = textIn(why, 'tr');
en = textIn(why, 'en');
end

function s = textIn(why, lang)
if any(strcmp(why{1}, {'teeth', 'layout'}))
    s = gbd.ui.str(['goal_stop_' why{1}], lang);
    return
end
place = regexp(why{1}, '^stage(\d?)_', 'tokens', 'once');
r = why{2};
if ~isempty(place) && ~isempty(place{1})
    where = gbd.arch.entries.stageName(place{1}, lang);
elseif ~isempty(place)
    where = gbd.ui.str('goal_stop_stage', lang);
elseif ~isempty(r.shaft)
    where = gbd.ui.str(['goal_stop_' r.shaft], lang);
else
    where = '';
end
away = {'down', 'up'};
row = 'goal_stop_least';
if strcmp(r.op, '<=')
    [away, row] = deal({'up', 'down'}, 'goal_stop_most');
end
unit = '';
if ~strcmp(r.unit, '–')
    unit = [' ' r.unit];
end
s = sprintf(gbd.ui.str(row, lang), r.name, [gbd.ui.fmt(r.value, lang, 'Round', away{1}) unit], ...
    [gbd.ui.fmt(r.limit, lang, 'Round', away{2}) unit]);
if ~isempty(where)
    s = [s ' ' sprintf(gbd.ui.str('goal_stop_where', lang), where)];
end
end
