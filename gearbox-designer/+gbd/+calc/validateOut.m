function validateOut(out, S)
%VALIDATEOUT Checks that the output of a calculator's compute follows the contract.
%   gbd.calc.validateOut(out)
%   gbd.calc.validateOut(out, S)    S the page definition (spec()) of the calculator
%
%   Returns quietly when the standard tool page can show out; otherwise it raises
%   gbd:calc:out with a message that names the part and the field at fault. Every
%   calculator test calls it on its outputs. It checks:
%     - out has the fields headline, summary_tr, summary_en, rows, checks, warnings,
%       figures and zero_load;
%     - zero_load is true or false: whether the load of the calculation is zero, so that
%       an infinite value of the output reads '∞ (yük yok)' (gbd.ui.valueText);
%     - the headline has label_tr, label_en, value, unit and state; its state is one of
%       the check states; its value a real scalar, NaN or infinite only for a finding or
%       a headline that is not evaluated (never for 'pass'); the optional fields limit
%       and sense come together, a real scalar and 'min' or 'max';
%     - the summaries are filled;
%     - each row has the fields of gbd.calc.row, its symbol and source filled, its
%       labels without underscore;
%     - each check has the fields of gbd.calc.check, its id used once, its state one of
%       the three, its labels without underscore, and a reason in both languages when it
%       is not evaluated; a check of an infinite value or limit is not evaluated, never
%       passed or failed, and a check of an infinite value gives the reason of the
%       cause of zero_load (gbd.ui.notEvaluated, gbd.ui.causeOf), the cause the page
%       shows its ∞ with;
%     - each warning has the fields of gbd.calc.warn, its severity 'info', 'warning' or
%       'error', its message and action filled in both languages and, when S is given,
%       its field '' or the id of an input of S;
%     - a headline in state 'pass' has no check in state 'finding' and no warning of
%       severity 'error' (a check that is not evaluated gives its own reason);
%     - figures is a cell of function handles (empty allowed);
%     - data, when out has it, is a function that returns the data sets behind drawings
%       whose numbers cannot be read from them (gbd.report.calcDatasets);
%     - cad, when out has it, is a function that returns the part plan of what the calculation
%       gives (gbd.cad.numbering), for the page's button that writes its CATIA scripts;
%     - next, when out has it, names the page that goes on with the result, for a button beside it:
%       .tool its id, .text and .tip the string ids of the button.

for f = {'headline', 'summary_tr', 'summary_en', 'rows', 'checks', 'warnings', 'figures', 'zero_load'}
    if ~isfield(out, f{1})
        fail('The output lacks the field ''%s''.', f{1});
    end
end
states = {'pass', 'finding', 'not_evaluated'};
if ~(islogical(out.zero_load) && isscalar(out.zero_load))
    fail('zero_load: true or false, whether the load of the calculation is zero.');
end

h = out.headline;
for f = {'label_tr', 'label_en', 'value', 'unit', 'state'}
    if ~isfield(h, f{1})
        fail('headline: the field ''%s'' is missing.', f{1});
    end
end
if ~isscalar(h) || ~isFilled(h.label_tr) || ~isFilled(h.label_en) || any(contains({h.label_tr, h.label_en}, '_'))
    fail('headline.label_tr, label_en: a filled label without underscore in both languages.');
end
if isfield(h, 'line_tr') && ~(isfield(h, 'line_en') && isFilled(h.line_tr) && isFilled(h.line_en))
    fail('headline.line_tr, line_en: the sentence of the headline in both languages, or neither.');
end
if ~any(strcmp(h.state, states))
    fail('headline.state: ''pass'', ''finding'' or ''not_evaluated''.');
end
if ~(isnumeric(h.value) && isscalar(h.value) && isreal(h.value))
    fail('headline.value: a real number (NaN when there is none).');
end
if ~isfinite(h.value) && strcmp(h.state, 'pass')
    fail('headline.value: a headline that passes has a finite value, not NaN or infinite.');
end
if ~ischar(h.unit)
    fail('headline.unit: the unit must be text.');
end
if isfield(h, 'limit') || isfield(h, 'sense')
    if ~all(isfield(h, {'limit', 'sense'})) || ~any(strcmp(h.sense, {'min', 'max'})) ...
            || ~(isnumeric(h.limit) && isscalar(h.limit) && isreal(h.limit))
        fail('headline.limit, sense: a number and ''min'' or ''max'', both or neither.');
    end
end

for f = {'summary_tr', 'summary_en'}
    if ~isFilled(out.(f{1}))
        fail('%s: the one-line summary must be filled.', f{1});
    end
end

