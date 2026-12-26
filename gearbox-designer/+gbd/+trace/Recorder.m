classdef Recorder < handle
    %RECORDER  Holds the calculation trace (hesap izi): an ordered list of entries.
    %   Each entry is a plain struct with fields
    %     id, title_tr, title_en, formula_tex (LaTeX, may be empty), inputs, outputs,
    %     reference_tr, reference_en, checks.
    %   inputs  : table with variables name, value, unit, source.
    %   outputs : table with variables name, value, unit.
    %   The value column is a cell column so numbers and text both fit.
    %   reference_tr, reference_en : the reference of the method in Turkish and in
    %     English, each naming its documents (belge + konu); both required.
    %   checks  : struct array (fields quantity, value, op, limit, pass), built with
    %     gbd.trace.check (op '>=', '<=', '==', '<' or '>'); may be empty.
    %   note_tr, note_en : optional text in Turkish and English (stored as '' when left
    %     out): what the formula and the tables do not say, such as the definition of a
    %     symbol the calculation does not return, with its file and line.
    %   guide_tr, guide_en : the guide of the step in Turkish and English, each a
    %     gbd.trace.guide (purpose, method, design, meaning, next, assumptions; cell rows
    %     of text); the empty guide when left out.
    %   add(rec, e) validates and appends (errors gbd:trace:field, gbd:trace:duplicate).
    properties (Access = private)
        list = struct('id', {}, 'title_tr', {}, 'title_en', {}, 'formula_tex', {}, ...
            'inputs', {}, 'outputs', {}, 'reference_tr', {}, 'reference_en', {}, 'checks', {}, ...
            'note_tr', {}, 'note_en', {}, 'guide_tr', {}, 'guide_en', {})
    end
    methods
        function add(obj, e)
            e = withNotes(e);
            validate(e);
            if any(strcmp(e.id, {obj.list.id}))
                error('gbd:trace:duplicate', 'Trace entry id "%s" already exists.', e.id);
            end
            obj.list(end+1, 1) = orderfields(e, obj.list);
        end
        function E = entries(obj)
            E = obj.list;
        end
        function c = ids(obj)
            c = {obj.list.id}';
        end
    end
end

function validate(e)
req = {'id','title_tr','title_en','formula_tex','inputs','outputs','reference_tr','reference_en','checks'};
if ~isstruct(e) || ~isscalar(e)
    error('gbd:trace:field', 'Trace entry must be a scalar struct.');
end
for f = req
    if ~isfield(e, f{1})
        error('gbd:trace:field', 'Trace entry is missing field "%s".', f{1});
    end
end
for f = {'id','title_tr','title_en','reference_tr','reference_en'}
    if ~isText(e.(f{1})) || isempty(strtrim(char(e.(f{1}))))
        error('gbd:trace:field', 'Trace field "%s" must be non-empty text.', f{1});
    end
end
for f = {'formula_tex', 'note_tr', 'note_en'}
    if ~isText(e.(f{1}))
        error('gbd:trace:field', 'Trace field "%s" must be text.', f{1});
    end
end
for f = {'guide_tr', 'guide_en'}
    if ~isGuide(e.(f{1}))
        error('gbd:trace:field', ['Trace field "%s" must be a guide (gbd.trace.guide): the six ' ...
            'parts, each a cell row of texts.'], f{1});
    end
end
chkTable(e.inputs, {'name','value','unit','source'}, 'inputs');
chkTable(e.outputs, {'name','value','unit'}, 'outputs');
if ~isstruct(e.checks)
    error('gbd:trace:field', 'Trace field "checks" must be a struct array.');
end
cf = {'quantity','value','op','limit','pass'};
for f = cf
    if ~isfield(e.checks, f{1})
        error('gbd:trace:field', 'Trace field "checks" lacks subfield "%s".', f{1});
    end
end
for k = 1:numel(e.checks)
    if ~(isText(e.checks(k).op) && ismember(char(e.checks(k).op), {'>=', '<=', '==', '<', '>'}))
        error('gbd:trace:field', ['Trace field "checks.op" must be ''>='', ''<='', ''=='', ''<'' ' ...
            'or ''>'' (element %d).'], k);
    end
end
end

function e = withNotes(e)
% The optional notes and guides: an entry without note_tr or note_en gets '' for it,
% one without guide_tr or guide_en the empty guide.
if isstruct(e) && isscalar(e)
    for f = {'note_tr', 'note_en'}
        if ~isfield(e, f{1})
            e.(f{1}) = '';
        end
    end
    for f = {'guide_tr', 'guide_en'}
        if ~isfield(e, f{1})
            e.(f{1}) = gbd.trace.guide();
        end
    end
end
end

function tf = isGuide(g)
% A guide: a scalar struct with the six parts in their order, each a cell row of texts.
parts = {'purpose', 'method', 'design', 'meaning', 'next', 'assumptions'};
tf = isstruct(g) && isscalar(g) && isequal(fieldnames(g)', parts) && ...
    all(cellfun(@(p) iscell(g.(p)) && (isrow(g.(p)) || isempty(g.(p))) && ...
    all(cellfun(@(x) ischar(x) && (isrow(x) || isempty(x)), g.(p))), parts));
end

function chkTable(t, names, label)
if ~istable(t) || ~isequal(t.Properties.VariableNames, names)
    error('gbd:trace:field', 'Trace field "%s" must be a table with variables %s.', ...
        label, strjoin(names, ', '));
end
end

function tf = isText(x)
tf = ischar(x) || (isstring(x) && isscalar(x));
end
