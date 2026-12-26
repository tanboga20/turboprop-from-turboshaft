function validateSpec(S)
%VALIDATESPEC Checks that a calculator page definition follows the contract.
%   gbd.calc.validateSpec(S) returns quietly when S, the spec() of a calculator package,
%   can be drawn as a standard tool page; otherwise it raises gbd:calc:spec with a
%   message that names the input (or the part) and the field at fault. Every calculator
%   test calls it. It checks:
%     - S has the four fields inputs, panels, coverage and fromDesign;
%     - each input has the fields id, label_tr, label_en, symbol, unit, type, choices,
%       default, lo, hi, section_tr, section_en, source_tr and source_en; its id is a
%       MATLAB name used once; its labels hold no underscore; its symbol is not its id,
%       and not empty but for a choice, which has no symbol (''); its type is 'number', 'choice' or 'table'; the optional
%       field integer, when the inputs have it, is true or false, true only for a number
%       (an input that takes whole numbers only, gbd.calc.shared.checkInputs); the
%       optional fields help_tr and help_en, what the input is (gbd.calc.helpText), are
%       texts, both or neither;
%     - a choice has a value list whose every value has its dictionary row
%       choice_<id>_<value> in both languages, and a default among them (or none);
%     - a table has a MATLAB table as its default, its column names MATLAB names, the
%       custom variable properties label_tr and label_en (texts without underscore) and
%       a unit for each column (VariableUnits); a column is numbers, or texts with a
%       word of the dictionary for each value (gbd.ui.columnWords);
%     - a number holds lo <= default <= hi when they are given;
%     - the section and source texts are filled in both languages;
%     - the panels have the eight fields howto, sources, formulas and scope in _tr and
%       _en, each a filled cellstr, formulas_tr and formulas_en as many lines;
%     - each coverage item has its texts, a state 'supported', 'partial' or
%       'unsupported', and a reason in both languages when partial or unsupported;
%     - fromDesign is a function handle or [];
%     - the optional field unfit is a function handle @(in) ... that names the options of a
%       choice the inputs rule out (gbd.calc.bearing.unfit).

if ~isstruct(S) || ~isscalar(S)
    fail('The page definition must be a scalar struct.');
end
parts = {'inputs', 'panels', 'coverage', 'fromDesign'};
for f = parts
    if ~isfield(S, f{1})
        fail('The page definition lacks the field ''%s''.', f{1});
    end
end
extra = setdiff(fieldnames(S), [parts, {'unfit'}]);
if ~isempty(extra)
    fail('The page definition has the fields inputs, panels, coverage and fromDesign only, not ''%s''.', extra{1});
end
if isfield(S, 'unfit') && ~isa(S.unfit, 'function_handle')
    fail('The field ''unfit'' must be a function handle @(in) ....');
end
checkInputs(S.inputs);
checkPanels(S.panels);
checkCoverage(S.coverage);
if ~(isa(S.fromDesign, 'function_handle') || (isnumeric(S.fromDesign) && isempty(S.fromDesign)))
    fail('The field ''fromDesign'' must be a function handle @(res) ... or [].');
end
end

function checkInputs(inputs)
fields = {'id', 'label_tr', 'label_en', 'symbol', 'unit', 'type', 'choices', 'default', ...
    'lo', 'hi', 'section_tr', 'section_en', 'source_tr', 'source_en'};
if ~isstruct(inputs) || isempty(inputs)
    fail('The field ''inputs'' must be a non-empty struct array.');
end
for f = fields
    if ~isfield(inputs, f{1})
        fail('The inputs lack the field ''%s''.', f{1});
    end
