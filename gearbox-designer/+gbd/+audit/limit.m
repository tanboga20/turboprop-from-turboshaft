function v = limit(id, state)
%LIMIT The limit of a condition in one state: the one place all limits of the app come from.
%   v = gbd.audit.limit(id, state) is the number in the column limit of data/audit/criteria.csv, in the
%   unit of its row. id is a condition of the full check or, with the group 'factor', a limit that
%   stands inside other conditions, as the casting factor. state says for which loads and gaps it is asked:
%     'N'   normal: the highest steady power for the whole life, usual gaps
%     'W'   worst combination: the same power, tolerances, gaps and temperatures at their worst
%     'L'   limit loads and malfunctions
%     'U'   ultimate load
%   v = gbd.audit.limit(id) is that of a row without a state, or of the only state id has.
%   A limit the user may enter is the start value of its input here: ask the input for the value of a
%   design. The table is read once, so a loop may ask for a limit; a search takes it into its inputs.
%   An unknown id or state, or a condition without a number of its own, is an error.

persistent kept
if isempty(kept)
    kept = readLimits();
end
if nargin < 2
    state = 'only';
end
if ~isfield(kept, id) || ~isfield(kept.(id), state)
    error('gbd:audit:limit', 'data/audit/criteria.csv has no limit %s in the state %s.', char(id), char(state));
end
v = kept.(id).(state);
end

function kept = readLimits()
% A struct by id of structs by state. The field 'only' stands for the row of an id that has one row.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'audit', 'criteria.csv');
T = gbd.lib.readLibrary(file, {'limit', 'blocking', 'own'});
T = T(~isnan(T.limit), :);
ids = cellstr(T.id);
states = cellstr(fillmissing(T.state, 'constant', ""));
kept = struct();
for k = 1:numel(ids)
    if ~isempty(states{k})
        kept.(ids{k}).(states{k}) = T.limit(k);
    end
    if nnz(strcmp(ids, ids{k})) == 1
        kept.(ids{k}).only = T.limit(k);
    end
end
end
