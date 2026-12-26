classdef AuditPage < gbd.tools.Page
%AUDITPAGE The page of the tool Full check (Tam denetim), design.audit.
%   P = gbd.tools.design.AuditPage(parent, ctx) is the page of design.audit in parent, the panel
%   the shell gives it, with ctx the shell (or a stand-in).
%
%   From the top: that the page gives no approval; whether the design meets every condition, in
%   one sentence, with how many could not be evaluated and why; the buttons of the quick and of the
%   detailed check, what the detailed one does and how long it takes, and the choice to start it
%   by itself after Calculate; the conditions that are not met, the one farthest beyond its limit
%   first, each with its value, its limit, where, when, why, what can solve it and the page that
%   calculates it; every condition (gbd.audit.criteria) with its load case, value, limit, margin,
%   state and source, by subject, those not met first. A press on a row opens its explanation, the
%   page of its calculation and the field for the limit of a company; the buttons above the
%   table keep the rows of one state. Below stand the remedies the design has with what they
%   weigh, and why designs that looked better were not chosen (the log of gbd.goal.search).
%
%   The shell makes the check (checkDesign) and keeps it (designCheck) and the user's own limits
%   (ownLimits, setOwnLimits); the page shows them and asks. Without a check the conditions are
%   listed as not evaluated, never as met.
%
%   Besides the methods of gbd.tools.Page:
%     start(P, tier)      the check of that tier, 'fast' or 'final', as the buttons do it
%     press(P, name)      a press in the lists: 'tool:<id>' the page opened, 'limit:<id>|<number>|
%                         <source>' a limit of the user, 'own:<id>' back to that of the table,
%                         'row:<id>' a row opened or closed, 'show:<state>' the rows of one state
%     filter(P, state)    the rows of one state alone, '' for all
%     openRow(P, id)      the row of that condition opened
%     automatic(P, tf)    the detailed check starts by itself after Calculate

    properties (SetAccess = private)
        Answer                  % gbd.tools.HtmlPart: the question and its answer
        FastButton
        FinalButton
        AboutLabel              % what the detailed check does and how long it takes
        AutoBox
        StateLabel              % why there is no check, or that it is out of date
        FailTitle
        Fails                   % gbd.tools.HtmlPart: the conditions not met
        Rows                    % gbd.tools.HtmlPart: every condition
        CureTitle
        Cures                   % gbd.tools.TextTable
        SizeTitle
        SizeLabel
        Sizes                   % gbd.tools.TextTable: what the app sized itself (gbd.size.list)
        CureLabel
        Dropped                 % gbd.tools.TextTable: why other designs were not chosen
        DroppedLabel
        Shown = ''              % the state whose rows are shown, '' for all
        Opened = {}             % the rows opened
    end

    properties (Access = private)
        Grid
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]
        STATES = {'fail', 'cured', 'pass', 'not_evaluated', 'info'}
    end

    methods
        function P = AuditPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.audit');
            build(P);
            refresh(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            refresh(P);
        end

        function designChanged(P)
            refresh(P);
            notify(P, 'ExportsChanged');
        end

        function shown(P, isShown)
            if isShown
                refresh(P);
            end
        end

        function setInputs(P, S)
            P.AutoBox.Value = isstruct(S) && isfield(S, 'auto') && isequal(double(S.auto), 1);
        end

        function start(P, tier)
            checkDesign(P.Ctx, tier);
            refresh(P);
            notify(P, 'ExportsChanged');
        end

        function automatic(P, tf)
            P.AutoBox.Value = tf;
            setToolInputs(P.Ctx, P.Id, struct('auto', double(tf)));
        end

        function filter(P, state)
            P.Shown = state;
            showRows(P);
        end

        function openRow(P, id)
            P.Opened = union(P.Opened, {id}, 'stable');
            showRows(P);
        end

        function press(P, name)
            [kind, rest] = strtok(name, ':');
            rest = rest(2:end);
            switch kind
                case 'tool'
                    openTool(P.Ctx, rest);
                case 'show'                     % done on the page, kept for the next text
                    P.Shown = rest;
                case 'row'
                    if any(strcmp(P.Opened, rest))
                        P.Opened = P.Opened(~strcmp(P.Opened, rest));
                    else
                        P.Opened{end + 1} = rest;
                    end
                case 'limit'
                    part = strsplit(rest, '|', 'CollapseDelimiters', false);
                    enterLimit(P, part{1}, part{2}, strjoin(part(3:end), '|'));
                case 'own'
                    own = ownLimits(P.Ctx);
                    if isfield(own, rest)
                        setLimits(P, rmfield(own, rest));
                    end
                case 'try'                      % the fields of a row: check|input=text|input=text
                    part = strsplit(rest, '|', 'CollapseDelimiters', false);
                    tryFields(P, part{1}, part(2:end));
            end
        end

        function B = document(P)
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.audit(designResult(P.Ctx), designCheck(P.Ctx), ownLimits(P.Ctx));
            end
        end

        function D = datasets(P)
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.audit(designResult(P.Ctx), designCheck(P.Ctx), ownLimits(P.Ctx));
            end
        end

        function id = exportWhy(P)
            id = designWhy(P, true);
            if isempty(id) && isempty(designCheck(P.Ctx))
                id = 'auditpage_export_none';
            end
        end
    end

    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [19 1], 'RowHeight', repmat({'fit'}, 1, 19), 'Padding', [14 12 14 14], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Grid = g;
            P.Answer = gbd.tools.HtmlPart(g);
            r = uigridlayout(g, [2 3], 'ColumnWidth', {'fit', 'fit', '1x'}, 'RowHeight', {32, 'fit'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 10, 'RowSpacing', 6, 'BackgroundColor', P.BG);
            P.FinalButton = uibutton(r, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, ...
                'ButtonPushedFcn', @(~, ~) start(P, 'final'));
            P.FastButton = uibutton(r, 'ButtonPushedFcn', @(~, ~) start(P, 'fast'));
            bindText(P, P.FastButton, 'Tooltip', 'auditpage_run_fast_tip');
            P.AutoBox = uicheckbox(r, 'FontColor', P.INK, 'ValueChangedFcn', @(h, ~) automatic(P, h.Value));
            bindText(P, P.AutoBox, 'Text', 'auditpage_auto');
            bindText(P, P.AutoBox, 'Tooltip', 'auditpage_auto_tip');
            P.AboutLabel = uilabel(r, 'WordWrap', 'on', 'FontColor', P.MUTED, 'Text', '');
            P.AboutLabel.Layout.Row = 2;
            P.AboutLabel.Layout.Column = [1 3];
            setInputs(P, toolInputs(P.Ctx, P.Id));
            P.StateLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.AMBER, 'FontWeight', 'bold', 'Text', '');
            P.FailTitle = heading(P, g, 'auditpage_head_fail');
            P.Fails = gbd.tools.HtmlPart(g, @(name) press(P, name));
            P.SizeTitle = heading(P, g, 'size_list_title');
            P.SizeLabel = note(P, g, 'size_list_text');
            P.Sizes = gbd.tools.TextTable(g, {'main', 'text', 'text'});
            heading(P, g, 'auditpage_head_table');
            note(P, g, 'auditpage_head_table_text');
            P.Rows = gbd.tools.HtmlPart(g, @(name) press(P, name));
            P.CureTitle = heading(P, g, 'auditpage_head_cures');
            P.CureLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED, 'Text', '');
            P.Cures = gbd.tools.TextTable(g, {'main', 'text', 'number'});
            heading(P, g, 'auditpage_head_dropped');
            P.DroppedLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED, 'Text', '');
            P.Dropped = gbd.tools.TextTable(g, {'main', 'number', 'text', 'number', 'number'});
            note(P, g, 'audit_disclaimer');
        end

        function h = heading(P, g, key)
            h = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, h, 'Text', key);
        end

        function h = note(P, g, key)
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', key);
        end

        % ------------------------------------------------------------ what is shown

        function refresh(P)
            lang = language(P.Ctx);
            res = designResult(P.Ctx);
            A = designCheck(P.Ctx);
            ready = isDesign(res) && ~designStale(P.Ctx);
            there = ~isempty(which('gbd.audit.run'));
            why = '';
            if ~isDesign(res)
                why = 'auditpage_why_no_design';
            elseif designStale(P.Ctx)
                why = 'auditpage_why_stale';
            elseif ~there
                why = 'auditpage_why_engine';
            end
            P.StateLabel.Text = '';
            if ~isempty(why)
                P.StateLabel.Text = gbd.ui.str(why, lang);
            end
            rowOn(P, P.StateLabel, ~isempty(why));
            [P.FastButton.Enable, P.FinalButton.Enable] = deal(onOff(ready && there));
            again = {'', ''};
            if ~isempty(A)
                again{1} = '_again';
                if strcmp(A.tier, 'final')
                    again{2} = '_again';
                end
            end
            P.FastButton.Text = gbd.ui.str(['auditpage_run_fast' again{1}], lang);
            P.FinalButton.Text = gbd.ui.str(['auditpage_run_final' again{2}], lang);
            P.AboutLabel.Text = [gbd.ui.str('auditpage_run_final_about', lang) ' ' timeText(A, lang)];
            show(P.Answer, answerHtml(res, A, lang), answerCss(), @(w) 78 + 34 * (w < 700));
            showFails(P, A, lang);
            showRows(P);
            showCures(P, res, lang);
            showSizes(P, res, A, lang);
            showDropped(P, res, lang);
        end

        function showFails(P, A, lang)
            v = gbd.audit.verdict(A);
            body = failHtml(v, A, gbd.audit.criteria(ownLimits(P.Ctx)), lang);
            show(P.Fails, body, failCss(), @(w) 30 + numel(v.failed) * (150 + 60 * (w < 700)));
        end

        function showRows(P)
            lang = language(P.Ctx);
            k = gbd.audit.criteria(ownLimits(P.Ctx));
            A = designCheck(P.Ctx);
            body = rowsHtml(k, A, P.Shown, P.Opened, ownLimits(P.Ctx), lang);
            show(P.Rows, body, rowsCss(), @(w) 80 + numel(k) * (46 + 60 * (w < 700)), rowsScript());
        end

        function showCures(P, res, lang)
            d = struct();
            if isDesign(res) && isfield(res, 'detail') && isstruct(res.detail)
                d = res.detail;
            end
            has = isfield(d, 'cures') && ~isempty(d.cures);
            rowOn(P, P.CureTitle, has);
            rowOn(P, P.CureLabel, has);
            data = cell(0, 3);
            if has
                c = d.cures;
                P.CureLabel.Text = sprintf(gbd.ui.str('auditpage_cures_text', lang), gbd.ui.fmt(sum([c.kg]), lang, 'Significant', 3));
                k = gbd.audit.criteria();
                for j = 1:numel(c)
                    name = c(j).criterion;
                    at = strcmp({k.id}, name);
                    if any(at)
                        name = k(at).(['name_' lang]);
                    end
                    data(j, :) = {c(j).(['what_' lang]), name, gbd.ui.fmt(c(j).kg, lang, 'Significant', 3)};
                end
            end
            heads = {'auditpage_col_cure', 'auditpage_col_condition', 'auditpage_col_kg'};
            show(P.Cures, cellfun(@(t) gbd.ui.str(t, lang), heads, 'UniformOutput', false), data);
            rowOn(P, P.Cures.Component, has);
        end

        function showSizes(P, res, A, lang)
            % what the app sized so that a condition holds, once the check has run
            s = [];
            if ~isempty(A) && isDesign(res)
                s = gbd.size.list(res);
            end
            has = ~isempty(s);
            rowOn(P, P.SizeTitle, has);
            rowOn(P, P.SizeLabel, has);
            data = cell(0, 3);
            if has
                data = [{s.(['what_' lang])}; {s.(['change_' lang])}; {s.(['why_' lang])}].';
            end
            heads = {'size_col_what', 'size_col_change', 'size_col_why'};
            show(P.Sizes, cellfun(@(t) gbd.ui.str(t, lang), heads, 'UniformOutput', false), data);
            rowOn(P, P.Sizes.Component, has);
        end

        function showDropped(P, res, lang)
            F = [];
            if isDesign(res) && isfield(res, 'goal')
                F = res.goal;
            end
            [heads, data, text] = gbd.tools.design.droppedRows(F, lang, 12);
            P.DroppedLabel.Text = text;
            show(P.Dropped, heads, data);
            rowOn(P, P.Dropped.Component, ~isempty(data));
        end

        function rowOn(P, h, on)
            % A row of the page taken out or put back; a hidden one takes no room.
            r = h.Layout.Row;
            h.Visible = onOff(on);
            if ~on
                P.Grid.RowHeight{r} = 0;
            elseif isequal(P.Grid.RowHeight{r}, 0)
                P.Grid.RowHeight{r} = 'fit';
            end
        end

        % ------------------------------------------------------------ the limits

        function enterLimit(P, id, text, source)
            % The user's limit for a condition: a number in the format of the language; an empty
            % field gives back the limit of the table.
            lang = language(P.Ctx);
            own = ownLimits(P.Ctx);
            if isempty(strtrim(text))
                if isfield(own, id)
                    setLimits(P, rmfield(own, id));
                end
                return
            end
            x = gbd.ui.parseNum(text, lang);
            if ~isscalar(x) || ~isfinite(x)
                setStatus(P.Ctx, sprintf(gbd.ui.str('auditpage_own_bad', lang), text), 'error');
                return
            end
            own.(id) = struct('value', x, 'source', strtrim(source));
            setLimits(P, own);
        end

        function tryFields(P, check, fields)
            % The design with other values of the inputs, fields 'input=text' in the format of the language,
            % on trial (tryChange of the window). An empty field leaves the value to the app.
            lang = language(P.Ctx);
            [ids, v] = deal(cell(size(fields)), NaN(size(fields)));
            for k = 1:numel(fields)
                [ids{k}, text] = strtok(fields{k}, '=');
                x = gbd.ui.parseNum(text(2:end), lang);
                if ~isempty(x) && (~isscalar(x) || ~isfinite(x))
                    setStatus(P.Ctx, sprintf(gbd.ui.str('auditpage_try_bad', lang), text(2:end)), 'error');
                    return
                elseif ~isempty(x)
                    v(k) = x;
                end
            end
            tryChange(P.Ctx, check, ids, v);
        end

        function setLimits(P, own)
            setOwnLimits(P.Ctx, own);
            setStatus(P.Ctx, gbd.ui.str('auditpage_own_done', language(P.Ctx)), 'ok');
            refresh(P);
            notify(P, 'ExportsChanged');
        end
    end