R = out.rows;
need(R, fieldnames(gbd.calc.row()), 'rows');
for k = 1:numel(R)
    r = R(k);
    for f = {'symbol', 'source', 'label_tr', 'label_en'}
        if ~isFilled(r.(f{1}))
            fail('rows(%d) %s: the field ''%s'' must be filled.', k, textOf(r.id), f{1});
        end
    end
    if any(contains({r.label_tr, r.label_en}, '_'))
        fail('rows(%d) %s: a label holds no underscore (label_tr, label_en).', k, textOf(r.id));
    end
end

C = out.checks;
need(C, fieldnames(gbd.calc.check()), 'checks');
ids = {};
for k = 1:numel(C)
    c = C(k);
    if any(strcmp(c.id, ids))
        fail('checks(%d): the id ''%s'' is used twice.', k, textOf(c.id));
    end
    ids{end + 1} = c.id; %#ok<AGROW>
    if ~any(strcmp(c.state, states))
        fail('checks(%d) %s: the state must be ''pass'', ''finding'' or ''not_evaluated''.', k, textOf(c.id));
    end
    if ~isFilled(c.label_tr) || ~isFilled(c.label_en) || any(contains({c.label_tr, c.label_en}, '_'))
        fail('checks(%d) %s: label_tr and label_en filled, without underscore.', k, textOf(c.id));
    end
    if strcmp(c.state, 'not_evaluated') && ~(isFilled(c.reason_tr) && isFilled(c.reason_en))
        fail('checks(%d) %s: a check that is not evaluated says why (reason_tr, reason_en).', k, textOf(c.id));
    end
    if ~strcmp(c.state, 'not_evaluated') && any(isinf(double([c.value(:); c.limit(:)])))
        fail('checks(%d) %s: a check of an infinite value or limit is not evaluated.', k, textOf(c.id));
    end
    if isnumeric(c.value) && isscalar(c.value) && isinf(c.value) && ~isequal({c.reason_tr, ...
            c.reason_en}, gbd.ui.notEvaluated(c.value, gbd.ui.causeOf(out.zero_load)))
        fail(['checks(%d) %s: an infinite value is not evaluated for the cause of zero_load ' ...
            '(gbd.ui.notEvaluated), as the page shows it.'], k, textOf(c.id));
    end
end

W = out.warnings;
need(W, fieldnames(gbd.calc.warn()), 'warnings');
inputs = {};
if nargin > 1
    inputs = {S.inputs.id};
end
for k = 1:numel(W)
    w = W(k);
    if ~any(strcmp(w.severity, {'info', 'warning', 'error'}))
        fail('warnings(%d) %s: the severity must be ''info'', ''warning'' or ''error''.', k, textOf(w.code));
    end
    for f = {'msg_tr', 'msg_en', 'action_tr', 'action_en'}
        if ~isFilled(w.(f{1}))
            fail('warnings(%d) %s: the field ''%s'' must be filled.', k, textOf(w.code), f{1});
        end
    end
    if ~ischar(w.field)
        fail('warnings(%d) %s: the field ''field'' is an input id or ''''.', k, textOf(w.code));
    end
    if nargin > 1 && ~isempty(w.field) && ~any(strcmp(w.field, inputs))
        fail('warnings(%d) %s: the field ''%s'' is no input of the page.', k, textOf(w.code), w.field);
    end
end

if strcmp(h.state, 'pass') && (any(strcmp({C.state}, 'finding')) || any(strcmp({W.severity}, 'error')))
    fail(['headline.state: a headline that passes has no check in state ''finding'' and no ' ...
        'warning of severity ''error''.']);
end

if ~iscell(out.figures) || ~all(cellfun(@(f) isa(f, 'function_handle'), out.figures))
    fail('figures: a cell of drawing functions @(ax, lang) (empty allowed).');
end
if isfield(out, 'data') && ~isa(out.data, 'function_handle')
    fail('data: a function that returns data sets.');
end
if isfield(out, 'cad') && ~isa(out.cad, 'function_handle')
    fail('cad: a function that returns a part plan.');
end
if isfield(out, 'next') && ~(isstruct(out.next) && all(isfield(out.next, {'tool', 'text', 'tip'})))
    fail('next: a struct with the fields tool, text and tip.');
end
end

function need(list, fields, name)
% A list of rows, checks or warnings: a struct array (empty allowed) with the fields.
if ~isstruct(list)
    fail('%s: a struct array is needed.', name);
end
for f = reshape(fields, 1, [])
    if ~isfield(list, f{1})
        fail('%s: the field ''%s'' is missing.', name, f{1});
    end
end
end

function tf = isFilled(s)
tf = ischar(s) && ~isempty(strtrim(s));
end

function s = textOf(id)
% An id for a message; '?' for one that is no text.
s = '?';
if ischar(id)
    s = id;
end
end

function fail(varargin)
error('gbd:calc:out', varargin{:});
end
