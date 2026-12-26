function validate(B)
%VALIDATE Checks that a report document can be written and says everything in both languages.
%   gbd.report.doc.validate(B) returns quietly for a document as gbd.report.doc.new, add
%   and join make it; otherwise it raises gbd:report:doc with a message that names the
%   section, the block and what is wrong. It checks:
%     - the title, kicker and foot filled in both languages, the nine sections in their
%       order, each with its reason for being empty;
%     - a text and every item of a list filled in both languages;
%     - a table: as many cells in a row as columns, each column with its labels and a
%       known type, a table made by a function the same size in both languages;
%     - a formula: its template read, a value for each of its symbols, and its result equal
%       to the value the template gives (relative 1e-6), so that the numbers a reader sees
%       in the formula lead to the result beside them;
%     - a drawing: a function or a file that is there;
%     - a check: one of the three states, labels, a reason when it is not evaluated.
%   The tests call it on every document; gbd.report.doc.html does not, so that a report is
%   written even when a part of it fails.

for f = {'id', 'title_tr', 'title_en', 'kicker_tr', 'kicker_en', 'foot_tr', 'foot_en'}
    if ~isFilled(B.(f{1}))
        fail('the field %s is empty', f{1});
    end
end
ids = {'purpose', 'inputs', 'method', 'results', 'figures', 'checks', 'actions', 'limits', 'sources'};
if ~isequal({B.sections.id}, ids)
    fail('the nine sections are not in their order');
end
blocksOk(B.lead, 'lead');
for s = B.sections
    for f = {'title_tr', 'title_en', 'why_tr', 'why_en'}
        if ~isFilled(s.(f{1}))
            fail('section %s: the field %s is empty', s.id, f{1});
        end
    end
    blocksOk(s.blocks, ['section ' s.id]);
end
blocksOk(B.appendix, 'appendix');
for k = 1:numel(B.parts)
    gbd.report.doc.validate(B.parts{k});
end
end

function blocksOk(blocks, where)
for k = 1:numel(blocks)
    b = blocks{k};
    at = sprintf('%s, block %d', where, k);
    if ~isstruct(b) || ~isfield(b, 'kind')
        fail('%s is no block', at);
    end
    switch b.kind
        case 'text'
            both(b, 'text', at);
        case 'list'
            if isempty(b.items_tr) || numel(b.items_tr) ~= numel(b.items_en) || ...
                    ~all(cellfun(@isFilled, [b.items_tr, b.items_en]))
                fail('%s: a list needs the same items in both languages', at);
            end
        case 'table'
            tableOk(b, at);
        case 'formula'
            formulaOk(b, at);
        case 'figure'
            if ~isa(b.source, 'function_handle') && ~isfile(char(b.source))
                fail('%s: there is no drawing %s', at, char(b.source));
            end
        case 'check'
            c = b.check;
            both(c, 'label', at);
            if ~any(strcmp(c.state, {'pass', 'finding', 'not_evaluated'}))
                fail('%s: %s is no state of a check', at, c.state);
            elseif strcmp(c.state, 'not_evaluated')
                both(c, 'reason', at);
            end
        otherwise
            fail('%s: unknown kind %s', at, b.kind);
    end
end
end

function tableOk(b, at)
TYPES = {'text', 'number', 'symbol', 'state', 'group', 'note'};
C = {b.data, b.data};
if isa(b.data, 'function_handle')
    C = {b.data('tr'), b.data('en')};
end
if ~isequal(size(C{1}), size(C{2}))
    fail('%s: the table differs in size between the languages', at);
elseif ~isempty(C{1}) && size(C{1}, 2) ~= numel(b.W)
    fail('%s: the table has %d columns, its description %d', at, size(C{1}, 2), numel(b.W));
end
for w = reshape(b.W, 1, [])
    if ~any(strcmp(w.type, TYPES))
        fail('%s: column %s has the unknown type %s', at, w.id, w.type);
    elseif ~any(strcmp(w.type, {'group', 'note'}))
        both(w, 'label', [at ', column ' w.id]);
    end
end
end

function formulaOk(b, at)
if ~isempty(b.tex_tr)
    both(b, 'tex', at);
    return
end
try
    F = gbd.report.doc.fill(b.tpl, b.values, 'en');
catch err
    fail('%s: %s', at, err.message);
end
r = b.result;
if ~isempty(r) && ~(isnan(r) && isnan(F.value)) && ~(r == F.value) && ~(abs(F.value - r) <= 1e-6 * abs(r))
    fail('%s: %s gives %.10g, the result says %.10g', at, b.tpl, F.value, r);
end
end

function both(s, name, at)
for lang = {'tr', 'en'}
    f = [name '_' lang{1}];
    if ~isfield(s, f) || ~isFilled(s.(f))
        fail('%s: the field %s is empty', at, f);
    end
end
end

function tf = isFilled(s)
tf = (ischar(s) || isstring(s)) && ~isempty(strtrim(char(s)));
end

function fail(varargin)
error('gbd:report:doc', 'Report document: %s.', sprintf(varargin{:}));
end
