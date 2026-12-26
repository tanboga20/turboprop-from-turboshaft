function lang = checkLang(lang)
%CHECKLANG The language of an interface text: 'tr' or 'en', returned as char.
%   lang = checkLang(lang) raises gbd:ui:lang for anything else. Shared by the
%   functions of gbd.ui.

if ~((ischar(lang) && isrow(lang)) || (isstring(lang) && isscalar(lang))) ...
        || ~any(strcmp(char(lang), {'tr', 'en'}))
    error('gbd:ui:lang', 'lang must be ''tr'' or ''en''.');
end
lang = char(lang);
end
