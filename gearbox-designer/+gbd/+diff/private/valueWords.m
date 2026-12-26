function t = valueWords(x, v)
%VALUEWORDS A value of an input as the user entered it: with its unit, or the name of the choice.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

if strcmp(x.type, 'choice')
    t = {gbd.ui.choiceName(x.id, char(v), 'tr'), gbd.ui.choiceName(x.id, char(v), 'en')};
    if ~strcmp(x.id, 'engine_id')           % an engine keeps its name
        t = lowerFirst(t);
    end
    return
end
if ~isscalar(v)
    t = rowText(v);
    return
end
t = {gbd.ui.fmt(v, 'tr'), gbd.ui.fmt(v, 'en')};
if strcmp(x.unit, '%')
    t = sign_(t);
else
    t = strcat(t, unitOf(x.unit));
end
end
