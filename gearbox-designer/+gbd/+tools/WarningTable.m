classdef WarningTable < handle
%WARNINGTABLE The warnings of a result: one card each, whole, that leads to its field.
%   W = gbd.tools.WarningTable(parent, onClick) puts the list in parent; W.Table is the
%   component a page places in its grid. A card gives the severity by word and colour
%   (Bilgi, Uyarı, Hata; Info, Warning, Error), what is wrong and why it matters, what to
%   do, and the field it concerns. No text is cut: its lines wrap, and the grid row of the
%   list takes the height of the cards at every width of the window, whatever height the
%   page gave it (gbd.tools.HtmlPart; a row '1x' scrolls instead). The errors come first,
%   then the warnings, then the notes, each group in the order the result gives them. With
%   more than one severity a count of each stands above the cards; a click on it shows
%   that severity alone, another click all. A click on a card (or Enter on it) calls
%   onClick(field) with the input id of its warning, so the page can show that field; a
%   card without a field leads nowhere and shows none.
%
%   update(W, warnings, lang, fieldLabel)  shows warnings (gbd.calc.warn rows) in
%                       lang; fieldLabel(id) gives the typeset label of the field id. An
%                       empty list says that there is no warning
%   update(W, warnings, lang, fieldLabel, false)   before any result: that the warnings
%                       appear after the calculation
%   click(W, k)         the same as a click on the card of warnings(k)
%   c = rows(W)         the texts shown, one row per warning in the order of warnings:
%                       severity, message, action, field ('—' for none), as plain text
%   order(W)            the warnings from the first card to the last, as indices
%   Every page that shows warnings uses it. The message and the action are given with
%   their symbols in source form (C_{req}, M_{alt}, S_H); the cards typeset them
%   (gbd.ui.prose), rows gives their plain form (Creq, Malt, SH).

    properties (SetAccess = private)
        Table           % the component of the list (a uihtml)
    end

    properties (Access = private)
        OnClick         % onClick(field) of a card
        Part            % gbd.tools.HtmlPart
        Fields = {}     % the field of each warning
        Rows = cell(0, 4)
        Order = []
    end

    methods
        function W = WarningTable(parent, onClick)
            W.OnClick = onClick;
            W.Part = gbd.tools.HtmlPart(parent, @(name) click(W, str2double(name)));
            W.Table = W.Part.Component;
        end

        function update(W, warnings, lang, fieldLabel, known)
            n = numel(warnings);
            W.Fields = reshape({warnings.field}, 1, []);
            W.Rows = cell(n, 4);
            for k = 1:n
                w = warnings(k);
                field = '—';
                if ~isempty(w.field)
                    field = fieldLabel(w.field);
                end
                W.Rows(k, :) = {gbd.ui.str(['page_severity_' w.severity], lang), ...
                    gbd.ui.prose(w.(['msg_' lang]), 'plain'), gbd.ui.prose(w.(['action_' lang]), 'plain'), field};
            end
            kinds = {'error', 'warning', 'info'};
            [~, rank] = ismember({warnings.severity}, kinds);
            [~, W.Order] = sort(rank);              % stable: a group keeps its order
            if n == 0
                key = 'page_warnings_none';
                if nargin > 4 && ~known
                    key = 'page_warnings_later';
                end
                show(W.Part, ['<p class="none">' gbd.ui.esc(gbd.ui.str(key, lang)) '</p>'], css(), @(~) 28);
                return
            end
            cards = arrayfun(@(k) card(W, warnings(k), k, lang), W.Order, 'UniformOutput', false);
            show(W.Part, [counts(rank, kinds, lang) cards{:}], css(), @(width) height(W, width, rank));
        end

        function click(W, k)
            if isscalar(k) && k >= 1 && k <= numel(W.Fields)
                W.OnClick(W.Fields{k});
            end
        end

        function c = rows(W)
            c = W.Rows;
        end

        function k = order(W)
            k = W.Order;
        end
    end

    methods (Access = private)
        function s = card(W, w, k, lang)
            % The card of warning w, number k of the list.
            lead = sprintf(' class="card %s"', w.severity);
            link = '';
            if ~isempty(w.field)
                lead = sprintf(' class="card go %s" data-click="%d" tabindex="0"', w.severity, k);
                link = sprintf('<p class="field">%s<b>%s</b></p>', heading('page_col_field', lang), ...
                    gbd.ui.esc(W.Rows{k, 4}));
            end
            s = sprintf(['<div%s data-kind="%s"><p class="kind">%s</p><div><p class="msg">%s</p>' ...
                '<p class="todo">%s%s</p>%s</div></div>'], lead, w.severity, ...
                gbd.ui.esc(W.Rows{k, 1}), gbd.ui.prose(w.(['msg_' lang]), 'html'), ...
                heading('page_col_action', lang), gbd.ui.prose(w.(['action_' lang]), 'html'), link);
        end

        function h = height(W, width, rank)
            % The height before the page reports it, at about 6.8 pixels a letter.
            inner = max(width - 130, 150);
            h = 34 * (numel(unique(rank)) > 1);
            for k = 1:size(W.Rows, 1)
                n = ceil(6.8 * numel(W.Rows{k, 2}) / inner) + ceil(6.8 * (numel(W.Rows{k, 3}) + 16) / inner) ...
                    + ~isempty(W.Fields{k});
                h = h + 34 + 19 * n;
            end
        end
    end
