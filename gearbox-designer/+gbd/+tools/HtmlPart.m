classdef HtmlPart < handle
%HTMLPART A piece of HTML in a page that is as tall as its text.
%   H = gbd.tools.HtmlPart(parent) puts an empty HTML component in parent, a cell of a
%   grid layout; H.Component is that component, which the page places.
%   H = gbd.tools.HtmlPart(parent, onClick) calls onClick(name) when a part of the text
%   that has the attribute data-click="name" is clicked (or chosen with Enter).
%
%   show(H, body, css, estimate)   shows the HTML text body (its texts escaped) with the
%                               rules css after the common ones; estimate(width) is about
%                               how tall it is [pixels] at a width in pixels
%
%   The row of the grid the component stands in follows the text: show sets its height
%   from the estimate, and the page itself reports its true height once it is drawn and
%   whenever its width changes, so no text is cut and none needs a scroll bar of its own,
%   in a small window neither. A row of the kind '1x' keeps its height; the text then
%   scrolls in it. The warnings, the checks, the results and the coverage of a page are
%   such parts (gbd.tools.WarningTable, gbd.tools.TextTable).
%
%   show(H, body, css, estimate, code)   adds JavaScript of the part itself: code defines
%                               more(host, tell), called once with the component and the
%                               function that reports the height (gbd.tools.PictureChoice)

    properties (SetAccess = private)
        Component       % the uihtml
    end

    properties (SetAccess = private, SetObservable)
        Body = ''       % the HTML text shown
    end

    properties (Access = private)
        OnClick = []
    end

    methods
        function H = HtmlPart(parent, onClick)
            if nargin > 1
                H.OnClick = onClick;
            end
            H.Component = uihtml(parent, 'HTMLSource', '', ...
                'HTMLEventReceivedFcn', @(~, e) received(H, e));
        end

        function show(H, body, css, estimate, code)
            if nargin < 5
                code = '';
            end
            H.Body = body;
            page = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' commonCss() css ...
                '</style><script>' script() newline code '</script></head><body><div id="all">' body ...
                '</div></body></html>'];
            if strcmp(H.Component.HTMLSource, page)
                return
            end
            width = H.Component.Position(3);
            if width < 200                          % not laid out yet
                width = 700;
            end
            setHeight(H, estimate(width));
            H.Component.HTMLSource = page;
        end
    end

    methods (Access = private)
        function setHeight(H, height)
            % The height [pixels] of the grid row the component stands in.
            g = H.Component.Parent;
            if ~isa(g, 'matlab.ui.container.GridLayout')
                return
            end
            row = H.Component.Layout.Row;
            height = max(24, ceil(height));
            if ~isscalar(row) || row > numel(g.RowHeight)
                return
            end
            now = g.RowHeight{row};
            if (ischar(now) && endsWith(now, 'x')) || isequal(now, height)
                return
            end
            g.RowHeight{row} = height;
        end

        function received(H, e)
            % An event of the page: its height, or a click on one of its parts.
            if strcmp(e.HTMLEventName, 'height')
                if isnumeric(e.HTMLEventData) && isscalar(e.HTMLEventData)
                    setHeight(H, double(e.HTMLEventData) + 2);
                end
            elseif strcmp(e.HTMLEventName, 'click') && ~isempty(H.OnClick)
                H.OnClick(char(e.HTMLEventData));
            end
        end
    end
end

function s = script()
% The height of the text to MATLAB when it is drawn and when it changes; a click on a part
% with data-click (not one that ends a selection of text, which copies it); the parts with
% data-show, buttons that keep the elements of one class and hide the others.
s = ['function setup(c){var last=0,all=document.getElementById("all");' ...
    'function tell(){var h=Math.ceil(all.getBoundingClientRect().height);' ...
    'if(document.documentElement.clientWidth>60&&h>0&&Math.abs(h-last)>1){last=h;c.sendEventToMATLAB("height",h);}}' ...
    'function go(e){var a=e.target.closest("[data-click]");if(a){c.sendEventToMATLAB("click",a.getAttribute("data-click"));}}' ...
    'function pick(b){var on=b.classList.contains("on"),k=b.getAttribute("data-show");' ...
    'document.querySelectorAll("[data-show]").forEach(function(x){x.classList.remove("on");});' ...
    'document.querySelectorAll("[data-kind]").forEach(function(x){x.hidden=!on&&x.getAttribute("data-kind")!==k;});' ...
    'if(!on){b.classList.add("on");}tell();}' ...
    'document.addEventListener("click",function(e){var b=e.target.closest("[data-show]");' ...
    'if(b){pick(b);return;}if(String(window.getSelection())===""){go(e);}});' ...
    'document.addEventListener("keydown",function(e){if(e.key==="Enter"){go(e);}});' ...
    'new ResizeObserver(tell).observe(all);window.addEventListener("resize",tell);tell();' ...
    'if(window.more){window.more(c,tell);}}'];
end

function s = commonCss()
s = ['body{margin:0;background:transparent;color:#1d2733;font:13px/1.45 "Segoe UI",Arial,sans-serif;' ...
    'overflow-wrap:break-word}#all{padding:1px;display:flow-root}[hidden]{display:none!important}' ...
    '.muted{color:#5b6675}.info{color:#1b5ca8}.warning{color:#9a6700}.error{color:#b42318}' ...
    '.pass{color:#16794a;background:#e3f6ea}.finding{color:#b42318;background:#fdecea}' ...
    '.not_evaluated{color:#9a6700;background:#fff4d9}' ...
    '.supported{color:#16794a}.partial{color:#9a6700}.unsupported{color:#b42318}'];
end
