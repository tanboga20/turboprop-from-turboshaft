function s = libraryReason(F, lang, form)
%LIBRARYREASON In words why a propeller of the library does or does not fit.
%   s = gbd.ui.libraryReason(F, lang, form) for one row F of gbd.lib.propellerFit: form 'short'
%   for a line of the list, 'long' for the sentence under it.
code = char(F.code);
if isempty(code)
    code = char(F.state);                           % 'fits' or 'open'
end
s = gbd.ui.str(['library_' form '_' code], lang);
if ~isnan(F.asked)
    f = @(x) gbd.ui.fmt(round(x), lang);
    more = gbd.ui.withUnit(gbd.ui.fmt(100 * (F.asked / F.allowed - 1), lang, 'Significant', 2, 'Round', 'up'), '%', lang);
    if strcmp(code, 'torque') && strcmp(form, 'short')
        s = sprintf(s, more);
    elseif strcmp(code, 'torque')
        s = sprintf(s, f(F.allowed), f(F.asked), more);
    else
        s = sprintf(s, f(F.allowed), f(F.asked));
    end
end
end
