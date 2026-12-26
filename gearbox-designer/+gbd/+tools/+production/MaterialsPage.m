classdef MaterialsPage < gbd.tools.production.PartPage
%MATERIALSPAGE The page of the tool Material catalogue (Malzeme kataloğu), production.materials.
%   P = gbd.tools.production.MaterialsPage(parent, ctx)
%
%   The materials of the catalogue (gbd.prod.grade) and the one of the part chosen. Its tabs:
%     Materials        the grades with their strength and hardness; the search takes any of
%                      their names or numbers (gbd.prod.findGrade). Below the table everything
%                      about the grade chosen, whether it suits the part (gbd.prod.gradeChecks)
%                      and the button that gives it to the part
%     Heat treatment   what the material of the part asks for: the checks of gbd.prod.heat,
%                      each with its reason
%   and the common ones.
%
%   Besides the methods of gbd.tools.production.PartPage:
%     search(P, text)       the grades this name stands for, all for ''
%     showGrade(P, id)      a grade below the table
%     useGrade(P)           the grade shown for the part chosen
%     useDefault(P)         the material of the rules for this part

    properties (SetAccess = private)
        SearchField
        SearchNote              % what the search found
        GradeTable
        GradeIds = {}           % the grade of each row
        Shown = ''              % the grade shown below
        Detail                  % gbd.tools.HtmlPart
        DetailText = {}         % its texts: names, condition, note, suits, source
        HeatLine
        HeatChecks              % gbd.tools.CheckTable
    end

    properties (Access = private)
        ShownFor = ''           % the part and its material the grade was opened for
        KeptFor = {}            % the part and the design the warnings below belong to
        Kept                    % containers.Map of gbd.prod.gradeChecks by grade
    end

    properties (Constant, Access = private)
        COLUMNS = {'grade', 'use', 'heat', 'Rm', 'case', 'core', 'Tmax'}
    end

    methods
        function P = MaterialsPage(parent, ctx)
            P@gbd.tools.production.PartPage(parent, ctx, 'production.materials');
            P.TableName = 'materials';
            P.OWN = {'grades'};
            g = tab(P, 'prodoutput_tab_grades', {'fit', 245, 'fit', 120});
            g.Scrollable = 'on';                    % the table, its button and what it says scroll
            r = row(P, g, {'fit', 180, '1x'});
            h = label(P, r, 'prodoutput_mat_search');
            h.WordWrap = 'off';
            P.SearchField = uieditfield(r, 'text', 'ValueChangingFcn', @(~, e) safely(P, @() search(P, e.Value)));
            bindText(P, P.SearchField, 'Placeholder', 'prodoutput_mat_search_hint');
            P.SearchNote = label(P, r);
            P.SearchNote.FontColor = P.MUTED;
            P.GradeTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', 'Multiselect', 'off', ...
                'ColumnWidth', {105, 112, 152, 96, 100, 108, 128}, ...
                'SelectionChangedFcn', @(~, e) safely(P, @() rowChosen(P, e.Selection)));
            bind(P, P.GradeTable, 'ColumnName', @(lang) cellfun(@(k) gbd.ui.str(['prodoutput_mat_col_' k], lang), ...
                P.COLUMNS, 'UniformOutput', false));
            r = row(P, g, {'fit', 'fit', '1x'});
            P.Buttons.use = button(P, r, 'prodoutput_mat_use', 'prodoutput_mat_use_tip', @() useGrade(P));
            set(P.Buttons.use, 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, 'FontWeight', 'bold');
            P.Buttons.default = button(P, r, 'prodoutput_mat_default', 'prodoutput_mat_default_tip', @() useDefault(P));
            P.Detail = gbd.tools.HtmlPart(g);
            g = tab(P, 'prodoutput_tab_heat', {'fit', '1x', 'fit'});
            P.HeatLine = label(P, g);
            P.HeatChecks = gbd.tools.CheckTable(g);
            r = row(P, g, {'fit', '1x'});
            P.Buttons.heat = button(P, r, 'prodoutput_mat_heat', 'prodoutput_mat_heat_tip', ...
                @() openTool(P.Ctx, 'production.heat'));
            commonTabs(P, 'prodoutput_mat', {'supported', 'supported', 'partial', 'unsupported'});
            readPlan(P);
        end

        function search(P, text)
            lang = language(P.Ctx);
            T = gbd.prod.grade();
            P.GradeIds = reshape(cellstr(T.id), 1, []);
            P.SearchNote.Text = '';
            if ~isempty(strtrim(text))
                [ids, near] = gbd.prod.findGrade(text);
                P.GradeIds = ids;
                if isempty(ids)
                    P.SearchNote.Text = sprintf(gbd.ui.str('prodoutput_mat_found_none', lang), strtrim(text));
                elseif all(near)
                    P.SearchNote.Text = sprintf(gbd.ui.str('prodoutput_mat_found_near', lang), strtrim(text));
                else
                    P.SearchNote.Text = sprintf(gbd.ui.str('prodoutput_mat_found', lang), gbd.ui.fmt(numel(ids), lang));
                end
                if ~isempty(ids)
                    P.Shown = ids{1};
                end
            end
            showGrades(P, lang);
        end

        function showGrade(P, id)
            P.Shown = id;
            showGrades(P, language(P.Ctx));
        end

        function useGrade(P)
            it = shownItem(P);
            g = gbd.prod.grade(P.Shown);
            change(P, @(S) setGrade(S, P.Ctx, it.part.id, g.id));
            if isempty(checksOf(P, shownItem(P), g))
                say(P, 'ok', 'prodoutput_mat_used', g.name, {it.part.name_tr, it.part.name_en});
            else
                say(P, 'warning', 'prodoutput_mat_used_bad', g.name, {it.part.name_tr, it.part.name_en});
            end
        end

        function useDefault(P)
            it = shownItem(P);
            P.ShownFor = '';
            change(P, @(S) setGrade(S, P.Ctx, it.part.id, ''));
            say(P, 'ok', 'prodoutput_mat_back', shownItem(P).grade.name, {it.part.name_tr, it.part.name_en});
        end
    end

    methods (Access = protected)
        function [state, head, text] = resultOf(P, it, lang)
            if isempty(it.grade)
                [state, head] = deal('pass', gbd.ui.str('prodoutput_mat_bought', lang));
                text = gbd.ui.str('prodoutput_mat_bought_text', lang);
                if ~strcmp(it.mfg, 'bought')
                    state = 'not_evaluated';
                    head = gbd.ui.str('prodoutput_mat_unknown', lang);
                end
                return
            end
            W = checksOf(P, it, it.grade);
            [state, head] = deal('pass', sprintf(gbd.ui.str('prodoutput_mat_good', lang), it.grade.name));
            if ~isempty(W)
                [state, head] = deal('finding', sprintf(gbd.ui.str('prodoutput_mat_bad', lang), it.grade.name));
            end
            S = gbd.tools.production.ProdState.of(P.Ctx);
            key = 'prodoutput_mat_from_rule';
            if any(S.Settings.grades.part == it.part.id)
                key = 'prodoutput_mat_from_user';
            end
            text = gbd.ui.str(key, lang);
        end

        function showPart(P, it, lang)
            now = it.part.id;                       % the part with its material: a change of either
            if ~isempty(it.grade)
                now = [now ' ' it.grade.id];
                if ~strcmp(P.ShownFor, now)
                    P.Shown = it.grade.id;
                end
            end
            P.ShownFor = now;
            search(P, P.SearchField.Value);
            S = state(P);
            made = matlab.lang.OnOffSwitchState(~isempty(it.grade));
            P.Buttons.use.Enable = made;
            P.Buttons.default.Enable = matlab.lang.OnOffSwitchState(any(S.Settings.grades.part == it.part.id));
            checks = gbd.calc.check();
            P.HeatLine.Text = gbd.ui.str('prodoutput_heat_none', lang);
            if ~isempty(it.heat)
                checks = it.heat.checks;
                P.HeatLine.Text = heatText(it.heat, lang);
            end
            update(P.HeatChecks, checks, lang);
        end
    end

    methods (Access = private)
        function rowChosen(P, r)
            if ~isempty(r)
                showGrade(P, P.GradeIds{r(1)});
            end
        end

        function W = checksOf(P, it, g)
            % What speaks against a grade for a part, with the strength its design counts on.
            % They are kept while part and design are the same.
            res = [];
            design = {};
            if ~isManual(gbd.tools.production.ProdState.of(P.Ctx), it.part.id)
                res = designResult(P.Ctx);
                design = {res.arch, res.R.best, res.R.in};
            end
            now = [{it.part}, design];
            if ~isequaln(now, P.KeptFor)
                P.KeptFor = now;
                P.Kept = containers.Map('KeyType', 'char', 'ValueType', 'any');
            end
            if ~isKey(P.Kept, g.id)
                P.Kept(g.id) = gbd.prod.gradeChecks(it.part, g, res);
            end
            W = P.Kept(g.id);
        end

        function showGrades(P, lang)
            it = shownItem(P);
            n = numel(P.GradeIds);
            data = cell(n, numel(P.COLUMNS));
            good = true(1, n);
            for k = 1:n
                g = gbd.prod.grade(P.GradeIds{k});
                use = '';
                if ~isempty(it) && ~isempty(it.grade)
                    good(k) = isempty(checksOf(P, it, g));
                    use = gbd.ui.str('prodoutput_mat_fits', lang);
                    if strcmp(g.id, it.grade.id)
                        use = gbd.ui.str('prodoutput_mat_in_use', lang);
                    elseif ~good(k)
                        use = gbd.ui.str('prodoutput_mat_fits_not', lang);
                    end
                end
                surface = band(g.case_HRC_lo, g.case_HRC_hi, '', lang);
                if ~isnan(g.case_HV)
                    surface = band(g.case_HV, g.case_HV, 'HV', lang);
                end
                data(k, :) = {g.name, use, gbd.ui.str(['production_heat_' g.heat_class], lang), ...
                    band(g.Rm_MPa, g.Rm_MPa, '', lang), surface, band(g.core_HRC_lo, g.core_HRC_hi, '', lang), ...
                    band(g.Tmax_C, g.Tmax_C, '', lang)};
            end
            P.GradeTable.Data = data;
            removeStyle(P.GradeTable);
            if any(~good)
                addStyle(P.GradeTable, uistyle('FontColor', P.FAINT), 'row', find(~good));
            end
            k = find(strcmp(P.GradeIds, P.Shown), 1);
            if isempty(k) && n > 0
                k = 1;
                P.Shown = P.GradeIds{1};
            end
            P.GradeTable.Selection = k;
            showDetail(P, it, lang);
        end

        function showDetail(P, it, lang)
            if isempty(P.GradeIds)
                P.DetailText = {};
                show(P.Detail, '', '', @(~) 24);
                return
            end
            g = gbd.prod.grade(P.Shown);
            near = startsWith(g.aliases, '~');
            names = strjoin(unique([g.aliases(~near), {numbered('W.-Nr. ', g.wnr), numbered('UNS ', g.uns), g.ams, ...
                numbered('EN ', g.en)}], 'stable'), ', ');
            names = regexprep(names, '(, )+', ', ');
            names = regexprep(names, '^, |, $', '');
            rows = {'prodoutput_mat_names', names
                'prodoutput_mat_close', strjoin(erase(g.aliases(near), '~'), ', ')
                'production_col_condition', g.(['condition_' lang])
                'production_col_note', g.(['note_' lang])
                'prodoutput_mat_strength', strength(g, lang)
                'production_col_source', g.(['source_' lang])};
            rows = rows(~cellfun(@isempty, rows(:, 2)), :);
            verdict = '';
            text = '';
            if ~isempty(it) && ~isempty(it.grade)
                W = checksOf(P, it, g);
                name = it.part.(['name_' lang]);
                text = sprintf(gbd.ui.str('prodoutput_mat_suits', lang), name);
                verdict = ['<p class="card pass">' gbd.ui.esc(text) '</p>'];
                if ~isempty(W)
                    text = strjoin(arrayfun(@(w) [w.(['msg_' lang]) ' ' w.(['action_' lang])], W, 'UniformOutput', false), ' ');
                    verdict = ['<p class="card finding">' gbd.ui.prose(text, 'html') '</p>'];
                end
            end
            P.DetailText = [reshape(rows(:, 2), 1, []), {text}];
            lines = cellfun(@(k, v) sprintf('<dt>%s</dt><dd>%s</dd>', gbd.ui.esc(gbd.ui.str(k, lang)), ...
                gbd.ui.prose(gbd.ui.upperFirst(v, lang), 'html')), rows(:, 1), rows(:, 2), 'UniformOutput', false);
            show(P.Detail, ['<h3>' gbd.ui.esc(g.name) '</h3>' verdict '<dl>' lines{:} '</dl>'], ...
                ['#all{background:#fff;border:1px solid #dfe4ea;border-radius:8px;padding:8px 14px}h3{margin:2px 0 6px;font-size:15px}' ...
                'dl{display:grid;grid-template-columns:max-content 1fr;gap:5px 14px;margin:0}dt{color:#5b6675}dd{margin:0}' ...
                '.card{margin:0 0 8px;padding:6px 10px;border-radius:6px}@media(max-width:460px){dl{grid-template-columns:1fr;gap:1px}dd{margin-bottom:6px}}'], ...
                @(~) 260);
        end
    end
