function res = run(src)
%RUN Top-level run of the preliminary design: parameters in, M1 design and trace out.
%   res = gbd.run(src)
%
%   src is either a gbd.params.Registry (the UI path; conflicts, completeness of steps
%   1-3 and the revision come from it, and it is not modified) or a struct holding
%   parameter values under their ids (the script path; a registry is built from
%   gbd.params.definitions(), every non-derived field is set with the source 'betik',
%   derived fields are ignored as they are recomputed, and the revision is that
%   registry's).
%
%   res is a struct with the fields
%     ok          true when the design ran and every check passed
%     message     Turkish text of why it did not run or did not pass; '' when ok
%     message_en  the same in English
%     params      struct of every parameter value, derived ones included
%     sources     struct of the source of every value of params (Registry.source:
%                 'kullanıcı', 'varsayılan', a library text, 'betik' for a struct src,
%                 'hesap' for a derived value, '' for a blank input); struct() when the
%                 values are not known
%     R           rgb_search output of gbd.arch.m1.run; [] unless ok
%     trace       calculation trace entries (gbd.trace.Recorder entries); the empty
%                 entry array when the run did not reach M1
%     revision    revision of the registry the values came from
%   The run never throws for bad input. It stops with ok = false, in this order, for:
%   a src that is neither a registry nor a struct, unknown fields of a struct, a value
%   a registry refuses, conflicts between parameters, a blank required input of steps
%   1-3, or a failed M1 run (the message of gbd.arch.m1.run).

rec = gbd.trace.Recorder();
res = struct('ok', false, 'message', '', 'message_en', '', 'params', struct(), ...
    'sources', struct(), 'R', [], 'trace', rec.entries(), 'revision', 0);
try
    [reg, tr, en] = toRegistry(src);
    if isempty(reg)
        [res.message, res.message_en] = deal(tr, en);
        return
    end
    res.params = reg.toStruct();
    res.sources = sourcesOf(reg, res.params);
    res.revision = reg.revision();
    [tr, en] = inputProblem(reg);
    if ~isempty(tr)
        [res.message, res.message_en] = deal(tr, en);
        return
    end
    [R, ok, tr, en] = gbd.arch.m1.run(res.params, rec);
    res.trace = rec.entries();
    res.ok = ok;
    res.R = R;
    res.message = tr;
    res.message_en = en;
catch err
    res.ok = false;
    res.R = [];
    res.message = ['Beklenmeyen hata: ' err.message];
    res.message_en = ['Unexpected error: ' err.message];
end
end

function [reg, tr, en] = toRegistry(src)
% The registry behind src, or [] with the messages when src cannot give one.
reg = [];
tr = '';
en = '';
if isa(src, 'gbd.params.Registry')
    reg = src;
    return
elseif ~(isstruct(src) && isscalar(src))
    tr = 'Girdi bir gbd.params.Registry ya da tek elemanlı parametre yapısı olmalı.';
    en = 'The input must be a gbd.params.Registry or a scalar struct of parameter values.';
    return
end
[defs, rules] = gbd.params.definitions();
derived = strcmp({defs.kind}, 'derived');
fields = fieldnames(src)';
unknown = setdiff(fields, {defs.id}, 'stable');
if ~isempty(unknown)
    tr = ['Bilinmeyen parametre alanları: ' strjoin(unknown, ', ') '.'];
    en = ['Unknown parameter fields: ' strjoin(unknown, ', ') '.'];
    return
end
candidate = gbd.params.Registry(defs, rules);
inputIds = {defs(~derived).id};
for k = 1:numel(fields)
    id = fields{k};
    if ~any(strcmp(id, inputIds))
        continue                                    % derived: recomputed
    end
    try
        candidate.set(id, src.(id), 'betik');
    catch err
        tr = ['Geçersiz değer (' id '): ' err.message];
        en = ['Invalid value (' id '): ' err.message];
        return
    end
end
reg = candidate;
end

function S = sourcesOf(reg, params)
% The source of every value of params, under the same field names.
S = struct();
for f = reshape(fieldnames(params), 1, [])
    S.(f{1}) = reg.source(f{1});
end
end

function [tr, en] = inputProblem(reg)
% Messages when the registry has conflicts or a blank required input; '' when the
% inputs are fit for M1.
tr = '';
en = '';
C = reg.conflicts();
if ~isempty(C)
    lines_tr = cell(1, numel(C));
    lines_en = cell(1, numel(C));
    for k = 1:numel(C)
        ids = strjoin([{C(k).id}, reshape(C(k).with, 1, [])], ', ');
        lines_tr{k} = sprintf('- %s: %s', ids, C(k).msg_tr);
        lines_en{k} = sprintf('- %s: %s', ids, C(k).msg_en);
    end
    tr = ['Parametreler çelişiyor, hesap çalışmadı:' newline strjoin(lines_tr, newline)];
    en = ['Parameters conflict, the run did not start:' newline strjoin(lines_en, newline)];
    return
end
defs = gbd.params.definitions();
for k = 1:3
    if reg.stepComplete(k)
        continue
    end
    inStep = defs([defs.step] == k & ~strcmp({defs.kind}, 'derived'));
    blank = {inStep(arrayfun(@(d) isempty(reg.value(d.id)), inStep)).id};
    if isempty(blank)
        tr = sprintf('%d. adım tamamlanmadı: değer aralığı tanımsız.', k);
        en = sprintf('Step %d is not complete: a value range is undefined.', k);
    else
        tr = sprintf('%d. adım tamamlanmadı, boş girdiler: %s.', k, strjoin(blank, ', '));
        en = sprintf('Step %d is not complete, blank inputs: %s.', k, strjoin(blank, ', '));
    end
    return
end
end
