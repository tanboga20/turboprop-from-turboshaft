function T = texts(lang)
%TEXTS The fixed words of the manual itself in a language.
%   T = gbman.texts(lang) is a struct with a field per row of manual/texts.csv
%   ('id;tr;en'): the titles of the parts, the headings of the chapter of a tool and the
%   words of the tables and boxes; lang 'tr' or 'en'. The words of the app come from its
%   own dictionary (gbd.ui.str).

R = gbd.lib.readLibrary(fullfile(manualFolder(), 'texts.csv'), {});
T = cell2struct(cellstr(R.(lang)), cellstr(R.id), 1);
end
