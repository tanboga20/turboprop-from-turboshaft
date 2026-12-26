classdef GlossaryPage < gbd.tools.Page
%GLOSSARYPAGE The page "Sözlük": every word the app explains, with a search.
%   P = gbd.tools.help.GlossaryPage(parent, ctx) lists the entries of the glossary
%   (gbd.terms.list) by name in the language of the interface: the word, its kind, its
%   explanation and, where a page calculates it, a button that opens the page. The field above
%   the list searches words and explanations while it is typed in (gbd.terms.search); the list
%   beside it shows one kind alone.
%
%   lookFor(P, text)    the entries found for text, shown; '' shows all
%   showEntry(P, word)  the entry of a word (its Turkish name, as gbd.tools.TermHelp gives it),
%                       alone in the list, with a button back to all
%   k = shownEntries(P) the numbers of the entries shown (in gbd.terms.list)

    properties (SetAccess = private)
        Search              % the search field
        Kind                % the list of the kinds
        Count               % how many are shown
        Entries             % the uihtml of the entries
    end

    properties (Access = private)
        Shown = []
        Text = ''           % what was looked for last
    end

    properties (Constant, Access = private)
        KINDS = {'', 'term', 'word', 'abbreviation', 'symbol', 'standard'}
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
    end

    methods
        function P = GlossaryPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'help.glossary');
            g = uigridlayout(parent, [2 5], 'RowHeight', {28, '1x'}, ...
                'ColumnWidth', {'fit', '2x', 'fit', 170, '1x'}, ...
                'Padding', [14 12 14 12], 'RowSpacing', 10, 'BackgroundColor', P.BG);
            bindText(P, uilabel(g), 'Text', 'terms_search_label');
            P.Search = uieditfield(g, 'text', 'ValueChangingFcn', @(~, e) lookFor(P, e.Value), ...
                'ValueChangedFcn', @(~, e) lookFor(P, e.Value));
            bindText(P, P.Search, 'Placeholder', 'terms_search');
            bindText(P, uilabel(g), 'Text', 'terms_kind_label');
            P.Kind = uidropdown(g, 'ItemsData', P.KINDS, 'Items', kindNames(P.KINDS, language(ctx)), 'Value', '', ...
                'ValueChangedFcn', @(~, ~) lookFor(P, P.Search.Value));
            bind(P, P.Kind, 'Items', @(lang) kindNames(P.KINDS, lang));
            P.Count = uilabel(g, 'FontColor', P.MUTED);
            P.Entries = uihtml(g, 'HTMLEventReceivedFcn', @(~, e) received(P, e));
            P.Entries.Layout.Row = 2;
            P.Entries.Layout.Column = [1 5];
            lookFor(P, '');
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            lookFor(P, P.Text);
        end

        function lookFor(P, text)
            P.Text = char(text);
            k = gbd.terms.search(text, language(P.Ctx));
            if ~isempty(P.Kind.Value)
                T = gbd.terms.list();
                k = k(strcmp({T(k).kind}, P.Kind.Value));
            end
            showThese(P, k);
        end

        function showEntry(P, word)
            T = gbd.terms.list();
            k = find(strcmp({T.tr}, word));
            if ~isempty(k)
                P.Kind.Value = '';
                P.Search.Value = T(k(1)).(language(P.Ctx));
                P.Text = P.Search.Value;
                showThese(P, k);
            end
        end

        function k = shownEntries(P)
            k = P.Shown;
        end
    end

    methods (Access = private)
        function showThese(P, k)
            lang = language(P.Ctx);
            P.Shown = k;
            P.Count.Text = sprintf(gbd.ui.str('terms_count', lang), numel(k));
            body = gbd.terms.html(k, lang, 'Links', true);
            if isempty(k)
                body = ['<p class="none">' gbd.ui.esc(gbd.ui.str('terms_notfound', lang)) '</p>'];
            end
            P.Entries.HTMLSource = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' ...
                'body{margin:0;padding:0 2px 12px;background:#f4f6f9;color:#1d2733;font:13px/1.5 "Segoe UI",Arial,sans-serif}' ...
                gbd.terms.html('css') '.none{color:#5b6675}</style><script>function setup(c){' ...
                'document.addEventListener("click",function(e){var b=e.target.closest("button[data-open]");' ...
                'if(b){c.sendEventToMATLAB("open",b.getAttribute("data-open"));}});}</script></head>' ...
                '<body>' body '</body></html>'];
        end

        function received(P, e)
            if strcmp(e.HTMLEventName, 'open')
                openTool(P.Ctx, char(e.HTMLEventData));
            end
        end
    end
end

function c = kindNames(kinds, lang)
% The names of the kinds in the list, the first one for all of them.
c = cell(1, numel(kinds));
c{1} = gbd.ui.str('terms_kinds_all', lang);
for k = 2:numel(kinds)
    c{k} = gbd.ui.upperFirst(gbd.ui.str(['terms_kind_' kinds{k}], lang), lang);
end
end
