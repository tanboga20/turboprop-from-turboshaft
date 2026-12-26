classdef TermHelp < handle
%TERMHELP The explanations of the words of the glossary, on the spot, in every page.
%   H = gbd.tools.TermHelp(fig, lang, onOpen) marks the words of the glossary
%   (gbd.terms.list) in every text the window fig shows: the labels and tables of the pages
%   and their HTML parts, those of pages built later too. No page and no text needs a mark-up
%   for it. A click on a marked word, or Enter on it, shows what it means in a box beside it,
%   over the page. The box offers the page that calculates it and the glossary; F1 lists the
%   words of the open page. onOpen(id, word) opens tool id; for the page of the glossary word
%   is the entry to show ('' for its top), else ''.
%
%   setLanguage(H, lang)    the language of the window changed
%   setPage(H, id, S)       tool id is open: a word of two meanings has that of the page, and
%                           the symbols S the page defines (gbd.terms.local) are explained as
%                           it uses them, with their values; [] for none
%   showList(H)             the list of the words of the open page; the page of the glossary
%                           where the script does not run (Ready false)
%   hide(H)                 the box closed
%   still(H, on)            no word is marked while on: a picture of the window is taken.
%                           exportapp copies the document of the window and then walks
%                           through copy and original side by side; a mark set in between
%                           can make them differ, and exportapp of R2023b waits for the
%                           answer of the window without a time limit
%   R = ask(H, q)           for the tests: the marks shown now, R.marks (n x 3 cell: text,
%                           entry, underlined), the time a look at the whole window took,
%                           R.ms, and the box, R.box and R.place. q.click names a word or an
%                           entry to click first (q.which the how-manieth), q.formula true a
%                           formula, q.list true the list. [] when the window does not answer
%
%   The work is done by a script in the window (data/terms.js) with the glossary of
%   gbd.terms.windowData, so it goes on while MATLAB calculates. The script runs in an HTML
%   component outside the visible part of the window. It reaches the other documents of the
%   window because R2023b gives all of them one origin; where a later release does not, no
%   word is marked, nothing else changes, and the glossary keeps its page in the menu.

    properties (SetAccess = private)
        Ready = false       % the script runs
        Component           % the uihtml of the script
    end

    properties (Access = private)
        Lang
        Page = struct('id', '', 'S', [])
        OnOpen
        Answer = []         % the last answer to ask
        Asked = 0
    end

    methods
        function H = TermHelp(fig, lang, onOpen)
            H.Lang = lang;
            H.OnOpen = onOpen;
            away = uipanel(fig, 'Position', [-60 -60 12 12], 'BorderType', 'none', 'Tag', 'terms');
            H.Component = uihtml(away, 'Position', [1 1 10 10], 'HTMLSource', source(), ...
                'HTMLEventReceivedFcn', @(~, e) received(H, e));
        end

        function setLanguage(H, lang)
            H.Lang = lang;
            tell(H, 'lang', lang);
        end

        function setPage(H, id, S)
            H.Page = struct('id', id, 'S', {S});
            if H.Ready                          % else when it is
                if isempty(S)
                    S = struct('symbol', {}, 'label', {}, 'unit', {}, 'help', {}, 'value', {});
                end
                D = gbd.terms.local(S, H.Lang, id);
                [D.id, D.lang] = deal(id, H.Lang);
                tell(H, 'page', D);
            end
        end

        function showList(H)
            if H.Ready
                tell(H, 'list', '');
            else
                H.OnOpen('help.glossary', '');
            end
        end

        function hide(H)
            tell(H, 'close', '');
        end

        function still(H, on)
            tell(H, 'still', on);
        end

        function R = ask(H, q)
            if nargin < 2
                q = struct();
            end
            H.Asked = H.Asked + 1;
            q.n = H.Asked;
            H.Answer = [];
            t = tic;
            sent = false;
            while toc(t) < 20 && isempty(H.Answer)
                if H.Ready && ~sent
                    tell(H, 'ask', q);
                    sent = true;
                end
                pause(0.05);
            end
            R = H.Answer;
            if isempty(R)
                return
            end
            marks = R.marks;
            if ~iscell(marks)
                marks = {};
            end
            R.marks = cell(0, 3);
            for k = 1:numel(marks)
                R.marks(k, :) = reshape(marks{k}, 1, []);
            end
        end
    end

    methods (Access = private)
        function tell(H, name, data)
            % A message to the script; one before it runs is made good when it is ready.
            if H.Ready && isvalid(H.Component)
                sendEventToHTMLSource(H.Component, name, data);
            end
        end

        function received(H, e)
            data = e.HTMLEventData;
            switch e.HTMLEventName
                case 'ready'
                    H.Ready = true;
                    tell(H, 'lang', H.Lang);
                    setPage(H, H.Page.id, H.Page.S);
                case 'open'
                    H.OnOpen(char(data), '');
                case 'glossary'
                    H.OnOpen('help.glossary', char(data));
                case 'marks'
                    answer = jsondecode(char(data));
                    if answer.n == H.Asked
                        H.Answer = answer;
                    end
            end
        end
    end
end

function html = source()
% The page of the script, with the glossary in both languages; built once per session.
persistent page
if isempty(page)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    code = fileread(fullfile(root, 'data', 'terms.js'), 'Encoding', 'UTF-8');
    data = gbd.terms.windowData();
    data.lang = 'tr';
    data.page = '';
    page = ['<!DOCTYPE html><html><head><meta charset="utf-8"></head><body data-noterms><script>' code ...
        newline 'function setup(host) { try { gbdTerms(host, window.parent, ' ...
        strrep(jsonencode(data), '</', '<\/') '); } catch (e) { host.sendEventToMATLAB("none", String(e)); } }' ...
        '</script></body></html>'];
end
html = page;
end
