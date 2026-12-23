function txt = texts(title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr, note_en, guide)
%TEXTS The texts of a trace entry as the builders of gbd.arch.entries take them.
%   txt = gbd.arch.entries.texts(title_tr, title_en, formula_tex, reference_tr, ...
%       reference_en, note_tr, note_en)
%   txt = gbd.arch.entries.texts(..., note_tr, note_en, guide)
%
%   txt is a struct with these fields: the titles, the formula (LaTeX), the references
%   and the notes of the entry in Turkish and English, which the architecture words
%   (gbd.arch.m1.run, gbd.arch.m4.run) and the builders put beside the tables and checks
%   they build, and guide, what the architecture adds to the guide the builder writes
%   (gbd.trace.guide; a struct, struct() for nothing). Its fields, each optional:
%     purpose_tr, purpose_en          sentences after the builder's purpose
%     method_tr, method_en            items before the builder's method: the relations
%                                     of the architecture's own rows (its moments, spans,
%                                     part masses)
%     design                          relations before the builder's (the items of
%                                     gbd.trace.guideCalc), computed from the entry's rows
%     meaning_tr, meaning_en          items after the builder's meaning
%     next_tr, next_en                items after the builder's next step
%     assumptions_tr, assumptions_en  items after the builder's assumptions
%   and the data some builders read: shafts and rims of gbd.arch.entries.shafts (the loads
%   of each shaft; the rims of the gears on the shafts, gbd.arch.layout.gearFit), spans of
%   gbd.arch.entries.critical (the span and the disc of each shaft), hunt and ranked of
%   gbd.arch.entries.select (the meshes whose hunting teeth the architecture names, each a
%   rule or a preference, and whether an automatic run ranks the selected design). A text
%   field is a text or a cell of texts (items). A builder's own items cannot be replaced,
%   only added to; what a builder cannot derive from its rows comes from these fields
%   (gbd.arch.catalog states the contract).

if nargin < 8
    guide = struct();
end
txt = struct('title_tr', title_tr, 'title_en', title_en, 'formula_tex', formula_tex, ...
    'reference_tr', reference_tr, 'reference_en', reference_en, 'note_tr', note_tr, ...
    'note_en', note_en, 'guide', guide);
end
