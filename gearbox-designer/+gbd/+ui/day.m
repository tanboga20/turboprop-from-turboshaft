function s = day(t, lang)
%DAY A day and time as a sentence shows it.
%   s = gbd.ui.day(t, lang) for a datenum t: '24.12.2026 14:05' in Turkish (lang 'tr'), '24 Dec 2026
%   14:05' in English, whatever the language of the computer.

[format, locale] = deal('d MMM yyyy HH:mm', 'en_GB');
if strcmp(lang, 'tr')
    [format, locale] = deal('dd.MM.yyyy HH:mm', 'tr_TR');
end
s = char(datetime(t, 'ConvertFrom', 'datenum'), format, locale);
end