end

% ================================================================ local functions

function tf = isDesign(res)
tf = ~isempty(res) && isequal(res.ok, true) && ~isempty(res.R) && isfield(res.R, 'best') && ~isempty(res.R.best);
end

function s = onOff(tf)
s = 'off';
if tf
    s = 'on';
end
end

function s = timeText(A, lang)
% How long the detailed check takes: as the last one of this computer did, else about.
s = gbd.ui.str('auditpage_run_final_time', lang);
if ~isempty(A) && strcmp(A.tier, 'final') && A.complete
    t = A.seconds;
    if t < 90
        words = sprintf(gbd.ui.str('auditpage_seconds', lang), gbd.ui.fmt(ceil(t), lang));
    else
        words = sprintf(gbd.ui.str('auditpage_minutes', lang), gbd.ui.fmt(ceil(t / 6) / 10, lang));
    end
    s = sprintf(gbd.ui.str('auditpage_run_final_last', lang), words);
end
end

% ---------------------------------------------------------------- the answer

function s = answerHtml(res, A, lang)
esc = @gbd.ui.esc;
T = @(key) gbd.ui.str(key, lang);
v = gbd.audit.verdict(A);
answer = v.(['answer_' lang]);
design = '';
if ~isDesign(res)
    answer = T('auditpage_answer_no_design');