end
seen = {};
for k = 1:numel(inputs)
    d = inputs(k);
    if ~isText(d.id) || ~isvarname(d.id)
        fail('Input %d, field ''id'': the id must be a MATLAB name.', k);
    end
    id = d.id;
    if any(strcmp(id, seen))
        fail('Input ''%s'', field ''id'': the id is used twice.', id);
    end
    seen{end + 1} = id; %#ok<AGROW>
    for f = {'label_tr', 'label_en', 'section_tr', 'section_en', 'source_tr', 'source_en'}
        if ~isFilled(d.(f{1}))
            fail('Input ''%s'', field ''%s'': the text must be filled.', id, f{1});
        end
    end
    for f = {'label_tr', 'label_en'}
        if contains(d.(f{1}), '_')
            fail('Input ''%s'', field ''%s'': a label holds no underscore.', id, f{1});
        end
    end
    if ~(isFilled(d.symbol) || (strcmp(d.type, 'choice') && isText(d.symbol) && isempty(strtrim(d.symbol)))) ...
            || strcmp(strtrim(d.symbol), id)
        fail('Input ''%s'', field ''symbol'': the symbol must be filled TeX, not the id (empty for a choice).', id);
    end
    if ~isText(d.unit)
        fail('Input ''%s'', field ''unit'': the unit must be text.', id);
    end
    switch d.type
        case 'number'
            checkNumber(d);
        case 'choice'
            checkChoice(d);
        case 'table'
            checkTable(d);
        otherwise
            fail('Input ''%s'', field ''type'': the type must be ''number'', ''choice'' or ''table''.', id);
    end
    if isfield(d, 'help_tr') || isfield(d, 'help_en')
        if ~all(isfield(d, {'help_tr', 'help_en'})) || ~isText(d.help_tr) || ~isText(d.help_en) ...
                || isFilled(d.help_tr) ~= isFilled(d.help_en)
            fail('Input ''%s'', field ''help_tr'': a text in both languages or in neither.', id);
        end
    end
    if isfield(d, 'integer') && ~(isequal(d.integer, false) || (isequal(d.integer, true) ...
            && strcmp(d.type, 'number')))
        fail('Input ''%s'', field ''integer'': true (a number taking whole values only) or false.', id);
    end
end
end

function checkNumber(d)
x = d.default;
if ~(isnumeric(x) && (isempty(x) || isreal(x)))
    fail('Input ''%s'', field ''default'': a number input has a number as its default, or [].', d.id);
end
for f = {'lo', 'hi'}
    if ~(isnumeric(d.(f{1})) && (isempty(d.(f{1})) || isscalar(d.(f{1}))))
        fail('Input ''%s'', field ''%s'': a bound is a number or [].', d.id, f{1});
    end
end
given = ~isempty(x) && all(~isnan(x));
if given && ~isempty(d.lo) && any(x < d.lo)
    fail('Input ''%s'', field ''default'': the default is below lo.', d.id);
end
if given && ~isempty(d.hi) && any(x > d.hi)
    fail('Input ''%s'', field ''default'': the default is above hi.', d.id);
end
if ~isempty(d.lo) && ~isempty(d.hi) && d.lo > d.hi
    fail('Input ''%s'', field ''lo'': lo is above hi.', d.id);
end
end

function checkChoice(d)
if ~iscellstr(d.choices) || isempty(d.choices)
    fail('Input ''%s'', field ''choices'': a choice has a non-empty cellstr of values.', d.id);
end
for lang = {'tr', 'en'}
    T = gbd.ui.str(lang{1});
    for v = reshape(d.choices, 1, [])
        key = ['choice_' d.id '_' v{1}];
        if ~isfield(T, key)
            fail('Input ''%s'', field ''choices'': the value ''%s'' has no dictionary row %s (%s).', ...
                d.id, v{1}, key, lang{1});
        end
    end
end
if ~(isempty(d.default) || (isText(d.default) && any(strcmp(d.default, d.choices))))
    fail('Input ''%s'', field ''default'': the default of a choice is one of its values, or empty.', d.id);
end
end

function checkTable(d)
t = d.default;
if ~istable(t)
    fail('Input ''%s'', field ''default'': a table input has a MATLAB table as its default.', d.id);
