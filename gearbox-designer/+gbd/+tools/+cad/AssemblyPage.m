classdef AssemblyPage < gbd.tools.cad.CatiaPage
%ASSEMBLYPAGE The page of the tool Assembly (Montaj), cad.assembly.
%   P = gbd.tools.cad.AssemblyPage(parent, ctx)
%   P = gbd.tools.cad.AssemblyPage(parent, ctx, opts)   opts of gbd.tools.cad.CatiaPage; film
%                                                       in the place of gbd.cad.motionVideo
%
%   The files of CATIA made of the parts are the assembly, its exploded view, the assembly whose
%   gears turn and the assembly with its bolts, nuts, washers and pins. These come from the parts
%   catalogue of the user's CATIA; without one the page says so and the other files stand as they
%   are. One button builds the parts that are missing and then these files. Its tabs:
%     Build        the files with what became of each, the room between the parts of the
%                  exploded view, the output folder, the buttons, whether CATIA answers
%     Comparison   what CATIA measured on one of the files against the plan
%                  (gbd.cad.compareProduct); for the assembly also its parts against the
%                  parts list (gbd.cad.compareTree)
%     Places       every part in its place, and how far it goes in the exploded view
%     Constraints  what holds every part, and whether CATIA could set it
%     How to use it
%
%   Besides the methods of gbd.tools.cad.CatiaPage:
%     runInCatia(P)        the parts that are missing, then the files
%     setGap(P, mm)        the room between two parts of the exploded view; [] for the app's
%     takeFilm(P)          a film of the turning gears (gbd.cad.motionVideo)
%     showProduct(P, w)    the comparison of 'normal', 'exploded', 'motion' or 'fasteners'

    properties (SetAccess = private)
        FileTable
        GapField
        GapSource
        ShownProduct
        CompareLabel
        Checks                  % gbd.tools.CheckTable
        PlaceTable
        HoldTable
        HoldLabel
    end

    properties (Constant, Access = private)
        PRODUCTS = {'normal', 'exploded', 'motion'}
    end

    methods
        function P = AssemblyPage(parent, ctx, opts)
            if nargin < 3
                opts = struct();
            end
            P@gbd.tools.cad.CatiaPage(parent, ctx, 'cad.assembly', 'cadrun_assembly_intro', opts);
            if ~isfield(P.Opts, 'film')
                P.Opts.film = @gbd.cad.motionVideo;
            end
            build(P);
            readPlan(P);
        end

        function tf = focusField(P, id)
            tf = strcmp(id, 'gap');
            if tf
                P.Tabs.SelectedTab = P.Tabs.Children(1);
                focus(P.GapField);
            end
        end

        function runInCatia(P)
            S = state(P);
            if isempty(assembly(S))
                say(P, 'error', 'cadrun_assembly_parts');
                return
            end
            if ~isCurrent(S, 'assembly') && ~writeScripts(P)
                return
            end
            working(P, @() runJob(S, jobOptions(P, struct()), P.Opts.run));
            if ~isvalid(P)
                return
            end
            X = stateOf(S, 'fasteners');
            if ~isempty(S.Stopped{1})
                say(P, 'warning', 'cadpages_as_given', S.Stopped);
            elseif all(cellfun(@(w) strcmp(stateOf(S, w), 'pass'), P.PRODUCTS)) && all(strcmp({S.Products.state}, 'pass')) ...
                    && any(strcmp(X, {'none', 'pass', 'no_catalogue', 'gap'}))
                more = {'', ''};
                if strcmp(X, 'no_catalogue')
                    more = strcat(gbd.calc.shared.say('cadrun_fasteners_no_catalogue'), {' '});
                elseif strcmp(X, 'gap')
                    more = strcat(gbd.calc.shared.say('cadrun_fasteners_gap', strjoin(S.Fasteners.absent, ', ')), {' '});
                end
                say(P, 'ok', 'cadrun_assembly_done', more, S.Job.user);
            else
                say(P, 'warning', 'cadrun_assembly_mixed');
            end
            refresh(P);
        end

        function setGap(P, gap)
            if ~isempty(gap) && ~(isfinite(gap) && gap > 0)
                gap = [];
            end
            setGap(state(P), P.Ctx, gap);
            refresh(P);
        end

        function takeFilm(P)
            S = state(P);
            say(P, 'info', 'cadrun_film_running');
            V = [];
            working(P, @() shoot());
            if ~isvalid(P)
                return
            end
            if isempty(V.file)
                say(P, 'warning', 'cadpages_as_given', {V.reason_tr, V.reason_en});
            else
                say(P, 'ok', 'cadrun_film_done', round(V.seconds, 1), round(360 * V.turns, 1), V.file);
            end

            function shoot()
                drawnow
                V = P.Opts.film(S.Job);
            end
        end

        function showProduct(P, which)
            P.ShownProduct.Value = which;
            showChecks(P);
        end
    end

    methods (Access = protected)
        function refresh(P)
            S = state(P);
            lang = language(P.Ctx);
            A = assembly(S);
            shown = P.PRODUCTS;
            if ~isempty(fasteners(S))
                shown{end + 1} = 'fasteners';
            end
            showFiles(P, S, A, shown, lang);
            in = toolInputs(P.Ctx, 'cad.assembly');
            own = isstruct(in) && isfield(in, 'gap');
            walls = S.Plan.layout.walls;
            P.GapField.Value = gbd.cad.rule('explode_gap_ratio') * walls(strcmp({walls.name}, 'front')).z;
            if own
                P.GapField.Value = in.gap;
            end
            keys = {'cadrun_gap_app', 'cadrun_gap_own'};
            P.GapSource.Text = gbd.ui.str(keys{1 + own}, lang);
            P.Buttons.reset.Enable = matlab.lang.OnOffSwitchState(own);
            chosen = P.ShownProduct.Value;
            P.ShownProduct.Items = cellfun(@(w) gbd.ui.str(['cadrun_file_' w], lang), shown, 'UniformOutput', false);
            P.ShownProduct.ItemsData = shown;
            if any(strcmp(chosen, shown))
                P.ShownProduct.Value = chosen;
            end
            showPlaces(P, A, lang);
            showHolds(P, S, A, lang);
            showChecks(P);
            showButtons(P);
        end

        function key = runTip(~)
            key = 'cadrun_assembly_run_tip';
        end

        function showButtons(P)
            showButtons@gbd.tools.cad.CatiaPage(P);
            S = state(P);
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            P.Buttons.film.Enable = on(~P.Busy && answers(P) && isCurrent(S, 'assembly') ...
                && strcmp(stateOf(S, 'motion'), 'pass'));
            P.GapField.Enable = on(~P.Busy);
            if P.Busy
                P.Buttons.reset.Enable = 'off';
            end
        end
    end

    methods (Access = private)
        function build(P)
            [~, g] = tab(P, P.Tabs, 'cadrun_tab_build', {145, 'fit', 'fit', 'fit', 'fit', '1x'});
            P.FileTable = uitable(g, 'RowName', {}, 'FontSize', 12);
            headings(P, P.FileTable, 'cadrun_col_', {'file', 'what', 'catia'});
            P.FileTable.ColumnWidth = {200, '1x', 130};
            r = row(P, g, {'fit', 90, 'fit', 'fit', '1x'});
            h = label(P, r, 'cadrun_gap');
            h.WordWrap = 'off';
            P.GapField = uieditfield(r, 'numeric', 'Limits', [0 Inf], 'ValueDisplayFormat', '%.4g', ...
                'ValueChangedFcn', @(~, e) safely(P, @() setGap(P, e.Value)));
            bindText(P, P.GapField, 'Tooltip', 'cadrun_gap_tip');
            P.GapSource = uilabel(r, 'FontColor', P.FAINT, 'Text', '');
            P.Buttons.reset = button(P, r, 'cadpages_num_reset', 'cadrun_gap_reset_tip', @() setGap(P, []));
            folderRow(P, g);
            linkRow(P, g);
            r = row(P, g, {'fit', 'fit', 'fit', 'fit', '1x'});
            P.Buttons.run = mainButton(P, r, 'cadpages_run', @() runInCatia(P));
            P.Buttons.stop = button(P, r, 'cadpages_stop', 'cadpages_stop_tip', @() stopRun(P));
            P.Buttons.film = button(P, r, 'cadrun_film', 'cadrun_film_tip', @() takeFilm(P));
            P.Buttons.write = button(P, r, 'cadpages_write', 'cadpages_write_tip', @() writeScripts(P));
            uilabel(g, 'Text', '');                     % an empty last row would spread the others

            [~, g] = tab(P, P.Tabs, 'cadrun_tab_compare', {'fit', '1x'});
            r = row(P, g, {230, '1x'});
            P.ShownProduct = uidropdown(r, 'Items', P.PRODUCTS, 'ItemsData', P.PRODUCTS, ...
                'ValueChangedFcn', @(~, ~) safely(P, @() showChecks(P)));
            P.CompareLabel = label(P, r);
            P.Checks = gbd.tools.CheckTable(g);

            [~, g] = tab(P, P.Tabs, 'cadrun_tab_places', {'fit', '1x'});
            label(P, g, 'cadrun_places_intro');
            P.PlaceTable = uitable(g, 'RowName', {}, 'FontSize', 12);
            headings(P, P.PlaceTable, 'cadrun_col_', {'instance', 'part', 'x', 'y', 'z', 'moved'});
            fitColumns(P, P.PlaceTable, P.Tabs, {130, '1x', 90, 90, 90, 190}, {120, 200, 80, 80, 80, 180}, 740);

            [~, g] = tab(P, P.Tabs, 'cadrun_tab_holds', {'fit', '1x'});
            P.HoldLabel = label(P, g);
            P.HoldTable = uitable(g, 'RowName', {}, 'FontSize', 12);
            headings(P, P.HoldTable, 'cadrun_col_', {'instance', 'part', 'hold', 'onto', 'catia'});
            fitColumns(P, P.HoldTable, P.Tabs, {130, '1x', '1x', '1x', 130}, {120, 180, 170, 180, 120}, 770);
            guide(P, P.Tabs, 'cadrun_assembly_guide_');
        end

        function showFiles(P, S, A, shown, lang)
            data = cell(numel(shown), 3);
            colors = struct('pass', P.GREEN, 'finding', P.RED, 'not_evaluated', P.AMBER, 'gap', P.AMBER);
            removeStyle(P.FileTable);
            for k = 1:numel(shown)
                w = shown{k};
                file = '—';
                if isfield(A, w)
                    file = [A.(w).file '.CATProduct'];
                elseif ~isempty(A)
                    file = [fasteners(S).file '.CATProduct'];
                end
                s = 'none';
                if isCurrent(S, 'assembly')
                    s = stateOf(S, w);
                end
                data(k, :) = {file, gbd.ui.str(['cadrun_file_' w '_what'], lang), wordOf(s, lang)};
                if isfield(colors, s)
                    addStyle(P.FileTable, uistyle('FontColor', colors.(s), 'FontWeight', 'bold'), 'cell', [k 3]);
                end
            end
            P.FileTable.Data = data;
        end

        function showPlaces(P, A, lang)
            if isempty(A)
                P.PlaceTable.Data = cell(0, 6);
                return
            end
            names = partNames(state(P).Plan, lang);
            q = A.normal.instances;
            data = cell(numel(q), 6);
            mm = @(x) gbd.ui.fmt(round(x, 2), lang);
            for k = 1:numel(q)
                move = '—';                              % the oil system, not in the exploded view
                if k <= numel(A.exploded.instances)
                    move = strjoin(arrayfun(mm, A.exploded.instances(k).M(10:12) - q(k).M(10:12), ...
                        'UniformOutput', false), ' / ');
                end
                data(k, :) = {q(k).name, names(q(k).partId), mm(q(k).M(10)), mm(q(k).M(11)), mm(q(k).M(12)), move};
            end
            P.PlaceTable.Data = data;
            removeStyle(P.PlaceTable);
            addStyle(P.PlaceTable, uistyle('HorizontalAlignment', 'right'), 'column', 3:6);
        end

        function showHolds(P, S, A, lang)
            removeStyle(P.HoldTable);
            if isempty(A)
                P.HoldTable.Data = cell(0, 5);
                P.HoldLabel.Text = gbd.ui.str('cadrun_assembly_parts', lang);
                return
            end
            names = partNames(S.Plan, lang);
            of = containers.Map({A.normal.instances.name}, {A.normal.instances.partId});
            C = A.normal.constraints;
            c = [];
            if isCurrent(S, 'assembly')
                c = productOf(S, 'normal');
            end
            built = ~isempty(c) && ~gbd.tools.cad.JobState.notBuilt(c);
            bad = {};
            if built
                r = c.rows(startsWith({c.rows.id}, 'constraint_'));
                bad = arrayfun(@(x) extractAfter(x.(['label_' lang]), ': '), r, 'UniformOutput', false);
            end
            data = cell(numel(C), 5);
            red = false(1, numel(C));
            for k = 1:numel(C)
                onto = '—';
                if ~isempty(C(k).b)
                    onto = names(of(extractBefore(C(k).b, '/')));
                end
                key = C(k).type;
                d = round(C(k).value, 2);
                if strcmp(key, 'offset')                 % of the plane of the seat from its own
                    ways = {'ahead', 'level', 'behind'};
                    key = ways{2 + sign(d)};
                end
                hold = gbd.ui.str(['cadrun_hold_' key], lang);
                if any(strcmp(key, {'ahead', 'behind'}))
                    hold = sprintf(hold, gbd.ui.fmt(abs(d), lang));
                end
                word = gbd.ui.str('cadpages_not_built', lang);
                if built
                    red(k) = any(strcmp(bad, C(k).name));
                    keys = {'cadrun_hold_ok', 'cadrun_hold_bad'};
                    word = gbd.ui.str(keys{1 + red(k)}, lang);
                end
                data(k, :) = {C(k).instance, names(of(C(k).instance)), hold, onto, word};
            end
            P.HoldTable.Data = data;
            if any(red)
                addStyle(P.HoldTable, uistyle('FontColor', P.RED, 'FontWeight', 'bold'), 'cell', ...
                    [find(red).', 5 * ones(nnz(red), 1)]);
            end
            text = gbd.ui.str('cadrun_holds_intro', lang);
            if built
                text = [text ' ' gbd.ui.sentence(c.(['text_' lang]), lang)];
            end
            P.HoldLabel.Text = text;
        end

        function showChecks(P)
            S = state(P);
            lang = language(P.Ctx);
            c = productOf(S, P.ShownProduct.Value);
            checks = gbd.calc.check();
            if isempty(c)
                text = gbd.ui.str('cadrun_compare_none', lang);
            elseif ~isCurrent(S, 'assembly')
                text = sprintf(gbd.ui.str('cadpages_compare_other', lang), S.Job.name);
            else
                checks = c.rows;
                text = [gbd.ui.upperFirst(c.(['text_' lang]), lang) '. '];
                if strcmp(P.ShownProduct.Value, 'normal') && ~isempty(S.Tree)
                    checks = [checks, S.Tree.rows(~strcmp({S.Tree.rows.id}, 'report'))];
                    text = [text gbd.ui.upperFirst(S.Tree.(['text_' lang]), lang) '. '];
                end
                text = [text gbd.ui.str('cadrun_compare_how', lang)];
            end
            P.CompareLabel.Text = text;
            update(P.Checks, checks, lang);
        end
    end
end

% ================================================================ local functions

function c = productOf(S, which)
% The comparison of one of the products of the job, [] without one.
ids = struct('normal', 'assembly', 'exploded', 'assembly_exploded', 'motion', 'assembly_motion');
c = [];
if strcmp(which, 'fasteners')
    c = S.Fasteners;
elseif ~isempty(S.Products)
    c = S.Products(strcmp({S.Products.id}, ids.(which)));
end
end

function s = stateOf(S, which)
% The state of a file: that of its comparison, 'none' or 'not_built'; for the one with the bolts
% also 'no_catalogue', and 'gap' when all is well but pieces the catalogue does not have.
c = productOf(S, which);
s = 'none';
if isempty(c)
    return
end
s = c.state;
if isfield(c, 'catalogue') && ~c.catalogue
    s = 'no_catalogue';
elseif gbd.tools.cad.JobState.notBuilt(c)
    s = 'not_built';
elseif isfield(c, 'absent') && ~isempty(c.absent) && all(strcmp({c.rows(~strcmp({c.rows.id}, 'pieces')).state}, 'pass'))
    s = 'gap';
end
end

function s = wordOf(state, lang)
if any(strcmp(state, {'none', 'not_built'}))
    s = gbd.ui.str('cadpages_not_built', lang);
elseif any(strcmp(state, {'no_catalogue', 'gap'}))
    s = gbd.ui.str(['cadrun_state_' state], lang);
else
    s = gbd.ui.str(['page_state_' state], lang);
end
end

function m = partNames(P, lang)
m = containers.Map([{P.parts.id}, {'assembly_oil'}], ...
    [{P.parts.(['name_' lang])}, {gbd.ui.str('cadassembly_name_assembly_oil', lang)}]);
end
