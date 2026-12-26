function res = stubResult()
%STUBRESULT A small design result in the form of gbd.run, from the study's pinned trace.
%   res = stubResult() is a struct with the fields of a gbd.run result that the tool
%   pages read: ok true, message and message_en '', params the study's inputs
%   (gbd.lib.studyCase), arch 'M1' and trace the trace entries of the T700 study pinned
%   in tests/fixtures/m1_study_trace.json (traceFixture), each in the form of a
%   gbd.trace.Recorder entry: its inputs and outputs tables with a cell value column, its
%   checks a struct array. No run is made, so a test that takes values from a design
%   needs no minute of computing.
%
%   Shared helper of the tests (not a test itself).

file = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'm1_study_trace.json');
F = traceFixture('read', file);
trace = arrayfun(@(k) recorderEntry(F(k), k), (1:numel(F))');
res = struct('ok', true, 'message', '', 'message_en', '', 'params', gbd.lib.studyCase(), ...
    'arch', 'M1', 'trace', trace);
end

function e = recorderEntry(f, k)
% Entry k of the fixture in the form of a Recorder entry, titled by its number (the
% fixture holds no text).
inputs = rowsOf(f.inputs, {'name', 'value', 'unit', 'source'});
outputs = rowsOf(f.outputs, {'name', 'value', 'unit'});
e = gbd.trace.entry(f.id, sprintf('Hesap adımı %d', k), sprintf('Calculation step %d', k), ...
    f.formula_tex, gbd.trace.inTable(inputs), gbd.trace.outTable(outputs), ...
    f.reference_tr, f.reference_en, f.checks, f.note_tr, f.note_en);
end

function rows = rowsOf(list, names)
% The rows of a JSON table (a struct array, or a cell of structs when the values differ
% in shape) as a cell, one row per element, the columns names.
if iscell(list)
    list = list(:);
else
    list = num2cell(list(:));
end
rows = cell(numel(list), numel(names));
for k = 1:numel(list)
    for c = 1:numel(names)
        rows{k, c} = list{k}.(names{c});
    end
end
end
