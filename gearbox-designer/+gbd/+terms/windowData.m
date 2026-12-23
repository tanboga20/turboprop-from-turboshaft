function D = windowData()
%WINDOWDATA The glossary as the window's own script reads it (data/terms.js).
%   D = gbd.terms.windowData() is a struct for jsonencode:
%     before, after    what stands around a word (gbd.terms.bounds)
%     greek            the Greek letters by the names TeX gives them
%     tr, en           for each language
%       entries   {id, own, title, kind, text, page, pageText, where} of each element of
%                 gbd.terms.list, the title and the text escaped, their symbols in source
%                 form: the script typesets those it shows
%       forms     {pattern, numbers of the entries it stands for, letters of the word}, the
%                 longest word first; more than one entry where a word has two meanings
%       symbols   {symbol, numbers of the entries}: the symbols a formula is searched for
%       words     the fixed texts of the box
%   The numbers count from 0. The data is built once per MATLAB session ('clear functions'
%   builds it again).

persistent C
if isempty(C)
    [before, after] = gbd.terms.bounds();
    C = struct('before', before, 'after', after, 'greek', gbd.terms.greek(), 'tr', language('tr'), 'en', language('en'));
end
D = C;
end

function S = language(lang)
T = gbd.terms.list();
tools = gbd.tools.catalog();
n = numel(T);
[there, at] = ismember({T.page}, {tools.id});       % a page of a later version is not offered
pages = {T.page};
pages(~there) = {''};
titles = [cellfun(@(t) gbd.ui.esc(sprintf(gbd.ui.str('terms_open_page', lang), t)), {tools.(['title_' lang])}, ...
    'UniformOutput', false), {''}];
at(~there) = numel(titles);
kinds = {'term', 'word', 'abbreviation', 'symbol', 'standard'};
names = cellfun(@(k) gbd.ui.esc(gbd.ui.str(['terms_kind_' k], lang)), kinds, 'UniformOutput', false);
[~, kind] = ismember({T.kind}, kinds);
entries = struct('id', {T.tr}, 'own', escaped({T.tr}), 'title', escaped({T.(lang)}), 'kind', names(kind), ...
    'text', escaped({T.(['explain_' lang])}), 'page', pages, 'pageText', titles(at), 'where', []);
[entries.where] = T.where;
forms = [T.(['forms_' lang])];
owner = repelem(0:n - 1, arrayfun(@(t) numel(t.(['forms_' lang])), T));
[patterns, first, same] = unique({forms.pattern}, 'stable');
long = cellfun(@numel, {forms(first).word});
[~, by] = sort(long, 'descend');
owners = accumarray(same(:), owner(:), [], @(x) {unique(x, 'sorted')});
S = struct('entries', {num2cell(entries)}, ...
    'forms', {arrayfun(@(k) {patterns{k}, num2cell(owners{k}(:)'), long(k)}, reshape(by, 1, []), 'UniformOutput', false)}, ...
    'symbols', {{}}, 'words', struct());
is = find(~cellfun(@isempty, {forms.symbol}));
[symbols, ~, same] = unique({forms(is).symbol});
owners = accumarray(same(:), owner(is)', [], @(x) {unique(x, 'sorted')});
S.symbols = arrayfun(@(k) {symbols{k}, num2cell(owners{k}(:)')}, 1:numel(symbols), 'UniformOutput', false);
for w = {'more', 'close', 'list', 'listNote', 'none', 'all', 'formula'}
    S.words.(w{1}) = gbd.ui.esc(gbd.ui.str(['terms_' lower(w{1})], lang));
end
end

function c = escaped(c)
% The texts of a cell as gbd.ui.esc writes one, all at once.
from = {'&', '<', '>', '"', ''''};
to = {'&amp;', '&lt;', '&gt;', '&quot;', '&#39;'};
for k = 1:numel(from)
    c = strrep(c, from{k}, to{k});
end
end