else
    d = gbd.arch.byCode(res.catalog, res.arch).describe(res.R.best, lang);
    design = sprintf(T('auditpage_design'), d.name, gbd.ui.fmt(gbd.arch.massOf(res.R.best), lang, 'Decimals', 1));
end
s = sprintf('<div class="box %s"><p class="q">%s</p><p class="a">%s</p>', v.tone, esc(T('auditpage_question')), esc(answer));
if isDesign(res)
    s = [s sprintf('<p><span class="badge">%s</span> %s</p>', esc(v.(['name_' lang])), esc(v.(['short_' lang])))];
end
if ~isempty(v.(['open_' lang])) && isDesign(res)
    s = [s '<p class="muted">' esc(v.(['open_' lang])) '</p>'];
end
s = [s '<p class="muted">' gbd.ui.prose(design, 'html') '</p></div>'];
end

function s = answerCss()
s = ['p{margin:0 0 5px}.box{background:#fff;border:1px solid #dfe4ea;border-left:6px solid #8592a3;border-radius:9px;padding:11px 16px 8px}' ...
    '.q{color:#5b6675;font-weight:600}.a{font-size:19px;font-weight:650;line-height:1.3}' ...
    '.badge{font-weight:600;font-size:12px;border-radius:9px;padding:2px 9px;background:#eef0f3;color:#5b6675;margin-right:4px}' ...
    '.ok{border-left-color:#16794a}.ok .a{color:#16794a}.ok .badge{background:#e3f6ea;color:#16794a}' ...
    '.fail{border-left-color:#b42318}.fail .a{color:#b42318}.fail .badge{background:#fdecea;color:#b42318}' ...
    '.warn{border-left-color:#c98a00}.warn .a{color:#7a5200}.warn .badge{background:#fff4d9;color:#9a6700}'];
