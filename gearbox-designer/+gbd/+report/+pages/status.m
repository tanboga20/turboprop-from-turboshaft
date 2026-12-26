function [B, D] = status(res, T)
%STATUS The report and the data of the page "Status of the parts".
%   [B, D] = gbd.report.pages.status(res, T) for a design (gbd.run) and its table T (gbd.status.table):
%   the state of each step of each part, and the steps that are not done with the reason and what to do,
%   as a document and as data sets.

say = @(key, varargin) gbd.calc.shared.say(['statuspage_' key], varargin{:});
[rows, columns] = gbd.status.steps();
word = @(t) say(['state_' t.state]);
state = {T.state};
n = nnz(~ismember(state, {'none', 'wait'}));
done = nnz(strcmp(state, 'done'));
tone = 'not_evaluated';
if done == n
    tone = 'pass';
elseif any(strcmp(state, 'finding'))
    tone = 'finding';
end
B = start('design.status', say('sum_done', n, done), tone, {say('doc_purpose')});
name = both(@(lang) gbd.arch.byCode(res.catalog, res.arch).describe(res.R.best, lang).name);
B = gbd.report.doc.add(B, 'inputs', gbd.report.doc.text(name{:}));
t = say('lead_click');
t = {extractBefore(t{1}, '.') , extractBefore(t{2}, '.')};
B = gbd.report.doc.add(B, 'method', gbd.report.doc.text([t{1} '.'], [t{2} '.']));

C = cell(numel(rows), 1 + numel(columns));
for r = 1:numel(rows)
    C{r, 1} = {rows(r).name_tr, rows(r).name_en};
    for c = 1:numel(columns)
        C{r, 1 + c} = word(T(r, c));
    end
end
heads = [{say('col_part')}, arrayfun(@(c) {c.name_tr, c.name_en}, columns, 'UniformOutput', false)];
[b, D] = listed('status_table', say('doc_title'), say('doc_note'), heads, C);
B = gbd.report.doc.add(B, 'results', b);

open = reshape(T.', 1, []);
open = open(ismember({open.state}, {'again', 'finding', 'uncertain', 'todo'}));
if ~isempty(open)
    C = cell(numel(open), 5);
    for k = 1:numel(open)
        x = open(k);
        r = rows(strcmp({rows.id}, x.row));
        c = columns(strcmp({columns.id}, x.step));
        C(k, :) = {{r.name_tr, r.name_en}, {c.name_tr, c.name_en}, word(x), {x.why_tr, x.why_en}, {x.do_tr, x.do_en}};
    end
    heads = {say('col_part'), say('col_step'), say('col_state'), say('col_why'), say('col_do')};
    [b, d] = listed('status_open', say('doc_list'), say('doc_list_note'), heads, C, 'Widths', [16 14 14 28 28]);
    B = gbd.report.doc.add(B, 'checks', b);
    D = [D, d];
end
end
