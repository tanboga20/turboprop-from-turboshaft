function B = document(X, names)
%DOCUMENT Two results compared, as a report document in both languages.
%   B = gbd.diff.document(X)
%   B = gbd.diff.document(X, names)
%   for a comparison X (gbd.diff.explain). names {a, b} says which calculation is which, each a
%   {tr, en} such as its time, arrangement and mass; without it they are the old and the new
%   one. B (gbd.report.doc.new) is written for a reader who has not seen the app:
%     lead      the outcome in one sentence and the way from the input to it
%     purpose   what is compared, and with what words
%     inputs    the inputs that changed, with both values
%     method    the causes in their order, each under the question it answers, with how the app
%               knows it
%     results   the tables of gbd.diff.tables: shares of the inputs, load, sizes, masses,
%               arrangements
%     figures   the change of the mass by part, and by input when the shares are known
%     checks    the checks closest to their limits, old and new
%     limits    what the comparison leaves open, and how far its numbers go
%     sources   that every number is one of the two calculations
%   The texts: data/strings/diff.csv and those of the chain (diffwords.csv).

if nargin < 2
    names = {say('old_run'), say('new_run')};
end
D = X.D;
T = X.T;
tables = gbd.diff.tables(X);
B = gbd.report.doc.new('design_compare', say('doc_title'));
B = gbd.report.doc.add(B, 'lead', {gbd.report.doc.text(T.summary_tr, T.summary_en, 'Style', 'big'), ...
    gbd.report.doc.text(strjoin({T.flow.text_tr}, ' → '), strjoin({T.flow.text_en}, ' → '))});
B = gbd.report.doc.add(B, 'purpose', {para('doc_purpose', names{1}, names{2}), para('doc_words')});

B = put(B, 'inputs', tables, 'inputs');
if isempty(B.sections(2).blocks)
    B = gbd.report.doc.add(B, 'inputs', para('doc_no_input'));
end
B = put(B, 'inputs', tables, 'origins');

blocks = cell(1, 0);
for s = T.steps
    blocks{end + 1} = gbd.report.doc.text(s.title_tr, s.title_en, 'Style', 'heading'); %#ok<AGROW>
    for k = 1:numel(s.text_tr)
        blocks{end + 1} = gbd.report.doc.text(s.text_tr{k}, s.text_en{k}); %#ok<AGROW>
    end
    t = say('doc_proof', {s.proof_tr, s.proof_en});
    blocks{end + 1} = gbd.report.doc.text(t{:}, 'Style', 'note'); %#ok<AGROW>
end
B = gbd.report.doc.add(B, 'method', blocks);

for id = {'shares', 'loads', 'design', 'masses', 'candidates'}
    B = put(B, 'results', tables, id{1});
end
if isempty(B.sections(4).blocks)
    B = gbd.report.doc.add(B, 'results', para('doc_no_results'));
end

if all(D.ok)
    B = gbd.report.doc.add(B, 'figures', gbd.report.doc.figure(@(ax, lang) gbd.diff.massChart(ax, X, lang), ...
        say('fig_masses'), say('fig_masses_note')));
    if any(strcmp({tables.id}, 'shares')) && nnz(strcmp({X.S.rows.status}, 'ok')) > 1
        B = gbd.report.doc.add(B, 'figures', gbd.report.doc.figure(@(ax, lang) gbd.diff.shareChart(ax, X, lang), ...
            say('fig_shares'), say('fig_shares_note')));
    end
else
    B = gbd.report.doc.add(B, 'figures', {}, say('doc_no_design'));
end
B = put(B, 'checks', tables, 'checks');
if isempty(B.sections(6).blocks)
    B = gbd.report.doc.add(B, 'checks', {}, say('doc_no_design'));
end
B = gbd.report.doc.add(B, 'actions', {}, say('doc_no_advice'));
open = cellfun(@(tr, en) gbd.report.doc.text(tr, en), T.open_tr, T.open_en, 'UniformOutput', false);
B = gbd.report.doc.add(B, 'limits', [open, {para('doc_limits')}]);
B = gbd.report.doc.add(B, 'sources', para('doc_sources'));
end

function B = put(B, section, tables, id)
% The table id in a section, when there is one.
t = tables(strcmp({tables.id}, id));
if ~isempty(t)
    B = gbd.report.doc.add(B, section, gbd.report.doc.table(t.data, t.W, 'Title', {t.title_tr, t.title_en}, ...
        'Note', {t.note_tr, t.note_en}));
end
end

function b = para(key, varargin)
t = say(key, varargin{:});
b = gbd.report.doc.text(t{:});
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['diff_' key], varargin{:});
end