end

% ---------------------------------------------------------------- what is not met

function s = failHtml(v, A, k, lang)
% A card per condition that is not met: its name, value and limit, where and when, why, what
% can solve it and the page of its calculation.
T = @(key) gbd.ui.str(key, lang);
esc = @gbd.ui.esc;
if isempty(v.failed)
    key = 'auditpage_fail_none';
    if isempty(A)
        key = 'auditpage_fail_none_yet';
    end
    s = ['<p class="muted">' esc(T(key)) '</p>'];
    return
end
C = gbd.audit.cures();
s = ['<p class="muted lead">' esc(T('auditpage_head_fail_text')) '</p>'];
for j = 1:numel(v.failed)
    r = v.failed(j);
    c = k(strcmp({k.id}, r.id));
    parts = '';
    if ~isempty(r.(['part_' lang]))
        parts = [parts line(T('auditpage_fail_where'), r.(['part_' lang]))]; %#ok<AGROW>
    end
    parts = [parts line(T('auditpage_fail_when'), c.(['case_' lang]))]; %#ok<AGROW>
    if ~isempty(r.(['reason_' lang]))
        parts = [parts line(T('auditpage_fail_why'), r.(['reason_' lang]))]; %#ok<AGROW>
    end
    mine = C(cellfun(@(x) any(strcmp(x, r.id)), {C.criteria}));
    [~, order] = sort([mine.order]);
    mine = mine(order);
    if isempty(mine)
        cure = esc(T('auditpage_fail_cure_none'));
    else
        items = cell(1, numel(mine));
        for m = 1:numel(mine)
            free = '';
            if ~mine(m).mass
                free = [' <span class="free">' esc(T('auditpage_fail_cure_free')) '</span>'];
            end
            items{m} = ['<li>' gbd.ui.prose(mine(m).(['what_' lang]), 'html') free '</li>'];
        end
        cure = [esc(T('auditpage_fail_cure_text')) '<ul>' items{:} '</ul>'];
    end
    light = '';
    if ~r.blocking
        light = ['<p class="light">' esc(T('auditpage_fail_light')) '</p>'];
    end
    s = [s sprintf(['<div class="card%s"><p class="name"><span class="no">%d</span>%s<span class="pill fail">%s</span></p>' ...
        '<p class="value"><b>%s</b>%s</p>%s%s<p class="row"><span>%s</span><span>%s</span></p>%s</div>'], ...
        repmat(' soft', 1, ~r.blocking), j, gbd.ui.prose(r.(['name_' lang]), 'html'), esc(T('auditpage_word_fail')), ...
        esc(valueLine(r, lang)), muchText(r, lang), parts, light, esc(T('auditpage_fail_cure')), cure, link(r.tool, lang))]; %#ok<AGROW>
