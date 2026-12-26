function E = withoutTexts(E)
%WITHOUTTEXTS Trace entries with every text left out: their numbers, names and checks.
%   E = withoutTexts(E) takes trace entries E (gbd.trace.Recorder entries) and returns
%   them with their titles, formulas, references, notes and the sources of their input
%   rows '' and without their guides. The ids, the names, values and units of the rows and
%   the checks stay. Written with traceFixture('write'), two traces give the same bytes
%   only when every number of them is the same double, whatever their texts say: the
%   fixtures of the study and of M4 hold such entries, so that a text may be rewritten.
%
%   Shared helper of the tests (not a test itself).

E = rmfield(E, intersect({'guide_tr', 'guide_en'}, fieldnames(E)));
texts = {'title_tr', 'title_en', 'formula_tex', 'reference_tr', 'reference_en', 'note_tr', 'note_en'};
for k = 1:numel(E)
    for f = texts
        E(k).(f{1}) = '';
    end
    E(k).inputs.source = repmat({''}, height(E(k).inputs), 1);
end
end
