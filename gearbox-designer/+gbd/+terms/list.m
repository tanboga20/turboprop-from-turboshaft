function T = list()
%LIST The glossary of the app: every term, abbreviation, symbol and standard it explains.
%   T = gbd.terms.list() reads data/terms.csv and returns a struct array, one element per row
%   that has an explanation (a row without one only fixes the word the app uses), with
%     tr, en                   the word as the texts write it; a symbol in its source form
%                              with an underscore (K_γ, a_ISO, σ_Hlim)
%     explain_tr, explain_en   two or three plain sentences: what it is, why it matters here,
%                              its unit or a typical value
%     kind                     'term', 'abbreviation', 'symbol' or 'standard'
%     page                     the tool that calculates it (an id of gbd.tools.catalog), ''
%                              for none
%     where                    the tools whose pages use the word with this meaning; {} for
%                              every page that has no meaning of its own
%     forms_tr, forms_en       how the word is found in a text: a struct array with the
%                              pattern of each form of it (gbd.terms.form)
%   The column also holds further forms, separated by '|', that open the same explanation:
%   the short name of a term, the other parts of a standard. The window marks these words in
%   its texts (gbd.tools.TermHelp), the page Sözlük lists them, the reports and the manual
%   end with those they use (gbd.terms.html). The file is read once per MATLAB session
%   ('clear functions' reads it again).

persistent C
if isempty(C)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    R = gbd.lib.readLibrary(fullfile(root, 'data', 'terms.csv'), {});
    R = fillmissing(R, 'constant', "");
    R = R(strlength(strtrim(R.explain_tr)) > 0, :);
    column = @(name) reshape(strtrim(cellstr(R.(name))), 1, []);      % the table is slow row by row
    [tr, en, also, where, kind] = deal(column('tr'), column('en'), column('also'), column('where'), column('kind'));
    kind(cellfun(@isempty, kind)) = {'term'};
    C = struct('tr', tr, 'en', en, 'explain_tr', column('explain_tr'), 'explain_en', column('explain_en'), ...
        'kind', kind, 'page', column('page'), 'where', [], 'forms_tr', [], 'forms_en', []);
    for k = 1:numel(C)
        C(k).where = parts(where{k});
        more = parts(also{k});
        C(k).forms_tr = forms([tr(k), more], 'tr');
        C(k).forms_en = forms([en(k), more], 'en');
    end
end
T = C;
end

function c = parts(s)
% The parts of a cell that '|' separates.
if isempty(s)
    c = cell(1, 0);
elseif any(s == '|')
    c = strtrim(strsplit(s, '|'));
    c = c(~cellfun(@isempty, c));
else
    c = {s};
end
end

function F = forms(words, lang)
% The patterns of the word and of its further forms.
F = gbd.terms.form(words{1}, lang);
for k = 2:numel(words)
    F(k) = gbd.terms.form(words{k}, lang);
end
end
