function s = html(k, lang, varargin)
%HTML Entries of the glossary as HTML: a list of the words with their explanations.
%   s = gbd.terms.html(k, lang) is a definition list of the entries k of gbd.terms.list in lang,
%   in the order given: each word (a symbol typeset), its kind and its explanation. The
%   reports and the manual print it.
%   s = gbd.terms.html(k, lang, 'Links', true) adds to an entry a button to the page that
%   calculates it (attribute data-open, the id of the tool), for the page of the glossary.
%   css = gbd.terms.html('css') is the style sheet of the list.

if ischar(k)
    s = ['dl.terms{margin:0;display:grid;grid-template-columns:repeat(auto-fill,minmax(330px,1fr));gap:10px}' ...
        'dl.terms>div{background:#fff;border:1px solid #e1e6ec;border-radius:8px;padding:9px 13px 10px;break-inside:avoid}' ...
        'dl.terms dt{font-weight:600;font-size:14px}dl.terms dt small{font-weight:400;font-size:11.5px;color:#5b6675;margin-left:7px}' ...
        'dl.terms dd{margin:2px 0 0;font-size:13px;line-height:1.5}' ...
        'dl.terms button{font:600 12.5px "Segoe UI",Arial,sans-serif;color:#1b5ca8;background:none;border:0;padding:3px 0 0;cursor:pointer}' ...
        'dl.terms button:hover{text-decoration:underline}' ...
        '@media print{dl.terms{display:block;columns:2;column-gap:14px}dl.terms>div{border:0;padding:0 0 7px}' ...
        'dl.terms dt{font-size:9.5pt}dl.terms dt small{font-size:8pt}dl.terms dd{font-size:8.8pt;line-height:1.4}}'];
    return
end
links = nargin > 3 && varargin{2};
s = '';
if isempty(k)
    return
end
all = gbd.terms.list();
T = all(k);
words = gbd.terms.title(T, lang);
texts = gbd.terms.htmlOf({T.(['explain_' lang])});
own = repmat({''}, 1, numel(T));
if links                                    % in the window a word does not lead to itself
    own = cellfun(@(w) [' data-own="' gbd.ui.esc(w) '"'], {T.tr}, 'UniformOutput', false);
end
tools = gbd.tools.catalog();
[there, at] = ismember({T.page}, {tools.id});
parts = cell(1, numel(k));
for j = 1:numel(k)
    more = '';
    if links && there(j)
        page = tools(at(j));
        more = sprintf('<button data-open="%s">%s</button>', page.id, gbd.ui.esc( ...
            sprintf(gbd.ui.str('terms_open_page', lang), page.(['title_' lang]))));
    end
    parts{j} = ['<div' own{j} '><dt>' words{j} '<small>' ...
        gbd.ui.esc(gbd.ui.str(['terms_kind_' T(j).kind], lang)) '</small></dt><dd>' texts{j} '</dd>' ...
        more '</div>' newline];
end
s = ['<dl class="terms">' parts{:} '</dl>'];
end