end
end

function s = line(head, text)
s = ['<p class="row"><span>' gbd.ui.esc(head) '</span><span>' gbd.ui.prose(text, 'html') '</span></p>'];
end

function s = valueLine(r, lang)
% The value beside the limit it had to keep; '' where the check is a rule without numbers.
s = '';
if isnan(r.value) || isnan(r.limit)
    return
end
key = 'auditpage_fail_value';
if strcmp(r.sense, 'max')
    key = 'auditpage_fail_value_max';
end
s = sprintf(gbd.ui.str(key, lang), gbd.ui.amountText(r.value, r.unit, lang), gbd.ui.amountText(r.limit, r.unit, lang));
end

function s = muchText(r, lang)
s = '';
if isfield(r, 'much_tr') && ~isempty(r.(['much_' lang]))
    s = [' <span class="much">' gbd.ui.esc(r.(['much_' lang])) '</span>'];
end
end

function s = link(tool, lang)
% The link to the page of a calculation; '' without one.
s = '';
if isempty(tool)
    return
end
L = gbd.tools.catalog();
e = L(strcmp({L.id}, tool));
if ~isempty(e)
    s = sprintf('<p><a class="go" data-click="tool:%s" tabindex="0">%s</a></p>', tool, ...
        gbd.ui.esc(sprintf(gbd.ui.str('auditpage_open_page', lang), e(1).(['title_' lang]))));
end
end

function s = failCss()
s = ['p{margin:0}.lead{margin-bottom:8px}.card{background:#fff;border:1px solid #dfe4ea;border-left:5px solid #b42318;border-radius:9px;' ...
    'padding:10px 15px 11px;margin:0 0 9px}.card.soft{border-left-color:#c98a00}' ...
    '.name{font-weight:650;font-size:14.5px}.no{display:inline-block;min-width:19px;height:19px;line-height:19px;text-align:center;border-radius:10px;' ...
    'background:#b42318;color:#fff;font-size:12px;margin-right:8px}.soft .no{background:#c98a00}' ...
    '.pill{font-weight:600;font-size:12px;border-radius:9px;padding:1px 8px;margin-left:8px;white-space:nowrap}.pill.fail{color:#b42318;background:#fdecea}' ...
    '.value{margin:4px 0 5px}.much{color:#b42318;margin-left:4px}' ...
    '.row{display:grid;grid-template-columns:120px 1fr;column-gap:10px;padding:2px 0}.row>span:first-child{color:#5b6675}' ...
    'ul{margin:2px 0 0;padding-left:18px}.free{color:#16794a;font-size:12px;margin-left:4px}.light{color:#7a5200}' ...
    linkCss() '@media(max-width:560px){.row{grid-template-columns:1fr}}'];
end

function s = linkCss()
s = ['a.go{color:#1b5ca8;font-weight:600;cursor:pointer;border-radius:3px}a.go:hover{text-decoration:underline}' ...
    'a.go:after{content:" \203A"}a.go:focus-visible{outline:2px solid #1b5ca8;outline-offset:1px}'];
end

% ---------------------------------------------------------------- every condition

