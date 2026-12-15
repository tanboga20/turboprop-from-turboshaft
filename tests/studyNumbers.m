function E = studyNumbers(res, ids)
%STUDYNUMBERS The numbers of a run as trace entries that traceFixture writes.
%   E = studyNumbers(res) takes the result res of gbd.run and returns its trace entries
%   with every text left out: titles, formula, references, notes and the sources of the
%   input rows are '' (the names, units and checks stay), followed by two entries of its
%   own: run.params, one input row per parameter of res.params (name the id, value the
%   value, a choice as its text), and run.result, the output m_total, the mass of the
%   selected design. Written with traceFixture('write'), two runs give the same bytes
%   only when every number of them is the same double.
%   E = studyNumbers(res, ids) takes the parameters ids only, in that order: the
%   parameters a fixture written before a change holds (FlatRatingParamsTest).
%
%   Shared helper of the tests (not a test itself).

if nargin < 2
    ids = fieldnames(res.params)';
end
texts = {'title_tr', 'title_en', 'formula_tex', 'reference_tr', 'reference_en', 'note_tr', 'note_en'};
E = rmfield(res.trace, {'guide_tr', 'guide_en'});
for k = 1:numel(E)
    for f = texts
        E(k).(f{1}) = '';
    end
    E(k).inputs.source = repmat({''}, height(E(k).inputs), 1);
end
rows = cell(numel(ids), 4);
for k = 1:numel(ids)
    rows(k, :) = {ids{k}, res.params.(ids{k}), '', ''};
end
E(end + 1) = own('run.params', gbd.trace.inTable(rows), gbd.trace.outTable(cell(0, 3)));
E(end + 1) = own('run.result', gbd.trace.inTable(cell(0, 4)), ...
    gbd.trace.outTable({'m_total', res.R.best.mass.total, 'kg'}));
end

function e = own(id, inputs, outputs)
% An entry of the helper's own, without texts and checks.
e = struct('id', id, 'title_tr', '', 'title_en', '', 'formula_tex', '', 'inputs', inputs, ...
    'outputs', outputs, 'reference_tr', '', 'reference_en', '', 'checks', gbd.trace.noChecks(), ...
    'note_tr', '', 'note_en', '');
end
