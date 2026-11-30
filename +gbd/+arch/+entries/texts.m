function txt = texts(title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr, note_en)
%TEXTS The texts of a trace entry as the builders of gbd.arch.entries take them.
%   txt = gbd.arch.entries.texts(title_tr, title_en, formula_tex, reference_tr, ...
%       reference_en, note_tr, note_en)
%
%   txt is a struct with these seven fields: the titles, the formula (LaTeX), the
%   references and the notes of the entry in Turkish and English, which the
%   architecture words (gbd.arch.m1.run, gbd.arch.m4.run) and the builders put beside
%   the tables and checks they build.

txt = struct('title_tr', title_tr, 'title_en', title_en, 'formula_tex', formula_tex, ...
    'reference_tr', reference_tr, 'reference_en', reference_en, 'note_tr', note_tr, 'note_en', note_en);
end