function s = rowsHtml(k, A, shown, opened, own, lang)
% Every condition by subject: a row with its case, value, limit, margin, state and source, and
% under it, opened by a press, its explanation, its page and the limit of the company.
T = @(key) gbd.ui.str(key, lang);
esc = @gbd.ui.esc;
STATES = {'fail', 'cured', 'pass', 'not_evaluated', 'info'};
if isempty(A)                                   % nothing was checked: every row says so
    state = repmat({'not_evaluated'}, 1, numel(k));
    rows = [];
else
    rows = A.rows;
    state = {rows.state};
end
buttons = '';
for j = 1:numel(STATES)
    n = nnz(strcmp(state, STATES{j}));
    if n > 0
        buttons = [buttons sprintf('<button class="%s%s" data-filter="%s">%s %d</button>', STATES{j}, ...
            repmat(' on', 1, strcmp(shown, STATES{j})), STATES{j}, esc(T(['auditpage_word_' STATES{j}])), n)]; %#ok<AGROW>
    end
end
if ~isempty(fieldnames(own))
    buttons = [buttons '<span class="muted">' esc(sprintf(T('auditpage_own_count'), gbd.ui.fmt(numel(fieldnames(own)), lang))) '</span>'];
end
heads = {'condition', 'value', 'limit', 'margin', 'state', 'source'};
head = cellfun(@(h) sprintf('<th class="%s">%s</th>', h, esc(T(['auditpage_col_' h]))), heads, 'UniformOutput', false);
body = '';
groups = unique({k.group}, 'stable');
bad = cellfun(@(g) any(strcmp({k.group}, g) & strcmp(state, 'fail')), groups);
groups = [groups(bad), groups(~bad)];
for g = groups
    at = find(strcmp({k.group}, g{1}));
    [~, rank] = ismember(state(at), STATES);
    [~, order] = sort(rank);
    body = [body sprintf('<tbody><tr class="group"><td colspan="6">%s</td></tr>', esc(T(['audit_group_' g{1}])))]; %#ok<AGROW>
    for j = at(order)
        r = [];
        if ~isempty(rows)
            r = rows(strcmp({rows.id}, k(j).id));
        end
        body = [body rowHtml(k(j), r, any(strcmp(opened, k(j).id)), own, lang)]; %#ok<AGROW>
    end
    body = [body '</tbody>']; %#ok<AGROW>
end
s = sprintf('<div id="rows" data-shown="%s"><div class="counts">%s</div><table><thead><tr>%s</tr></thead>%s</table></div>', ...
    shown, buttons, [head{:}], body);
end

function s = rowHtml(k, r, isOpen, own, lang)
T = @(key) gbd.ui.str(key, lang);
esc = @gbd.ui.esc;
[state, value, margin, tool, why, part, detail] = deal('not_evaluated', '—', '—', '', k.(['why_' lang]), '', '');
[limit, unit] = deal(k.limit, k.unit);
if ~isempty(r)
    [state, tool, why, part, detail] = deal(r.state, r.tool, r.(['reason_' lang]), r.(['part_' lang]), r.(['detail_' lang]));
    unit = r.unit;
    if ~isnan(r.value)
        value = gbd.ui.amountText(r.value, unit, lang);
    end
    if ~isnan(r.limit)
        limit = r.limit;
    end
    if isfield(r, 'much_tr') && ~isempty(r.(['much_' lang]))
        margin = r.(['much_' lang]);
    end
end
words = k.(['limit_' lang]);
number = '';
if ~isnan(limit)
    key = 'auditpage_least';
    if strcmp(k.sense, 'max')
        key = 'auditpage_most';
    end
    number = ['<b>' esc(sprintf(T(key), gbd.ui.amountText(limit, unit, lang))) '</b>'];
    if ~isempty(words)
        words = ['<br><span class="muted">' gbd.ui.prose(words, 'html') '</span>'];
    end
elseif ~isempty(words)
    words = gbd.ui.prose(words, 'html');
end
source = [esc(T(['audit_origin_' k.origin])) '. ' gbd.ui.prose(k.(['source_' lang]), 'html')];
s = sprintf(['<tr class="row %s" data-row="%s" data-state="%s" tabindex="0" aria-expanded="%s"><td class="condition"><b>%s</b>' ...
    '<br><span class="muted">%s</span></td><td class="value">%s</td><td class="limit">%s%s</td><td class="margin">%s</td>' ...
    '<td class="state"><span class="pill %s">%s</span>%s</td><td class="source">%s</td></tr>'], state, k.id, state, ...
    char(string(isOpen)), gbd.ui.prose(k.(['name_' lang]), 'html'), gbd.ui.prose(k.(['case_' lang]), 'html'), esc(value), ...
    number, words, esc(margin), state, esc(T(['auditpage_word_' state])), brief(r, T), source);
more = '';
if ~isempty(part)
    more = [more line(T('auditpage_col_part'), part)];
end
if ~isempty(why)
    more = [more line(T('auditpage_col_reason'), why)];
