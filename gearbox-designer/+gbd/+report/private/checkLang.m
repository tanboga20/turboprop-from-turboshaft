function lang = checkLang(lang)
%CHECKLANG The language of a report output: 'tr' or 'en', returned as char.
%   lang = checkLang(lang) raises gbd:report:lang for anything else. Shared by the
%   functions of gbd.report.

if ~((ischar(lang) && isrow(lang)) || (isstring(lang) && isscalar(lang))) ...
        || ~any(strcmp(char(lang), {'tr', 'en'}))
    error('gbd:report:lang', 'lang must be ''tr'' or ''en''.');
end
lang = char(lang);
end
