classdef FeaPage < gbd.tools.Page
%FEAPAGE The page of the tool FEA results (FEA sonuçları), design.fea.
%   P = gbd.tools.design.FeaPage(parent, ctx) is the page of design.fea in parent, the panel
%   the shell gives it, with ctx the shell (or a stand-in). It shows the finite element
%   analyses of a gearbox, whichever engine it is for.
%
%   From the top: the engine, one of the library or the design that is open; the gear layouts
%   as pictures, with the mass of their gearbox, the one the search chose marked, and for a
%   layout without a design the reason; a sentence that sums the analyses up; a card for each
%   analysis (gbd.fea.analyses) with its drawing, the value that decides against its limit,
%   passed, not passed or not evaluated (gbd.fea.verdict) and what that means in one sentence.
%   A card lists its calculations when there are several, one per gear, stage or load; a click
%   on one shows it. "Bütün ayrıntıları aç" opens the page of the analysis with the values and
%   the result of this gearbox.
%
%   The results of the library engines come with the app (gbd.fea.library). Those of the open
%   design are found by what they were calculated from (gbd.fea.Store): a result that exists
%   is shown at once, for a missing one the card has a button that says how long it takes. A
%   calculation runs with a progress dialog in a visible window; its stop button takes effect
%   between two meshes, and what is finished is kept. An analysis that needs a toolbox this
%   computer does not have says so in place of its button.
%
%   Besides the methods of gbd.tools.Page:
%     chooseEngine(P, id)      an engine of the example list chosen, '' for the open design
%     chooseLayout(P, arch)    a layout chosen, M0 to M4
%     showCase(P, analysis, k) calculation k of an analysis shown on its card
%     calculate(P, analysis)   the missing calculations of an analysis made, all of them
%                              again when none is missing; '' for the missing ones of all
%     openAnalysis(P, analysis)   the page of the analysis with the values of the
%                              calculation its card shows

    properties (SetAccess = private)
        EngineList              % the engine whose gearbox is shown
        Message                 % what happened last, or why there is nothing to show
        Layouts                 % gbd.tools.HtmlPart: the layouts as cards
        Results                 % gbd.tools.HtmlPart: the analyses as cards
        Engine = ''             % the engine shown, '' for the open design
        Arch = ''               % the layout shown, '' for none
        List                    % the layouts (gbd.fea.layoutsOf)
        Cases = struct()        % per analysis the calculations of this gearbox (gbd.fea.casesOf)
        Found = struct()        % per analysis their results, a cell with [] for a missing one
        Case = struct()         % per analysis the calculation its card shows
    end

    properties
        StopFcn = @() false     % stops a calculation besides the dialog (tests replace it)
    end

    properties (Access = private)
        Store                   % gbd.fea.Store
        Dialog = []             % the progress dialog of a calculation
        Busy = false
        Made = {}               % the result of the design the cases were made for, and per layout the cases
        MessageFcn = []         % the message as a function of the language
        Failed = struct()       % per analysis why its calculations could not be listed, {tr, en}
    end

    methods
        function P = FeaPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.fea');
            folders = feaFolders(ctx);
            P.Store = gbd.fea.Store(folders{:});
            % The parts stand in a grid of their own inside the one that scrolls: in a grid that
            % scrolls itself they keep the width they had before the scroll bar took its place.
            around = uigridlayout(parent, [2 1], 'RowHeight', {'fit', '1x'}, 'Padding', [0 0 0 0], ...
                'BackgroundColor', P.WHITE, 'Scrollable', 'on');
            g = place(uigridlayout(around, [5 2], 'RowHeight', {'fit', 'fit', 'fit', 24, 24}, ...
                'ColumnWidth', {'fit', '1x'}, 'Padding', [14 12 14 14], 'RowSpacing', 9, ...
                'ColumnSpacing', 10, 'BackgroundColor', P.WHITE), 1, 1);
            lead = place(uilabel(g, 'WordWrap', 'on', 'FontSize', 13, 'FontColor', P.MUTED), 1, [1 2]);
            bindText(P, lead, 'Text', 'fea_lead');
            h = place(uilabel(g, 'FontSize', 13, 'FontWeight', 'bold', 'FontColor', P.INK), 2, 1);
            bindText(P, h, 'Text', 'fea_engine');
            row = place(uigridlayout(g, [1 2], 'RowHeight', {'fit'}, 'ColumnWidth', {360, '1x'}, 'Padding', 0, ...
                'BackgroundColor', P.WHITE), 2, 2);
            P.EngineList = place(uidropdown(row, 'FontSize', 13, 'ValueChangedFcn', ...
                @(h, ~) guarded(P, @() chooseEngine(P, h.Value))), 1, 1);
            bindText(P, P.EngineList, 'Tooltip', 'fea_tip_engine');
            P.Message = place(uilabel(g, 'WordWrap', 'on', 'FontSize', 13, 'Text', ''), 3, [1 2]);
            P.Layouts = gbd.tools.HtmlPart(g, @(name) pressed(P, name));
            place(P.Layouts.Component, 4, [1 2]);
            P.Results = gbd.tools.HtmlPart(g, @(name) pressed(P, name));
            place(P.Results.Component, 5, [1 2]);
            P.List = gbd.fea.layoutsOf(struct('candidates', []));
            P.Engine = firstEngine(P);
            take(P);
            showAll(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showAll(P);
        end

        function designChanged(P)
            % The open design is another one now: its own results, if there are any.
            showEngines(P);
            if isempty(P.Engine) && ~P.Busy
                take(P);
                showAll(P);
            end
        end

        function shown(P, tf)
            % The page comes to the front: the open design may have changed since.
            if tf && isempty(P.Engine)
                designChanged(P);
            end
        end

        function chooseEngine(P, id)
            P.Engine = char(id);
            P.Arch = '';
            P.MessageFcn = [];
            take(P);
            showAll(P);
        end

        function chooseLayout(P, arch)
            P.Arch = char(arch);
            P.MessageFcn = [];
            take(P);
            showAll(P);
        end

        function showCase(P, analysis, k)
            P.Case.(analysis) = k;
            showResults(P);
        end

        function calculate(P, analysis)
            todo = missing(P, analysis);
            if isempty(todo) && ~isempty(analysis)      % all are there: made again
                todo = arrayfun(@(k) {analysis, k}, 1:numel(P.Cases.(analysis)), 'UniformOutput', false);
            end
            if isempty(todo) || P.Busy
                return
            end
            P.Busy = true;
            P.Dialog = progressDialog(P);
            closer = onCleanup(@() finish(P));
            [done, K] = deal(0, numel(todo));
            for k = 1:K
                [id, j] = todo{k}{:};
                c = P.Cases.(id)(j);
                gbd.calc.shared.pace(@(m, n) onProgress(P, k, K, c, m, n));
                try
                    stop = onProgress(P, k, K, c, 0, 1);
                    if ~stop
                        r = gbd.fea.compute(rmfield(c, setdiff(fieldnames(c), fieldnames(blankCase()))));
                    end
                catch err
                    stop = strcmp(err.identifier, 'gbd:stopped');
                    if ~stop
                        if isvalid(P)
                            reportError(P.Ctx, err);
                            tell(P, 'fea_failed', {c.label_tr, c.label_en}, err.message);
                        end
                        return
                    end
                end
                if ~isvalid(P)
                    return
                end
                if stop
                    tell(P, 'fea_stopped', done);
                    return
                end
                r.arch = P.Arch;
                keep(P.Store, r);
                P.Found.(id){j} = find(P.Store, r.key);
                done = done + 1;
            end
            tell(P, 'fea_done', done);
        end

        function openAnalysis(P, analysis)
            % The page of an analysis with the inputs of the calculation its card shows and,
            % when there is one, its result.
            C = P.Cases.(analysis);
            if isempty(C)
                return
            end
            [k, r] = shownCase(P, analysis);
            given = struct('in', C(k).in, 'titles', C(k).titles, 'out', [], ...
                'design', {join2(gearboxName(P), ': ', labelOf(C(k)))});
            if ~isempty(r)
                given.out = gbd.fea.resultOf(r);
            end
            openTool(P.Ctx, gbd.fea.analyses(analysis).tool, given);
        end

        function B = document(P)
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.fea(gearbox(P));
            end
        end

        function D = datasets(P)
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.fea(gearbox(P));
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = '';
            if ~any(structfun(@(R) any(~cellfun(@isempty, R)), P.Found))
                id = 'fea_export_none';
            end
        end

        function G = gearbox(P)
            % The gearbox shown, for the report: its name, its layout and the results at hand.
            L = P.List(strcmp({P.List.arch}, P.Arch));
            G = struct('name', {gearboxName(P)}, 'arch', P.Arch, 'mass', L.mass, 'ratio', L.ratio, 'compared', ...
                {{'', ''}}, 'cases', P.Cases, 'found', P.Found);
            if L.compared
                G.compared = {L.reason_tr, L.reason_en};
            end
        end
    end

    methods (Access = private)
        function id = firstEngine(P)
            % The page opens with the open design; without one, with the first of the list.
            id = '';
            if isempty(P.List) && ~hasDesign(P)
                ids = engineIds();
                id = ids{1};
            end
        end

        function tf = hasDesign(P)
            res = designResult(P.Ctx);
            tf = ~isempty(res) && isfield(res, 'candidates') && any(arrayfun(@(c) ~isempty(c.R), res.candidates));
        end

        function take(P)
            % The layouts of the engine, the calculations of the layout and their results.
            res = [];
            if isempty(P.Engine)
                P.List = gbd.fea.layoutsOf(struct('candidates', []));
                res = designResult(P.Ctx);
                if ~isempty(res) && isfield(res, 'candidates')
                    P.List = gbd.fea.layoutsOf(res);
                    [P.List.compared] = deal(false);
                end
            else
                [R, P.List] = engine(P.Store, P.Engine);
            end
            if ~any(strcmp({P.List.arch}, P.Arch))
                P.Arch = [P.List([P.List.chosen]).arch];
                if isempty(P.Arch)
                    P.Arch = [P.List(find([P.List.ok], 1)).arch];
                end
            end
            [P.Cases, P.Found, P.Case, P.Failed] = deal(struct());
            ok = any([P.List(strcmp({P.List.arch}, P.Arch)).ok]);
            for A = gbd.fea.analyses()
                C = blankCase();
                C = C([]);
                if ok && isempty(P.Engine)
                    C = casesFor(P, res, A.id);
                elseif ok
                    C = R(strcmp({R.arch}, P.Arch) & strcmp({R.analysis}, A.id));
                end
                P.Cases.(A.id) = C;
                P.Found.(A.id) = arrayfun(@(c) find(P.Store, c.key), C, 'UniformOutput', false);
            end
            notify(P, 'ExportsChanged');
        end

        function C = casesFor(P, res, id)
            % The calculations of a layout of the open design, listed once per design: the
            % loads on the housing take a few seconds.
            if isempty(P.Made) || ~isequaln(P.Made{1}, mark(res))
                P.Made = {mark(res), struct()};
            end
            name = [P.Arch '_' id];
            if ~isfield(P.Made{2}, name)
                try
                    P.Made{2}.(name) = {gbd.fea.casesOf(gbd.fea.designOf(res, P.Arch), id), ''};
                catch err
                    C = blankCase();
                    P.Made{2}.(name) = {C([]), err.message};
                end
            end
            C = P.Made{2}.(name){1};
            if ~isempty(P.Made{2}.(name){2})
                P.Failed.(id) = P.Made{2}.(name){2};
            end
        end

        function todo = missing(P, analysis)
            % The calculations without a result that this computer can make, {analysis, k} each.
            todo = {};
            for A = gbd.fea.analyses()
                if (isempty(analysis) || strcmp(analysis, A.id)) && canMake(A)
                    for k = find(cellfun(@isempty, P.Found.(A.id)))
                        todo{end + 1} = {A.id, k}; %#ok<AGROW>
                    end
                end
            end
        end

        function [k, r] = shownCase(P, analysis)
            % The calculation the card shows: the one chosen, else the one that decides.
            F = P.Found.(analysis);
            there = find(~cellfun(@isempty, F));
            if isfield(P.Case, analysis)
                k = P.Case.(analysis);
            elseif isempty(there)
                k = 1;
            else
                V = gbd.fea.verdict([F{there}], false);
                k = there(V.k);
            end
            r = F{k};
        end

        function t = gearboxName(P)
            % The gearbox in words, {tr, en}: its engine and its layout.
            t = cell(1, 2);
            langs = {'tr', 'en'};
            for j = 1:2
                t{j} = sprintf(gbd.ui.str('fea_gearbox', langs{j}), engineName(P, langs{j}), P.Arch);
            end
        end

        function s = engineName(P, lang)
            id = P.Engine;
            if isempty(id)
                s = gbd.ui.str('fea_open_design', lang);
                res = designResult(P.Ctx);
                if ~isempty(res) && isfield(res, 'params') && isfield(res.params, 'engine_id')
                    s = gbd.ui.choiceName('engine_id', char(res.params.engine_id), lang);
                end
            else
                s = exampleName(id, lang);
            end
        end

        % ---------------------------------------------------------------- what is shown

        function showAll(P)
            showEngines(P);
            showMessage(P);
            showLayouts(P);
            showResults(P);
        end

        function showEngines(P)
            lang = language(P.Ctx);
            ids = engineIds();
            own = gbd.ui.str('fea_engine_open', lang);
            if hasDesign(P)
                res = designResult(P.Ctx);
                own = [own ': ' strrep(gbd.ui.choiceName('engine_id', char(res.params.engine_id), lang), newline, ' ')];
            end
            P.EngineList.ItemsData = [{''}, ids];
            P.EngineList.Items = [{own}, cellfun(@(id) exampleName(id, lang), ids, 'UniformOutput', false)];
            P.EngineList.Value = P.Engine;
        end

        function showMessage(P)
            lang = language(P.Ctx);
            text = '';
            color = P.MUTED;
            if ~isempty(P.MessageFcn)
                text = P.MessageFcn(lang);
            elseif isempty(P.Engine) && isempty(P.List)
                text = gbd.ui.str('fea_no_design', lang);
                color = P.AMBER;
            elseif isempty(P.Engine) && designStale(P.Ctx)
                text = gbd.ui.str('fea_stale', lang);
                color = P.AMBER;
            end
            P.Message.Text = text;
            P.Message.FontColor = color;
            P.Message.Visible = ~isempty(text);
            P.Message.Parent.RowHeight{3} = 'fit';
            if isempty(text)
                P.Message.Parent.RowHeight{3} = 0;
            end
        end

        function showLayouts(P)
            lang = language(P.Ctx);
            T = @(id) gbd.ui.str(['fea_' id], lang);
            s = '';
            K = gbd.ui.choiceCards('architecture');
            for L = P.List
                on = strcmp(L.arch, P.Arch);
                drawing = K.options(strcmp({K.options.value}, L.arch)).drawing;
                tag = '';
                if L.chosen
                    tag = ['<span class="tag best">' esc(T('layout_chosen')) '</span>'];
                elseif L.compared
                    tag = ['<span class="tag">' esc(T('layout_compared')) '</span>'];
                end
                under = ['<span class="muted">' esc(T(pick(isempty(L.left), 'layout_none', 'layout_left'))) '</span>'];
                if L.ok
                    under = sprintf(T('layout_mass'), number(L.mass, lang, 4), number(L.ratio, lang, 4));
                end
                s = [s sprintf(['<div class="layout%s%s" data-click="layout:%s" tabindex="0" role="button" aria-pressed="%s">' ...
                    '<img alt="" src="%s"><div class="name">%s</div><div>%s</div>%s</div>'], ...
                    pick(on, ' on', ''), pick(L.ok, '', ' none'), L.arch, pick(on, 'true', 'false'), ...
                    gbd.ui.choiceCards('architecture', drawing), esc(gbd.ui.choiceName('architecture', L.arch, lang)), under, tag)]; %#ok<AGROW>
            end
            if ~isempty(s)
                s = ['<h2>' esc(T('layout')) '</h2><div class="layouts">' s '</div>'];
            end
            show(P.Layouts, s, css(), @(w) 40 + 215 * ceil(5 / max(1, floor(w / 190))) * ~isempty(s));
        end

        function showResults(P)
            lang = language(P.Ctx);
            T = @(id) gbd.ui.str(['fea_' id], lang);
            L = P.List(strcmp({P.List.arch}, P.Arch));
            if isempty(L)
                show(P.Results, '', css(), @(w) 24);
                return
            end
            if ~L.ok
                s = sprintf('<h2>%s</h2><p>%s</p>', ...
                    esc(sprintf(T(pick(isempty(L.left), 'none_title', 'left_title')), P.Arch)), words(L.(['reason_' lang])));
                if strcmp(L.left, 'choice')
                    s = [s '<p>' esc(T('left_do')) '</p>'];
                end
                show(P.Results, s, css(), @(w) 110 + 20 * ceil(numel(L.(['reason_' lang])) * 7 / w));
                return
            end
            [cards, states] = deal('', {});
            for A = gbd.fea.analyses()
                [s, state] = card(P, A, lang);
                cards = [cards s]; %#ok<AGROW>
                states{end + 1} = state; %#ok<AGROW>
            end
            name = gearboxName(P);
            s = ['<h2>' esc(name{1 + strcmp(lang, 'en')}) '</h2><p>' esc(summary(states, lang)) '</p>'];
            if L.compared
                s = [s '<p>' words(sprintf(T('compared'), L.(['reason_' lang]))) '</p>'];
            end
            if ~L.chosen                            % its design is the one the search found
                t = {T('unsettled')};
                if ~L.compared
                    t{end + 1} = T('unsettled_want');
                    if ~isempty(P.Engine)
                        t{end + 1} = T('unsettled_load');
                    end
                    t{end + 1} = T('unsettled_do');
                end
                s = [s '<p>' esc(strjoin(t, ' ')) '</p>'];
            end
            todo = missing(P, '');
            if numel(todo) > 1
                s = [s '<p>' button('calc:', sprintf(T('calculate_all'), timeOf(P, todo, lang)), true) '</p>'];
            end
            show(P.Results, [s '<div class="cards">' cards '</div>'], css(), ...
                @(w) 110 + 560 * ceil(numel(states) / max(1, floor(w / 370))));
        end

        function [s, state] = card(P, A, lang)
            % The card of one analysis and its state: pass, finding, not_evaluated, no_values,
            % missing or absent.
            T = @(id) gbd.ui.str(['fea_' id], lang);
            [C, F] = deal(P.Cases.(A.id), P.Found.(A.id));
            there = find(~cellfun(@isempty, F));
            head = ['<h3>' esc(T(['name_' A.id])) '%s</h3><p class="muted">' esc(T(['what_' A.id])) '</p>'];
            if isempty(C)
                state = 'absent';
                why = esc(T('absent'));
                if isfield(P.Failed, A.id)
                    state = 'missing';
                    why = esc(sprintf(T('cannot_list'), P.Failed.(A.id)));
                elseif strcmp(A.id, 'carrierfea')
                    why = esc(T('absent_carrierfea'));
                end
                s = ['<div class="acard">' sprintf(head, '') '<p>' why '</p></div>'];
                return
            end
            [k, r] = shownCase(P, A.id);
            parts = {};
            if isempty(there)
                state = 'missing';
                parts{end + 1} = ['<p>' esc(T('missing')) '</p>'];
                title = sprintf(head, '');
            else
                V = gbd.fea.verdict([F{there}], false);
                state = V.state;
                if isUnknown(F{there(1)})
                    state = 'no_values';
                end
                title = sprintf(head, chip(state, lang));
                if isempty(r)
                    parts{end + 1} = ['<p>' esc(T('missing_case')) '</p>'];
                else
                    parts{end + 1} = resultHtml(r, A.id, lang);
                end
            end
            if numel(C) > 1
                parts{end + 1} = caseList(A.id, C, F, k, lang);
            end
            tools = button(['open:' A.id], T('open'), false);
            todo = missing(P, A.id);
            if ~canMake(A)
                t = gbd.calc.shared.toolbox(A.needs);
                parts{end + 1} = ['<p class="muted">' esc(sprintf(T('no_toolbox'), t.name)) '</p>'];
            elseif isempty(todo) && isUnknown(r)
                parts{end + 1} = ['<p>' esc(sprintf(T('unknown_do'), T('open'))) '</p>'];
            elseif isempty(todo)
                all = arrayfun(@(j) {A.id, j}, 1:numel(C), 'UniformOutput', false);
                tools = [tools button(['calc:' A.id], sprintf(T('calculate_again'), timeOf(P, all, lang)), false)];
            else
                tools = [tools button(['calc:' A.id], sprintf(T('calculate'), timeOf(P, todo, lang)), true)];
            end
            if ~isempty(r) && ~isUnknown(r)
                parts{end + 1} = ['<p class="from">' esc(T(['from_' r.from])) '</p>'];
            end
            s = ['<div class="acard">' title parts{:} '<div class="tools">' tools '</div></div>'];
        end

        function s = timeOf(P, todo, lang)
            % About how long the calculations take, in words.
            t = sum(cellfun(@(c) secondsOf(P.Store, c{1}), todo), 'omitnan');
            if ~(t > 0)
                s = gbd.ui.str('fea_time_unknown', lang);
            elseif t < 55
                s = sprintf(gbd.ui.str('fea_time_seconds', lang), max(5, 5 * ceil(t / 5)));
            else
                s = sprintf(gbd.ui.str('fea_time_minutes', lang), ceil(t / 60));
            end
        end

        % ---------------------------------------------------------------- what is pressed

        function pressed(P, name)
            t = regexp(name, '^(\w+):(\w*):?(\d*)$', 'tokens', 'once');
            if isempty(t) || P.Busy
                return
            end
            switch t{1}
                case 'layout'
                    guarded(P, @() chooseLayout(P, t{2}));
                case 'case'
                    guarded(P, @() showCase(P, t{2}, str2double(t{3})));
                case 'calc'
                    guarded(P, @() calculate(P, t{2}));
                case 'open'
                    guarded(P, @() openAnalysis(P, t{2}));
            end
        end

        function guarded(P, f)
            % An action of the user: an unexpected error goes to the shell, not to the console.
            try
                f();
            catch err
                if isvalid(P)
                    reportError(P.Ctx, err);
                    tell(P, 'fea_error', err.message);
                end
            end
        end

        function tell(P, key, varargin)
            % A message in both languages; an argument may be {tr, en}.
            t = gbd.calc.shared.say(key, varargin{:});
            P.MessageFcn = @(lang) t{1 + strcmp(lang, 'en')};
            showMessage(P);
        end

        function dlg = progressDialog(P)
            % The dialog of a calculation with its stop button; none in a hidden window.
            dlg = [];
            fig = ancestor(P.Root, 'figure');
            if strcmp(fig.Visible, 'on')
                lang = language(P.Ctx);
                dlg = uiprogressdlg(fig, 'Title', gbd.ui.str('fea_progress_title', lang), 'Cancelable', 'on', ...
                    'CancelText', gbd.ui.str('fea_stop', lang));
            end
        end

        function stop = onProgress(P, k, K, c, m, n)
            % Before mesh m of n of calculation k of K: true to stop.
            drawnow;                                % a press of the stop button is taken here
            stop = ~isvalid(P);
            if stop
                return
            end
            stop = P.StopFcn() || (~isempty(P.Dialog) && (~isvalid(P.Dialog) || P.Dialog.CancelRequested));
            if stop
                return
            end
            lang = language(P.Ctx);
            s = sprintf(gbd.ui.str('fea_progress', lang), k, K, gbd.ui.str(['fea_name_' c.analysis], lang), ...
                c.(['label_' lang]));
            setStatus(P.Ctx, s, 'info');
            if ~isempty(P.Dialog)
                P.Dialog.Message = {s, gbd.ui.str('fea_progress_note', lang)};
                P.Dialog.Value = min(1, (k - 1 + max(0, m - 1) / n) / K);
            end
        end

        function finish(P)
            gbd.calc.shared.pace([]);
            if ~isvalid(P)
                return
            end
            if ~isempty(P.Dialog) && isvalid(P.Dialog)
                close(P.Dialog);
            end
            P.Dialog = [];
            P.Busy = false;
            setStatus(P.Ctx, '', 'info');
            notify(P, 'ExportsChanged');
            showMessage(P);
            showResults(P);
        end
    end
end

% ================================================================ local functions

function h = place(h, row, column)
h.Layout.Row = row;
h.Layout.Column = column;
end

function c = blankCase()
c = struct('analysis', '', 'part', 0, 'label_tr', '', 'label_en', '', 'in', [], 'titles', [], 'key', '');
end

function m = mark(res)
% What tells one calculated design from another.
m = {res.params, res.arch, {res.candidates.code}, [res.candidates.mass]};
end

function tf = canMake(A)
tf = isempty(A.needs) || gbd.calc.shared.toolbox(A.needs).ok;
end

function tf = isUnknown(r)
% A result that misses values the app does not have: the same inputs give it again.
t = {''};
if ~isempty(r)
    t = gbd.fea.unknown(r);
end
tf = ~isempty(t{1});
end

function ids = engineIds()
% The engines of the example list, in its order.
E = gbd.lib.examples();
ids = reshape(cellstr(unique(E.example(E.param == "name_tr"), 'stable')), 1, []);
end

function s = exampleName(id, lang)
E = gbd.lib.examples();
s = char(E.value(E.example == id & E.param == ['name_' lang]));
end

function t = labelOf(c)
t = {c.label_tr, c.label_en};
end

function t = join2(a, between, b)
t = {[a{1} between b{1}], [a{2} between b{2}]};
end

function s = summary(states, lang)
% How the analyses ended, in one sentence per kind.
s = {};
for kind = {'pass', 'finding', 'not_evaluated', 'no_values', 'missing'}
    n = nnz(strcmp(states, kind{1}));
    if n > 0
        s{end + 1} = sprintf(gbd.ui.str(['fea_sum_' kind{1}], lang), n); %#ok<AGROW>
    end
end
s = strjoin(s, ' ');
end

function s = resultHtml(r, id, lang)
% One calculation: its drawing, the value that decides, its limit and what it means.
T = @(key) gbd.ui.str(['fea_' key], lang);
V = gbd.fea.verdict(r);
s = '';
if ~isempty(r.picture)
    q = r.picture.(lang);
    s = sprintf(['<img class="field" data-click="open:%s" alt="%s" src="data:image/png;base64,%s">' ...
        '<p class="from">%s</p>'], id, esc(q.title), matlab.net.base64encode(q.png), esc(q.title));
end
c = V.check;
if isempty(c)
    return
end
cause = gbd.ui.resultCause(r.out);
if ~isempty(c.value) && ~isnan(c.value)
    limit = '';
    if ~isempty(c.limit) && ~isnan(c.limit)
        limit = sprintf(T(pick(V.atLeast, 'at_least', 'at_most')), ...
            gbd.ui.valueText(c.limit, lang, 'Cause', cause, 'Unit', c.unit, 'Significant', 3));
    end
    s = [s sprintf('<p class="muted">%s</p><div class="line"><b class="v_%s">%s</b><span>%s</span></div>', ...
        words(sprintf(T('check'), nameOf(c, lang))), c.state, ...
        esc(gbd.ui.valueText(c.value, lang, 'Cause', cause, 'Unit', c.unit, 'Significant', 3)), esc(limit))];
    if isfinite(V.use)
        s = [s sprintf('<div class="bar" title="%s"><i class="b_%s" style="width:%.0f%%"></i></div>', ...
            esc(sprintf(T('use'), number(100 * V.use, lang, 3))), c.state, min(100, 100 * V.use))];
    end
end
s = [s '<p>' words(V.(['meaning_' lang])) '</p>'];
if V.open > 0 && ~strcmp(c.state, 'not_evaluated')
    open = {V.(['why_' lang]), V.open};
    s = [s '<p class="muted">' words(sprintf(T(pick(V.open == 1, 'open_one', 'open_more')), open{1:min(2, V.open)})) '</p>'];
end
end

function s = nameOf(c, lang)
% What a check measures. Where the name of the check on its own page is already the good
% result ("the two methods are close"), this page has a name that fits a bad result too.
if any(strcmp(c.id, {'root_difference', 'tilt_share', 'mesh_tilt', 'mesh_convergence', 'resonance'}))
    s = gbd.ui.str(['fea_check_' c.id], lang);
else
    s = c.(['label_' lang]);
end
end

function s = caseList(id, C, F, k, lang)
% The calculations of an analysis, one line each: its state, its name and how much of the
% limit it uses, or that it is below the value it must reach.
s = ['<div class="cases"><div class="muted">' esc(sprintf(gbd.ui.str('fea_cases', lang), numel(C))) '</div>'];
for j = 1:numel(C)
    [state, use] = deal('missing', '');
    if ~isempty(F{j})
        V = gbd.fea.verdict(F{j}, false);
        state = V.state;
        if V.atLeast && strcmp(state, 'finding')
            use = gbd.ui.str('fea_below', lang);    % a share says nothing below a lower limit
        elseif isfinite(V.use)
            use = sprintf(gbd.ui.str('fea_per_cent', lang), number(round(100 * V.use), lang, 5));
        end
    end
    s = [s sprintf(['<div class="case%s" data-click="case:%s:%d" tabindex="0" role="button">' ...
        '<i class="dot d_%s"></i><span>%s</span><span class="use">%s</span></div>'], ...
        pick(j == k, ' on', ''), id, j, state, words(C(j).(['label_' lang])), use)]; %#ok<AGROW>
end
s = [s '</div>'];
end

function s = number(x, lang, n)
s = gbd.ui.fmt(x, lang, 'Significant', n);
end

function s = chip(state, lang)
s = sprintf('<span class="chip %s">%s</span>', strrep(state, 'no_values', 'not_evaluated'), esc(gbd.ui.str(['fea_state_' state], lang)));
end

function s = button(name, text, main)
s = sprintf('<span class="button%s" data-click="%s" tabindex="0" role="button">%s</span>', pick(main, ' main', ''), name, esc(text));
end

function s = pick(tf, a, b)
s = b;
if tf
    s = a;
end
end

function s = words(text)
% A text of the calculators with its symbols typeset.
s = gbd.ui.prose(text, 'html');
end

function s = esc(s)
s = strrep(strrep(strrep(strrep(char(s), '&', '&amp;'), '<', '&lt;'), '>', '&gt;'), '"', '&quot;');
end

function s = css()
s = ['h2{font-size:15px;margin:4px 0 6px}h3{font-size:14px;margin:0 0 2px;display:flex;gap:8px;align-items:center;' ...
    'justify-content:space-between}p{margin:4px 0}' ...
    '.layouts{display:grid;gap:9px;grid-template-columns:repeat(auto-fill,minmax(165px,1fr))}' ...
    '.layout{border:1px solid #cfd6df;border-radius:8px;padding:7px 9px 9px;cursor:pointer;background:#fff}' ...
    '.layout:hover{border-color:#1b5ca8}.layout.on{border-color:#1b5ca8;box-shadow:0 0 0 1px #1b5ca8;background:#f3f8fe}' ...
    '.layout img{display:block;width:100%;aspect-ratio:8/5}.layout.none img{opacity:.35}' ...
    '.name{font-weight:600;margin:4px 0 2px}' ...
    '.tag{display:inline-block;margin-top:4px;padding:1px 7px;border-radius:9px;background:#eef1f5;color:#3c4858;font-size:12px}' ...
    '.tag.best{background:#e3eefb;color:#1b5ca8}' ...
    '.cards{display:grid;gap:12px;grid-template-columns:repeat(auto-fill,minmax(min(100%,350px),1fr));align-items:start;margin-top:8px}' ...
    '.acard{border:1px solid #cfd6df;border-radius:9px;padding:10px 12px 12px;background:#fff}' ...
    '.field{display:block;width:100%;margin:6px 0 2px;cursor:pointer}' ...
    '.chip{font-size:12px;font-weight:600;padding:1px 9px;border-radius:10px;white-space:nowrap}' ...
    '.line{display:flex;flex-wrap:wrap;gap:2px 8px;align-items:baseline;margin-top:4px}.line b{font-size:16px}' ...
    '.v_pass{color:#16794a}.v_finding{color:#b42318}.v_not_evaluated{color:#9a6700}' ...
    '.bar{height:6px;border-radius:3px;background:#e6eaef;margin:4px 0 6px;overflow:hidden}.bar i{display:block;height:100%}' ...
    '.b_pass{background:#2f9e67}.b_finding{background:#d0392b}' ...
    '.cases{margin:6px 0;border-top:1px solid #e6eaef;padding-top:5px}' ...
    '.case{display:flex;gap:7px;align-items:center;padding:3px 5px;border-radius:5px;cursor:pointer}' ...
    '.case:hover{background:#f3f6fa}.case.on{background:#e3eefb}.case .use{margin-left:auto;color:#5b6675;white-space:nowrap}' ...
    '.dot{flex:none;width:9px;height:9px;border-radius:50%;background:#b9c1cb}.d_pass{background:#2f9e67}' ...
    '.d_finding{background:#d0392b}.d_not_evaluated{background:#d79b16}' ...
    '.tools{display:flex;flex-wrap:wrap;gap:7px;margin-top:8px}' ...
    '.button{display:inline-block;padding:5px 12px;border:1px solid #1b5ca8;border-radius:6px;color:#1b5ca8;font-weight:600;cursor:pointer;background:#fff}' ...
    '.button:hover{background:#f3f8fe}.button.main{background:#1b5ca8;color:#fff}.button.main:hover{background:#174d8c}' ...
    '.from{color:#5b6675;font-size:12px}'];
end
