function s = upperFirst(s, lang)
%UPPERFIRST A text with its first letter in capitals, the Turkish way in Turkish.
%   s = gbd.ui.upperFirst(s, lang)
%
%   lang 'tr' writes the capital of i as İ and of ı as I (iç kavrama → İç kavrama); any
%   other language, and any other letter, take MATLAB's upper. An empty text stays
%   empty. The guide builders capitalise with it a text an architecture gives
%   (gbd.arch.entries.teethFunnel, gbd.arch.entries.select).

if isempty(s)
    return
end
c = s(1);
if strcmp(lang, 'tr') && c == 'i'
    c = 'İ';
elseif strcmp(lang, 'tr') && c == 'ı'
    c = 'I';
else
    c = upper(c);
end
s = [c s(2:end)];
end