end

function s = heading(key, lang)
% The heading before a part of a card, with a colon unless it is a question.
s = gbd.ui.str(key, lang);
if ~endsWith(s, '?')
    s = [s ':'];
end
s = ['<span>' gbd.ui.esc(s) '</span>'];
end

function s = counts(rank, kinds, lang)
% The number of the warnings of each severity, each a button that shows it alone; nothing
% when there is only one severity.
s = '';
present = find(arrayfun(@(j) any(rank == j), 1:numel(kinds)));
if isscalar(present)
    return
end
parts = arrayfun(@(j) sprintf('<button class="%s" data-show="%s">%s %d</button>', kinds{j}, kinds{j}, ...
    gbd.ui.esc(gbd.ui.str(['page_severity_' kinds{j}], lang)), sum(rank == j)), present, 'UniformOutput', false);
s = ['<div class="counts">' parts{:} '</div>'];
end

function s = css()
s = ['p{margin:0}.none{color:#5b6675;padding:3px 0}' ...
    '.counts{margin:0 0 8px}.counts button{font:600 12px "Segoe UI",Arial,sans-serif;background:#fff;' ...
    'border:1px solid currentColor;border-radius:10px;padding:2px 10px;margin:0 6px 0 0;cursor:pointer}' ...
    '.counts button.on{box-shadow:inset 0 0 0 1px currentColor;text-decoration:underline}' ...
    '.card{display:grid;grid-template-columns:62px 1fr;column-gap:10px;background:#fff;margin:0 0 8px;' ...
    'border:1px solid #dfe4ea;border-left:4px solid currentColor;border-radius:8px;padding:9px 14px 10px 12px}' ...
    '.card.go{cursor:pointer}.card.go:hover,.card.go:focus{background:#f7f9fc;outline:none;border-color:currentColor}' ...
    '.kind{font-weight:700;font-size:12px;line-height:19px}' ...
    '.msg{color:#1d2733;font-weight:600}.todo{color:#1d2733;margin-top:4px}' ...
    '.todo span,.field span{color:#5b6675;margin-right:5px}.field{margin-top:4px;color:#5b6675}.field b{color:#1b5ca8;font-weight:600}' ...
    '.field b:after{content:" \203A"}' ...
    '@media(max-width:460px){.card{grid-template-columns:1fr}.kind{margin-bottom:2px}}'];
end