end

% ================================================================ local functions

function s = numbered(mark, x)
s = '';
if ~isempty(x)
    s = [mark x];
end
end

function s = band(lo, hi, unit, lang)
% One value or a range with its unit, a dash for none.
num = @(x) gbd.ui.fmt(x, lang);
if isnan(lo) && isnan(hi)
    s = '–';
elseif isnan(hi) || lo == hi
    s = [num(lo) ' ' unit];
elseif isnan(lo)
    s = [num(hi) ' ' unit];
else
    s = [num(lo) '–' num(hi) ' ' unit];
end
s = strtrim(s);
end

function s = strength(g, lang)
% Rm 1.240 MPa, Rp0,2 1.100 MPa, E 205.000 MPa: what the catalogue knows.
s = '';
rows = {'production_col_Rm_MPa', g.Rm_MPa; 'production_col_Rp02_MPa', g.Rp02_MPa; 'production_col_E_MPa', g.E_MPa};
for k = 1:3
    if ~isnan(rows{k, 2})
        name = regexprep(gbd.ui.str(rows{k, 1}, lang), '\s*\[.*$', '');
        s = [s, sprintf('%s %s MPa, ', name, gbd.ui.fmt(rows{k, 2}, lang))]; %#ok<AGROW>
    end
end
s = regexprep(s, ', $', '');
end

function s = heatText(h, lang)
% The treatment in a sentence or two.
s = gbd.ui.str(['prodoutput_heat_' strrep(h.process, 'none', 'annealed')], lang);
num = @(x) gbd.ui.fmt(x, lang, 'Significant', 3);
if ~isnan(h.depth_lo)
    s = [s ' ' sprintf(gbd.ui.str('prodoutput_heat_depth', lang), num(h.depth_lo), num(h.depth_hi))];
end
if ~isnan(h.stock) && h.stock > 0
    s = [s ' ' sprintf(gbd.ui.str('prodoutput_heat_stock', lang), num(h.stock))];
end
if ~isnan(h.time_h)
    s = [s ' ' sprintf(gbd.ui.str('prodoutput_heat_time', lang), num(h.time_h))];
end
end
