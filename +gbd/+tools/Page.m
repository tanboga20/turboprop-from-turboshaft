classdef Page < handle
%PAGE A page of a tool in the shell: the base of every tool page.
%   P = gbd.tools.Page(parent, ctx, id) is the page of tool id (an id of
%   gbd.tools.catalog) drawn in parent, the borderless panel the shell gives it in the
%   single cell of its content area, with ctx its context: the shell itself, reached
%   only through the context API (language, designResult, toolInputs, setStatus,
%   reportError, ...), or a stand-in in the tests. A subclass builds its components in
%   Root and registers their texts with bind or bindText, so that relabel writes them
%   again in the language of the interface.
%
%   The shell calls
%     relabel(P)              after a language switch: every bound text again
%     designChanged(P)        when a design result arrives or goes stale
%     render(P, res, stale)   on the result pages: shows res, or throws when it cannot
%                             (the shell then keeps the result it had)
%     tf = focusField(P, id)  shows the field of input id; false when the page has none
%     shown(P, isShown)       true when the shell opens the tool, false when it leaves it
%   which do nothing here. The page is deleted with its panel; its delete stops the
%   page's timers (a subclass that starts one stops it in its own delete).
%
%   The colors are the window's: RED for errors and findings, GREEN for what passed,
%   AMBER for what is missing or not evaluated, FAINT for a stale result, and
%   HIGHLIGHT_COLOR for a field shown from a warning.

    properties (Constant)
        RED = [0.706 0.137 0.094]           % errors, findings (#b42318)
        GREEN = [0.086 0.475 0.290]         % passed (#16794a)
        AMBER = [0.604 0.404 0]             % missing, not evaluated (#9a6700)
        BLUE = [0.106 0.361 0.659]          % the main button
        INK = [0.114 0.153 0.200]           % text (#1d2733)
        MUTED = [0.357 0.400 0.459]         % secondary text (#5b6675)
        FAINT = [0.478 0.525 0.588]         % captions, a stale result
        WHITE = [1 1 1]
        HIGHLIGHT_COLOR = [1 0.925 0.608]   % a field shown from a warning (#ffec9b)
    end

    properties (SetAccess = protected)
        Id      % the id of the tool
        Root    % the panel the shell gives (BorderType none), in its content area
        Ctx     % the context: the shell, or a stand-in
    end

    properties (Access = private)
        Bindings = struct('h', {}, 'prop', {}, 'text', {})  % texts set by language
        RootGone = []           % deletes the page with its panel
    end

    methods
        function P = Page(parent, ctx, id)
            P.Root = parent;
            P.Ctx = ctx;
            P.Id = id;
            P.RootGone = listener(parent, 'ObjectBeingDestroyed', @(~, ~) delete(P));
        end

        function relabel(P)
            % Every bound text written again in the language of the context.
            lang = language(P.Ctx);
            for b = P.Bindings
                if isvalid(b.h)
                    b.h.(b.prop) = b.text(lang);
                end
            end
        end

        function designChanged(~)
            % A design result arrived or went stale; nothing by default.
        end

        function render(~, ~, ~)
            % A result page shows res (stale or not); nothing by default.
        end

        function tf = focusField(~, ~)
            % The field of an input shown; this page has none.
            tf = false;
        end

        function shown(~, ~)
            % The tool opened (true) or left (false); nothing by default.
        end

        function delete(P)
            if ~isempty(P.RootGone) && isvalid(P.RootGone)
                delete(P.RootGone);
            end
        end
    end

    methods (Access = protected)
        function bind(P, h, prop, fcn)
            % h.(prop) is fcn(lang): written now and again at every relabel.
            P.Bindings(end + 1) = struct('h', h, 'prop', prop, 'text', fcn);
            h.(prop) = fcn(language(P.Ctx));
        end

        function bindText(P, h, prop, key)
            % h.(prop) is the dictionary text key in the language of the interface.
            bind(P, h, prop, @(lang) gbd.ui.str(key, lang));
        end
    end
end
