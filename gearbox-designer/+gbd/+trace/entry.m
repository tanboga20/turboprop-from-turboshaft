function e = entry(id, tr, en, tex, inputs, outputs, ref_tr, ref_en, checks, note_tr, note_en, guide_tr, guide_en)
%ENTRY A calculation trace entry in the form gbd.trace.Recorder takes.
%   e = gbd.trace.entry(id, title_tr, title_en, formula_tex, inputs, outputs, ...
%       reference_tr, reference_en, checks, note_tr, note_en)
%   e = gbd.trace.entry(..., note_tr, note_en, guide_tr, guide_en)
%
%   Puts the parts of one step of the trace into the struct of a Recorder entry, in the
%   order of its fields: id, titles, formula (LaTeX), the inputs table
%   (gbd.trace.inTable), the outputs table (gbd.trace.outTable), the references, the
%   checks (gbd.trace.check, or gbd.trace.noChecks for none), the notes ('' for none)
%   and the guide of the step in each language (gbd.trace.guide; the empty guide when
%   left out). Recorder.add validates the entry.

if nargin < 13
    [guide_tr, guide_en] = deal(gbd.trace.guide());
end
e = struct('id', id, 'title_tr', tr, 'title_en', en, 'formula_tex', tex, 'inputs', inputs, ...
    'outputs', outputs, 'reference_tr', ref_tr, 'reference_en', ref_en, 'checks', checks, ...
    'note_tr', note_tr, 'note_en', note_en, 'guide_tr', guide_tr, 'guide_en', guide_en);
end
