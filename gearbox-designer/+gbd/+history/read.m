function [H, state] = read(file, n)
%READ The run history in a file.
%   [H, state] = gbd.history.read(file, n) is the history in file (a MAT file of the
%   window's history), its first n entries (the newest), without results, each with its
%   digest and its time where the file holds them (one of an earlier version does not); an empty
%   history (gbd.history.empty) when there is no file or it cannot be read. An entry
%   that is not one, or whose summary holds a field of another type than the window
%   writes, is left out, and so is one that makes no row of the table in both languages
%   (gbd.history.rows), so no file keeps the window from opening. state says which:
%     'read'      the file was read, entries left out or not
%     'missing'   there is no file (or file is '')
%     'failed'    a file that does not load or holds no history
%   so that a failed read is never taken for an empty history.

H = gbd.history.empty();
state = 'missing';
if isempty(file) || ~isfile(file)
    return
end
state = 'failed';
try
    S = load(file, 'history');
    h = S.history;
    if ~isstruct(h) || ~all(isfield(h, {'no', 'time', 'inputs', 'summary'}))
        return
    end
    for e = reshape(h, 1, [])
        if isnumeric(e.no) && isscalar(e.no) && isreal(e.no) && isnumeric(e.time) ...
                && isscalar(e.time) && isreal(e.time) && isstruct(e.inputs) && isscalar(e.inputs) ...
                && all(isfield(e.inputs, {'values', 'sources'})) && isstruct(e.inputs.values) ...
                && isscalar(e.inputs.values) && isstruct(e.inputs.sources) ...
                && isscalar(e.inputs.sources) && isSummary(e.summary)
            id = '';                        % a file written before entries had ids
            if isfield(e, 'id') && ischar(e.id) && (isempty(e.id) || isrow(e.id))
                id = e.id;
            end
            [digest, seconds] = deal([], NaN);
            if isfield(e, 'digest') && isDigest(e.digest)
                digest = e.digest;
            end
            if isfield(e, 'seconds') && isnumeric(e.seconds) && isscalar(e.seconds) && isreal(e.seconds)
                seconds = double(e.seconds);
            end
            entry = struct('no', double(e.no), 'time', double(e.time), 'id', id, 'inputs', e.inputs, ...
                'summary', gbd.history.summaryWith(e.summary), 'digest', {digest}, 'seconds', seconds, 'result', []);
            if rendersInBoth(entry)
                H(end + 1) = entry; %#ok<AGROW>
            end
        end
    end
    H = H(1:min(end, n));
    state = 'read';
catch
    H = gbd.history.empty();
    state = 'failed';
end
end

function tf = isSummary(s)
% A run summary whose fields have the types the window writes: text rows, ok a logical
% (or a number that is not NaN), N and mass real numbers, not logical, NaN for none
% (fields it lacks take their defaults); N may also be the planet counts of several
% stages as a text row, '3 + 5'. Anything else, a struct array or a text N of another
% form among them, is false, never an error.
tf = isstruct(s) && isscalar(s);
for f = {'arch', 'mode', 'teeth', 'message_tr', 'message_en'}
    tf = tf && (~isfield(s, f{1}) || (ischar(s.(f{1})) && (isempty(s.(f{1})) || isrow(s.(f{1})))));
end
if tf && isfield(s, 'ok')
    tf = isscalar(s.ok) && (islogical(s.ok) || (isnumeric(s.ok) && isreal(s.ok) && ~isnan(s.ok)));
end
for f = {'N', 'mass'}
    counts = tf && strcmp(f{1}, 'N') && isfield(s, 'N') && ischar(s.N) && isrow(s.N) ...
        && ~isempty(regexp(s.N, '^\d+( \+ \d+)+$', 'once'));
    tf = tf && (~isfield(s, f{1}) || counts || (isnumeric(s.(f{1})) && isscalar(s.(f{1})) ...
        && isreal(s.(f{1})) && ~isinf(s.(f{1}))));
end
end

function tf = isDigest(g)
% A digest of a run in the form this version writes (gbd.diff.digest).
tf = isstruct(g) && isscalar(g) && all(isfield(g, {'version', 'ok', 'arch', 'params', 'sources', 'steps', 'rows', ...
    'checks', 'candidates', 'design', 'masses', 'band', 'eta'})) && isequal(g.version, 1);
end

function tf = rendersInBoth(e)
% The history entry e makes a row of the table in both languages (gbd.history.rows),
% so an entry kept never stops the window from opening.
try
    gbd.history.rows(e, 'tr');
    gbd.history.rows(e, 'en');
    tf = true;
catch
    tf = false;
end
end
