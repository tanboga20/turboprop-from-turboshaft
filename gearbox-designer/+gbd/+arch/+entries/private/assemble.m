function e = assemble(id, txt, inputs, outputs, checks, guide_tr, guide_en)
%ASSEMBLE A trace entry from the texts an architecture gives and the tables built here.
%   e = assemble(id, txt, inputs, outputs, checks, guide_tr, guide_en): gbd.trace.entry
%   with the fields title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr
%   and note_en of txt, the input rows (nx4 cell: name, value, unit, source), the output
%   rows (nx3 cell: name, value, unit), the checks (gbd.trace.check) and the guide of the
%   step in each language (gbd.trace.guide; guideOf).

e = gbd.trace.entry(id, txt.title_tr, txt.title_en, txt.formula_tex, gbd.trace.inTable(inputs), ...
    gbd.trace.outTable(outputs), txt.reference_tr, txt.reference_en, checks, txt.note_tr, txt.note_en, ...
    guide_tr, guide_en);
end
