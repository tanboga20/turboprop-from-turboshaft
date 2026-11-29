function T = texts(lang)
%TEXTS Fixed texts of the report outputs in lang ('tr' or 'en'), one field per id.
%   T = texts(lang) holds every text of the dictionary data/strings.csv (gbd.ui.str),
%   which the report outputs share with the app. Used by gbd.report.writeHtml and
%   gbd.report.entryHtml (html_*, note_study_fixed, ui_step* of the inputs section, and
%   label_*, prefix_*, srcnote_*, src_* to translate the Turkish source texts of
%   gbd.arch.m1.run and of the parameter values in English), gbd.report.figures (fig_*,
%   part_* by mass output name, group_* by trace entry id with '.' as '_') and
%   gbd.report.writeScript (script_*). Some texts are sprintf formats. gbd:report:lang
%   for another language.

T = gbd.ui.str(checkLang(lang));
end
