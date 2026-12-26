classdef TextTable < handle
%TEXTTABLE A table of a page whose cells show their whole text.
%   T = gbd.tools.TextTable(parent, kinds) puts an empty table in parent. kinds has one
%   word per column: 'text' (the lines of a cell wrap), 'number' (right-aligned, on one
%   line), 'word' (short, on one line), 'state' (a word in a coloured cell) or 'main' (the
%   text a row is about, in dark letters). T.Component is the component the page places;
%   its grid row takes the height of the table (gbd.tools.HtmlPart). Where the page is
%   narrow each row reads as a short block instead: its main text, its values with their
%   headings before them and its long texts, each over the whole width, so no column is
%   squeezed or cut.
%
%   show(T, columns, data)            the headings and the cells (cellstr), a row per row
%   show(T, columns, data, classes)   classes{k} colours the state cell of row k: 'pass',
%                                     'finding', 'not_evaluated', 'supported', 'partial' or
%                                     'unsupported'
%   Data and ColumnName hold the cells and the headings shown, Classes the states. The
%   texts are escaped and shown as they are given; a reader can select and copy them.

    properties (SetAccess = private)
        Component               % the HTML component
        ColumnName = {}
        Data = {}
        Classes = {}
    end

    properties (Access = private)
        Part                    % gbd.tools.HtmlPart
        Kinds
    end

    methods
        function T = TextTable(parent, kinds)
            T.Kinds = kinds;
            T.Data = cell(0, numel(kinds));
            T.Part = gbd.tools.HtmlPart(parent);
            T.Component = T.Part.Component;
        end

        function show(T, columns, data, classes)
            if nargin < 4
                classes = repmat({''}, 1, size(data, 1));
            end
            T.ColumnName = columns;
            T.Data = data;
            T.Classes = classes;
            show(T.Part, body(T), css(), @(width) height(T, width));
        end
    end

    methods (Access = private)
        function s = body(T)
            head = cellfun(@(c, k) ['<th class="' k '">' gbd.ui.esc(c) '</th>'], T.ColumnName(:)', T.Kinds, ...
                'UniformOutput', false);
            lines = cell(1, size(T.Data, 1));
            for r = 1:numel(lines)
                cells = cell(1, numel(T.Kinds));
                for c = 1:numel(T.Kinds)
                    text = gbd.ui.esc(char(T.Data{r, c}));
                    if strcmp(T.Kinds{c}, 'state')
                        text = ['<span class="pill ' T.Classes{r} '">' text '</span>'];
                    end
                    kind = T.Kinds{c};
                    if strcmp(kind, 'word') && strcmp(text, '–')     % a pure number has no unit
                        kind = 'word dash';
                    end
                    cells{c} = ['<td class="' kind '" data-head="' gbd.ui.esc(T.ColumnName{c}) ...
                        '">' text '</td>'];
                end
                lines{r} = ['<tr>' cells{:} '</tr>'];
            end
            if isempty(lines)
                lines = {sprintf('<tr><td class="none" colspan="%d">—</td></tr>', numel(T.Kinds))};
            end
            s = ['<table><thead><tr>' head{:} '</tr></thead><tbody>' lines{:} '</tbody></table>'];
        end

        function h = height(T, width)
            % The height before the page reports it: the longest cell of each row at about
            % 6.6 pixels a letter over the width its column gets.
            text = strcmp(T.Kinds, 'text') | strcmp(T.Kinds, 'main');
            if width < 620                          % a block: each long text on its own line
                h = 0;
                for r = 1:size(T.Data, 1)
                    h = h + 36 + 19 * sum(cellfun(@(c) ceil(6.6 * numel(char(c)) / width), T.Data(r, text)));
                end
                return
            end
            share = max(width - 85 * sum(~text), 120) / max(1, sum(text));
            h = 30;
            for r = 1:max(1, size(T.Data, 1))
                n = 1;
                if r <= size(T.Data, 1)
                    n = max([1, cellfun(@(c) ceil(6.6 * numel(char(c)) / share), T.Data(r, text))]);
                end
                h = h + 11 + 19 * n;
            end
        end
    end
end

function s = css()
s = ['table{border-collapse:collapse;width:100%;background:#fff}' ...
    'th{text-align:left;font-weight:600;color:#5b6675;border-bottom:1px solid #d5dae1;padding:5px 8px;font-size:12px}' ...
    'td{padding:5px 8px;border-bottom:1px solid #eef0f3;vertical-align:top;color:#3b4654}' ...
    'td.main{color:#1d2733}.number{text-align:right;white-space:nowrap}.word,.state{white-space:nowrap}' ...
    '.pill{font-weight:600;border-radius:9px;padding:1px 8px}td.none{color:#5b6675}' ...
    '@media(max-width:620px){thead{display:none}table,tbody{display:block}' ...
    'tr{display:flex;flex-wrap:wrap;column-gap:14px;row-gap:2px;padding:7px 4px;border-bottom:1px solid #e3e7ed}' ...
    'td{padding:0;border:0}td:empty,td.dash{display:none}td.main{flex:1 0 100%;font-weight:600}' ...
    'td.text{flex:1 0 100%}td.word{margin-left:-9px}' ...
    'td.number:before,td.text:before{content:attr(data-head) ": ";color:#5b6675}}'];
end