end
more = [more line(T('auditpage_col_origin'), [T(['audit_origin_' k.origin]) '. ' k.(['source_' lang])])];
if k.own
    [now, from] = deal('');
    hint = 'auditpage_own_hint';
    if isnan(k.limit) && isempty(k.(['limit_' lang])) || strcmp(k.origin, 'company') && ~k.changed
        hint = 'auditpage_own_hint_none';
    end
    back = '';
    if isfield(own, k.id)
        [now, from] = deal(gbd.ui.fmt(own.(k.id).value, lang, 'Significant', 10), own.(k.id).source);
        back = sprintf(' <button class="plain" data-own="%s">%s</button>', k.id, esc(T('auditpage_own_reset')));
    end
    if any(strcmp(k.unit, {'', '–'}))
        unitText = '';
    else
        unitText = [' ' esc(k.unit)];
    end
    more = [more sprintf(['<p class="line"><span>%s</span><span class="own"><input class="num" value="%s" aria-label="%s">%s ' ...
        '<input class="src" value="%s" placeholder="%s"> <button class="apply" data-limit="%s">%s</button>%s<br><span class="muted">%s</span></span></p>'], ...
        esc(T('auditpage_own')), esc(now), esc(T('auditpage_own')), unitText, esc(from), esc(T('auditpage_own_source')), k.id, ...
        esc(T('auditpage_own_save')), back, esc(T(hint)))];
end
more = [strrep(more, '<p class="row">', '<p class="line">'), detail];
s = [s sprintf('<tr class="more" data-of="%s" data-state="%s"%s><td colspan="6">%s%s</td></tr>', k.id, state, ...
    repmat(' hidden', 1, ~isOpen), more, link(tool, lang))];
end

function s = brief(r, T)
% Why a condition was not judged, in a few words under its state: the row opens for the sentence.
% A bearing with a speed and a limit that is not judged is one the maker has to approve
% (gbd.calc.bearing, the check DN).
s = '';
if isempty(r) || ~any(strcmp(r.state, {'not_evaluated', 'info'})) || isempty(r.cause)
    return
end
key = r.cause;
if strcmp(key, 'data') && ~isnan(r.value)
    key = 'unsure';
    if strcmp(r.id, 'bearing_speed') && ~isnan(r.limit)
        key = 'maker';
    end
end
s = ['<span class="muted">' gbd.ui.esc(T(['auditpage_brief_' key])) '</span>'];
end

function s = rowsCss()
s = ['p{margin:0}.counts{margin:0 0 8px}.counts button{font:600 12px "Segoe UI",Arial,sans-serif;background:#fff;border:1px solid currentColor;' ...
    'border-radius:10px;padding:2px 10px;margin:0 6px 4px 0;cursor:pointer}.counts button.on{box-shadow:inset 0 0 0 1px currentColor;text-decoration:underline}' ...
    'button.fail{color:#b42318}button.pass,button.cured{color:#16794a}button.not_evaluated{color:#9a6700}button.info{color:#5b6675}' ...
    'table{border-collapse:collapse;width:100%;background:#fff;border:1px solid #dfe4ea}' ...
    'th{text-align:left;font-weight:600;color:#5b6675;border-bottom:1px solid #d5dae1;padding:6px 9px;font-size:12px}' ...
    'td{padding:6px 9px;border-bottom:1px solid #eef0f3;vertical-align:top;color:#3b4654}td.condition{color:#1d2733;width:32%}' ...
    'td.condition b{font-weight:600}td.condition .muted,td.limit .muted,td.source{font-size:12px}td.value,td.state{white-space:nowrap}td.state .muted{white-space:normal;display:block;max-width:150px;margin-top:2px}td.limit b{font-weight:600}' ...
    'td.source{color:#5b6675;width:20%}td.margin{width:11%}tr.group td{background:#eef3f9;font-weight:650;color:#1d2733;padding:5px 9px}' ...
    'tr.row{cursor:pointer}tr.row:hover td{background:#f7f9fc}tr.row:focus-visible{outline:2px solid #1b5ca8;outline-offset:-2px}' ...
    'td.condition:before{content:"\25B8";color:#1b5ca8;position:absolute;left:9px}tr[aria-expanded=true] td.condition:before{content:"\25BE"}' ...
    'td.condition{padding-left:22px;position:relative}td.limit{min-width:118px}' ...
    'tr.row.pass,tr.row.cured,tr.row.not_evaluated{background:none;color:inherit}tr.row.fail td{background:#fdf3f2}' ...
    '.pill{font-weight:600;font-size:12px;border-radius:9px;padding:1px 8px}.pill.cured{color:#16794a;background:#e3f6ea}.pill.fail{color:#b42318;background:#fdecea}' ...
    '.pill.info{color:#5b6675;background:#eef0f3}tr.fail td.value{color:#b42318;font-weight:600}' ...
    'tr.more td{background:#f7f9fc;padding:8px 9px 10px 22px}.line{display:grid;grid-template-columns:170px 1fr;column-gap:10px;padding:2px 0}' ...
    '.line>span:first-child{color:#5b6675}input{font:13px "Segoe UI",Arial,sans-serif;border:1px solid #b9c7d9;border-radius:5px;padding:3px 7px}' ...
    'input.num{width:80px;text-align:right}input.src{width:210px}button.apply,button.plain{font:600 12.5px "Segoe UI",Arial,sans-serif;border-radius:5px;' ...
    'padding:4px 10px;cursor:pointer;border:1px solid #1b5ca8;background:#1b5ca8;color:#fff}button.plain{background:#fff;color:#1b5ca8}' ...
    '.try{border:1px solid #cfdcec;background:#fff;border-radius:7px;padding:9px 12px;margin:8px 0}.try p+p{margin-top:5px}.try .mm{display:inline-block;min-width:80px}' linkCss() ...
    '.all{margin:4px 0 10px}tr.more .all td,.all th{padding:4px 9px;background:none;vertical-align:top}tr.more p{margin:4px 0;max-width:1000px}' ...
    '@media(max-width:920px){th.source,td.source{display:none}td.condition{width:38%}}' ...
    '@media(max-width:620px){thead{display:none}table,tbody{display:block}tr.group{display:block}tr.group td{display:block}' ...
    'tr.row{display:flex;flex-wrap:wrap;column-gap:14px;padding:7px 4px;border-bottom:1px solid #e3e7ed}tr.row td{padding:0 5px;border:0}' ...
    'td.condition,td.limit{flex:1 0 100%;width:auto!important}tr.more>td{display:block}.line{grid-template-columns:1fr}}'];
