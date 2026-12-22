function s = valueText(v, value, lang)
%VALUETEXT A value a variable of the sensitivity tool was given, as a reader sees it.
%   s = gbd.sens.valueText(v, value, lang) for a variable v (gbd.sens.variables): a number
%   with its unit in the format of lang ('tr' or 'en'), values changed together joined by
%   ' / ', a choice by its name without the part in parentheses.

if strcmp(v.kind, 'choice')
    s = regexprep(gbd.ui.choiceName(v.id, value, lang), ' \(.*$', '');
    return
end
s = strjoin(arrayfun(@(x) gbd.ui.fmt(x, lang), value, 'UniformOutput', false), ' / ');
if ~any(strcmp(v.unit, {'', '–'}))
    s = [s ' ' v.unit];
end
end