end
names = t.Properties.VariableNames;
if ~all(cellfun(@isvarname, names))
    fail('Input ''%s'', field ''default'': the column names of the table must be MATLAB names.', d.id);
end
custom = t.Properties.CustomProperties;
for f = {'label_tr', 'label_en'}
    if ~any(strcmp(properties(custom), f{1}))
        fail('Input ''%s'', field ''default'': the table lacks the variable property %s.', d.id, f{1});
    end
    labels = custom.(f{1});
    if ~iscellstr(labels) || numel(labels) ~= numel(names) || ~all(cellfun(@isFilled, labels)) ...
            || any(contains(labels, '_')) %#ok<ISCLSTR>
        fail(['Input ''%s'', field ''default'': the table''s %s must name every column, ' ...
            'without underscores.'], d.id, f{1});
    end
end
units = t.Properties.VariableUnits;
if numel(units) ~= numel(names) || ~all(cellfun(@isFilled, units))
    fail('Input ''%s'', field ''default'': the table needs VariableUnits, a unit for each column.', d.id);
end
for j = 1:numel(names)
    if isnumeric(t.(j))
        continue
    end
    [~, values] = gbd.ui.columnWords(t, j, 'tr');
    if ~iscellstr(t.(j)) || ~all(ismember(t.(j), [values, {''}])) %#ok<ISCLSTR>
        fail('Input ''%s'', field ''default'': column %s holds texts without words in the dictionary.', ...
            d.id, names{j});
    end
end
end

function checkPanels(p)
if ~isstruct(p) || ~isscalar(p)
    fail('The field ''panels'' must be a scalar struct.');
end
for name = {'howto', 'sources', 'formulas', 'scope'}
    for lang = {'tr', 'en'}
        f = [name{1} '_' lang{1}];
        if ~isfield(p, f)
            fail('panels.%s: the field is missing.', f);
        end
        if ~iscellstr(p.(f)) || isempty(p.(f)) || ~all(cellfun(@isFilled, p.(f))) %#ok<ISCLSTR>
            fail('panels.%s: a panel is a non-empty cellstr of filled texts.', f);
        end
    end
end
if numel(p.formulas_tr) ~= numel(p.formulas_en)
    fail('panels: formulas_tr and formulas_en must hold as many lines (%d and %d).', ...
        numel(p.formulas_tr), numel(p.formulas_en));
end
for f = {'formulas_tr', 'formulas_en'}
    if any(contains(p.(f{1}), '$'))
        fail('panels.%s: a formula line is LaTeX without $.', f{1});
    end
end
end

function checkCoverage(C)
if ~isstruct(C)
    fail('The field ''coverage'' must be a struct array.');
end
for f = {'item_tr', 'item_en', 'state', 'reason_tr', 'reason_en'}
    if ~isfield(C, f{1})
        fail('coverage: the field ''%s'' is missing.', f{1});
    end
end
for k = 1:numel(C)
    c = C(k);
    for f = {'item_tr', 'item_en'}
        if ~isFilled(c.(f{1}))
            fail('coverage(%d).%s: the text must be filled.', k, f{1});
        end
    end
    if ~any(strcmp(c.state, {'supported', 'partial', 'unsupported'}))
        fail('coverage(%d).state: ''supported'', ''partial'' or ''unsupported''.', k);
    end
    if ~strcmp(c.state, 'supported')
        for f = {'reason_tr', 'reason_en'}
            if ~isFilled(c.(f{1}))
                fail('coverage(%d).%s: a %s item says why in both languages.', k, f{1}, c.state);
            end
        end
    end
end
end

function tf = isText(s)
tf = ischar(s) && (isrow(s) || isempty(s));
end

function tf = isFilled(s)
tf = isText(s) && ~isempty(strtrim(s));
end

function fail(varargin)
error('gbd:calc:spec', varargin{:});
end
