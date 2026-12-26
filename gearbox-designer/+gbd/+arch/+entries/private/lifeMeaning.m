function c = lifeMeaning(V, life, lang)
%LIFEMEANING What the life of the gears of a stage means for its verdict, as its guide says it.
%   c = lifeMeaning(V, life, lang) is a cell row of texts in lang ('tr' or 'en') for a stage
%   entry whose rows V holds (gbd.trace.guideValues, with the rows of lifeRows) and whose
%   gears have the life factors life (gbd.arch.stage.gearLife): the load the gears are rated
%   with and that the verdict reads this rating; over a mission also the smallest safety
%   factor of the flank and of the root beside the value it would have with the full load
%   for the whole life (its row with the ending ',full'), and, when a value of the full load
%   lies below its limit, that the stage is not enough for such a life.

n = @(x) gbd.ui.fmt(x, lang);
if ~strcmp(life.basis, 'mission')
    c = {gbd.ui.str('gearlife_full', lang)};
    return
end
c = {sprintf(gbd.ui.str('gearlife_mission', lang), n(life.hours))};
short = {};
for p = {'S_H', 'pair_flank', 'S_H,min'; 'S_F', 'pair_root', 'S_F,min'}.'
    names = keys(V);
    names = erase(names(startsWith(names, p{1}) & endsWith(names, ',full')), ',full');
    if isempty(names)
        continue
    end
    x = cellfun(@(name) V(name).x, names);
    full = cellfun(@(name) V([name ',full']).x, names);
    [~, k] = min(x);
    c{end + 1} = sprintf(gbd.ui.str(['gearlife_' p{2}], lang), names{k}, n(x(k)), n(full(k))); %#ok<AGROW>
    [low, k] = min(full);
    limit = V(p{3}).x;
    if low < limit
        value = n(low);
        if strcmp(value, n(limit))                           % a miss never reads as the limit
            value = gbd.ui.fmt(low, lang, 'Round', 'down');
        end
        short{end + 1} = sprintf(gbd.ui.str('gearlife_not_enough', lang), names{k}, value, n(limit)); %#ok<AGROW>
    end
end
if ~isempty(short)
    c{end + 1} = strjoin(short, ' ');
end
end
