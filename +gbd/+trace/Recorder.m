classdef Recorder < handle
    %RECORDER  Holds the calculation trace (hesap izi): an ordered list of entries.
    %   Each entry is a plain struct with fields
    %     id, title_tr, title_en, formula_tex (LaTeX, may be empty), inputs, outputs,
    %     reference, checks.
    %   inputs  : table with variables name, value, unit, source.
    %   outputs : table with variables name, value, unit.
    %   The value column is a cell column so numbers and text both fit.
    %   checks  : struct array (fields quantity, value, op, limit, pass), built with
    %     gbd.trace.check; may be empty.
    %   add(rec, e) validates and appends (errors gbd:trace:field, gbd:trace:duplicate).
    properties (Access = private)
        list = struct('id', {}, 'title_tr', {}, 'title_en', {}, 'formula_tex', {}, ...
            'inputs', {}, 'outputs', {}, 'reference', {}, 'checks', {})
    end
    methods
        function add(obj, e)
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
req = {'id','title_tr','title_en','formula_tex','inputs','outputs','reference','checks'};
if ~isstruct(e) || ~isscalar(e)
    error('gbd:trace:field', 'Trace entry must be a scalar struct.');
end
for f = req
    if ~isfield(e, f{1})
        error('gbd:trace:field', 'Trace entry is missing field "%s".', f{1});
    end
end
for f = {'id','title_tr','title_en','reference'}
    if ~isText(e.(f{1})) || isempty(strtrim(char(e.(f{1}))))
        error('gbd:trace:field', 'Trace field "%s" must be non-empty text.', f{1});
    end
end
if ~isText(e.formula_tex)
    error('gbd:trace:field', 'Trace field "formula_tex" must be text.');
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
    if ~(isText(e.checks(k).op) && ismember(char(e.checks(k).op), {'>=','<=','=='}))
        error('gbd:trace:field', 'Trace field "checks.op" must be ''>='', ''<='' or ''=='' (element %d).', k);
    end
end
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
