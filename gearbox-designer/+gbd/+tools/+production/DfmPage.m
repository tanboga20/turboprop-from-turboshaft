classdef DfmPage < gbd.tools.production.PartPage
%DFMPAGE The page of the tool Manufacturability (İmalat uygunluğu), production.dfm.
%   P = gbd.tools.production.DfmPage(parent, ctx)
%
%   Whether the parts can be made as they are planned (gbd.prod.dfm). For a part its tab Checks
%   has a line per rule: what is checked, the state, the evidence in a sentence with the value,
%   the limit and its source, and what to do. "All parts" shows instead every warning of the
%   production pages, a card each; a click leads to the part on the page that can change it. The
%   version of the rule file stands under the table.

    properties (SetAccess = private)
        Checks                  % gbd.tools.TextTable of a part
        Warnings                % gbd.tools.WarningTable of all parts
        W                       % what it shows
        Line                    % how to read what stands below it
        Version                 % the line about the rules
    end

    methods
        function P = DfmPage(parent, ctx)
            P@gbd.tools.production.PartPage(parent, ctx, 'production.dfm');
            P.TableName = 'dfm';
            P.HasAll = true;
            P.All = true;
            P.W = gbd.calc.warn();
            g = tab(P, 'prodviews_tab_checks', {'fit', '1x', 'fit'});
            P.Line = label(P, g);
            P.Checks = gbd.tools.TextTable(g, {'main', 'state', 'text', 'text'});
            P.Warnings = gbd.tools.WarningTable(g, @(field) safely(P, @() goTo(P, field)));
            P.Warnings.Table.Layout.Row = 2;        % in the place of the table for all parts
            P.Version = label(P, g);
            P.Version.Layout.Row = 3;
            P.Version.FontColor = P.MUTED;
            commonTabs(P, 'prodviews_dfm', {'supported', 'supported', 'partial', 'unsupported', 'unsupported'});
            readPlan(P);
        end
    end

    methods (Access = protected)
        function [state, head, text] = resultOf(P, it, lang)
            S = gbd.tools.production.ProdState.of(P.Ctx);
            if isempty(it)
                n = numel(warningsOf(S, ''));
                parts = nnz(arrayfun(@(i) ~isempty(warningsOf(S, i.part.id)), S.Q.items));
                text = gbd.ui.str('prodviews_dfm_all_text', lang);
                [state, head] = deal('pass', sprintf(gbd.ui.str('prodviews_dfm_all_good', lang), ...
                    gbd.ui.fmt(numel(S.Q.items), lang)));
                if n > 0
                    state = 'finding';
                    head = sprintf(gbd.ui.str('prodviews_dfm_all_bad', lang), gbd.ui.fmt(parts, lang), gbd.ui.fmt(n, lang));
                end
                return
            end
            states = {it.dfm.state};
            n = [nnz(strcmp(states, 'pass')), nnz(strcmp(states, 'finding')), nnz(strcmp(states, 'not_evaluated'))];
            words = arrayfun(@(x) gbd.ui.fmt(x, lang), n, 'UniformOutput', false);
            text = sprintf(gbd.ui.str('prodviews_dfm_text', lang), words{:});
            if isempty(states)
                [state, head] = deal('not_evaluated', gbd.ui.str('prodviews_dfm_none', lang));
                text = gbd.ui.str('prodviews_dfm_none_text', lang);
                if strcmp(it.mfg, 'bought')
                    [state, head] = deal('pass', gbd.ui.str('prodviews_dfm_bought', lang));
                    text = gbd.ui.str('prodviews_dfm_bought_text', lang);
                end
            elseif n(2) > 0
                [state, head] = deal('finding', sprintf(gbd.ui.str('prodviews_dfm_bad', lang), words{2}));
            elseif n(3) > 0
                [state, head] = deal('not_evaluated', sprintf(gbd.ui.str('prodviews_dfm_open', lang), words{3}));
            else
                [state, head] = deal('pass', gbd.ui.str('prodviews_dfm_good', lang));
            end
        end

        function showPart(P, it, lang)
            S = state(P);
            all = isempty(it);
            lines = {'prodviews_dfm_line', 'prodviews_dfm_line_all'};
            P.Line.Text = gbd.ui.str(lines{1 + all}, lang);
            P.Checks.Component.Visible = matlab.lang.OnOffSwitchState(~all);
            P.Warnings.Table.Visible = matlab.lang.OnOffSwitchState(all);
            if all
                P.W = warningsOf(S, '');
                update(P.Warnings, P.W, lang, @(field) placeOf(field, S, lang));
            else
                C = it.dfm;
                data = cell(numel(C), 4);
                for k = 1:numel(C)
                    c = C(k);
                    todo = '';
                    if strcmp(c.state, 'finding')
                        todo = c.(['action_' lang]);
                    end
                    data(k, :) = {gbd.ui.upperFirst(gbd.ui.prose(c.(['label_' lang]), 'plain'), lang), ...
                        gbd.ui.stateWord(c.state, lang), gbd.ui.prose(c.(['evidence_' lang]), 'plain'), ...
                        gbd.ui.prose(todo, 'plain')};
                end
                heads = cellfun(@(id) gbd.ui.str(['production_col_' id], lang), {'check', 'state', 'evidence', 'action'}, ...
                    'UniformOutput', false);
                show(P.Checks, heads, data, reshape({C.state}, 1, []));
            end
            v = S.Q.versions(strcmp({S.Q.versions.file}, 'dfm'));
            P.Version.Text = sprintf(gbd.ui.str('prodviews_dfm_version', lang), v.version, ...
                gbd.ui.fmt(height(gbd.prod.data('dfm')), lang));
        end
    end
end

function s = placeOf(field, S, lang)
% The part and the page a warning leads to.
t = strsplit(field, '|');
T = gbd.tools.catalog('All');
s = [item(S, t{2}).part.(['name_' lang]) ', ' T(strcmp({T.id}, t{1})).(['title_' lang])];
end