end

function s = rowsScript()
% Rows opened and closed, the rows of one state, and the limits, told to MATLAB.
s = ['function more(host,tell){var root=document.getElementById("rows");if(!root){return;}' ...
    'function send(s){host.sendEventToMATLAB("click",s);}' ...
    'function show(){var f=root.getAttribute("data-shown");root.querySelectorAll("tbody").forEach(function(b){var any=false;' ...
    'b.querySelectorAll("tr.row").forEach(function(r){var on=!f||r.getAttribute("data-state")===f;r.style.display=on?"":"none";any=any||on;' ...
    'r.nextElementSibling.style.display=on?"":"none";});b.style.display=any?"":"none";});tell();}' ...
    'function turn(r){var m=r.nextElementSibling;m.hidden=!m.hidden;r.setAttribute("aria-expanded",!m.hidden);tell();send("row:"+r.getAttribute("data-row"));}' ...
    'root.addEventListener("click",function(e){var t=e.target,b=t.closest("[data-filter]");' ...
    'if(b){var f=b.getAttribute("data-filter");f=root.getAttribute("data-shown")===f?"":f;root.setAttribute("data-shown",f);' ...
    'root.querySelectorAll("[data-filter]").forEach(function(x){x.classList.toggle("on",x.getAttribute("data-filter")===f);});show();send("show:"+f);return;}' ...
    'if((b=t.closest("[data-limit]"))){var p=b.parentNode;send("limit:"+b.getAttribute("data-limit")+"|"+p.querySelector(".num").value+"|"+p.querySelector(".src").value);return;}' ...
    'if((b=t.closest("[data-own]"))){send("own:"+b.getAttribute("data-own"));return;}' ...
    'if((b=t.closest("[data-trial]"))){var q="try:"+b.getAttribute("data-trial");b.closest(".try").querySelectorAll("[data-in]").forEach(' ...
    'function(x){q+="|"+x.getAttribute("data-in")+"="+x.value;});send(q);return;}' ...
    'if((b=t.closest("tr.row"))&&String(window.getSelection())===""){turn(b);}});' ...
    'root.addEventListener("keydown",function(e){if(e.key!=="Enter"){return;}if(e.target.matches("tr.row")){turn(e.target);}' ...
    'else if(e.target.matches("[data-in]")){e.target.closest(".try").querySelector("[data-trial]").click();}' ...
    'else if(e.target.matches("input")){e.target.parentNode.querySelector("[data-limit]").click();}});' ...
    'function mm(x){var tr=x.closest(".try").getAttribute("data-lang")==="tr",v=parseFloat(tr?x.value.replace(",","."):x.value),' ...
    'w=x.getAttribute("data-mm").split("|").map(function(u){var s=(u*v).toFixed(1);return tr?s.replace(".",","):s;});' ...
    'x.closest(".line").querySelector(".mm").textContent=v>0?"= "+w.join(" / ")+" mm":"";}' ...
    'root.querySelectorAll("[data-in]").forEach(function(x){mm(x);x.addEventListener("input",function(){mm(x);});});show();}'];
end
