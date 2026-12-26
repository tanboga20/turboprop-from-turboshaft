function s = failureHtml(what, F, lang, part)
%FAILUREHTML The pieces of the page "Failure analysis" as HTML.
%   s = gbd.tools.design.failureHtml(what, F, lang) for the analysis F (gbd.failure.analysis):
%     'answer'     the question, its answer and what the results rest on
%     'single'     what a single failure of each part can do; a row is pressed as 'part:<id>'
%     'critical'   what critical parts need
%     'levels'     the classes of the effects
%     'cases'      failures in service, those of the arrangement of F, all where F is []
%     'rates'      published removal rates and lives
%     'open'       what the page leaves out
%   s = gbd.tools.design.failureHtml('modes', F, lang, part)   the failures of a part, '' for all,
%   with a button per part ('part:<id>') and a link to the page of each calculation ('tool:<id>')
%   s = gbd.tools.design.failureHtml('css')   the rules these pieces need

switch what
    case 'css'
        s = css();
    case 'answer'
        s = answer(F, lang);
    case 'single'
        s = single(F, lang);
    case 'modes'
        s = modes(F, lang, part);
    case 'critical'
        s = facts(gbd.failure.data('critical'), 'title', 'text', lang, 'failure_head_critical_text');
    case 'levels'
        s = levels(lang);
    case 'cases'
        s = cases(F, lang);
    case 'rates'
        s = rates(lang);
    case 'open'
        k = {'failure_no_probability', 'failure_open_crack', 'failure_open_agb', 'failure_open_engine'};
        s = ['<div class="card"><p><b>' text('failure_doc_note', lang) '</b></p><ul>' ...
            strjoin(cellfun(@(q) ['<li>' text(q, lang) '</li>'], k, 'UniformOutput', false), '') '</ul></div>'];
end
end

% ---------------------------------------------------------------- the answer

function s = answer(F, lang)
t = gbd.failure.answer(F);
if strcmp(lang, 'tr')
    t = t{1};
else
    t = t{2};
end
s = ['<div class="box"><p class="q">' text('failure_question', lang) '</p><p class="a">' gbd.ui.esc(t) '</p><p>' ...
    text('failure_answer_why', lang) '</p>'];
c = [F.modes.checks];
bad = unique({c(strcmp({c.state}, 'fail')).id});
if ~isempty(bad)
    s = [s '<p class="bad">' sprintf(text('failure_answer_fails', lang), gbd.ui.fmt(numel(bad), lang)) '</p>'];
end
key = 'failure_answer_none';
if ~isempty(F.tier)
    key = ['failure_answer_' F.tier];
end
s = [s '<p class="muted">' text(key, lang) ' ' link('design.audit', lang) '</p><p class="muted">' text('failure_doc_note', lang) '</p></div>'];
end

function s = single(F, lang)
q = gbd.failure.questions();
s = ['<table class="grid"><thead><tr><th>' text('failure_col_part', lang) '</th>' ...
    strjoin(cellfun(@(k) ['<th>' text(k, lang) '</th>'], {q.key}, 'UniformOutput', false), '') '</tr></thead><tbody>'];
for p = F.single
    s = [s '<tr class="press" data-click="part:' p.part '" tabindex="0"><td class="main">' gbd.ui.esc(p.(['name_' lang])) '</td>']; %#ok<AGROW>
    for k = q
        word = p.(k.id);
        if isempty(word)
            word = 'none';
        end
        s = [s '<td data-head="' text(k.key, lang) '"><span class="c-' word '">' text(['failure_cell_' word], lang) '</span></td>']; %#ok<AGROW>
    end
    s = [s '</tr>']; %#ok<AGROW>
end
s = [s '</tbody></table>'];
end

% ---------------------------------------------------------------- the table

function s = modes(F, lang, part)
s = '<div class="chips">';
for p = [F.single, struct('part', '', 'name_tr', '', 'name_en', '', 'critical', false, 'stops', '', 'overspeed', '', 'release', '', 'debris', '')]
    name = gbd.ui.esc(p.(['name_' lang]));
    if isempty(p.part)
        name = text('failure_show_all', lang);
    end
    on = '';
    if strcmp(p.part, part)
        on = ' on';
    end
    s = [s '<button class="chip' on '" data-click="part:' p.part '">' name '</button>']; %#ok<AGROW>
end
heads = {'failure_col_mode', 'failure_col_then', 'failure_col_notice', 'failure_col_prevent'};
s = [s '</div><table class="grid"><thead><tr>' ...
    strjoin(cellfun(@(k) ['<th>' text(k, lang) '</th>'], heads, 'UniformOutput', false), '') '</tr></thead><tbody>'];
for m = F.modes
    if ~isempty(part) && ~strcmp(m.part, part)
        continue
    end
    head = '';
    if isempty(part)
        head = ['<p class="muted">' gbd.ui.esc(m.(['part_' lang])) '</p>'];
    end
    also = text('failure_alone_yes', lang);
    if ~m.alone
        also = sprintf(text('failure_also', lang), gbd.ui.esc(m.(['also_' lang])));
    end
    if strcmp(m.worst.id, 'none')
        also = '';
    end
    s = [s '<tr><td>' head '<p class="main">' gbd.ui.esc(m.(['name_' lang])) '</p><p>' gbd.ui.esc(m.(['how_' lang])) '</p></td>' ...
        '<td data-head="' text(heads{2}, lang) '"><p>' gbd.ui.esc(m.(['then_' lang])) '</p><p class="end">' ...
        '<span class="k">' text('failure_col_usual', lang) '</span> ' effect(m.usual, lang) '</p><p class="end">' ...
        '<span class="k">' text('failure_col_worst', lang) '</span> ' effect(m.worst, lang) '</p><p class="muted">' also '</p></td>' ...
        '<td data-head="' text(heads{3}, lang) '"><p>' gbd.ui.esc(m.(['notice_' lang])) '</p></td>' ...
        '<td data-head="' text(heads{4}, lang) '"><p>' gbd.ui.esc(m.(['prevent_' lang])) '</p>' checks(m.checks, lang) ...
        '<p class="src">' source(m, lang) '</p></td></tr>']; %#ok<AGROW>
end
s = [s '</tbody></table>'];
end

function s = effect(e, lang)
s = ['<span class="lev ' e.level '" title="' gbd.ui.esc(e.(['what_' lang])) '">' gbd.ui.esc(e.(['name_' lang])) ' · ' ...
    gbd.ui.esc(e.(['level_' lang])) '</span>'];
end

function s = checks(c, lang)
if isempty(c)
    s = ['<p class="muted">' text('failure_no_check', lang) '</p>'];
    return
end
s = '';
for k = c
    [state, words] = gbd.failure.checkText(k, lang);
    kind = k.state;
    if strcmp(k.cause, 'none')
        kind = 'none';
    end
    name = gbd.ui.esc(k.(['name_' lang]));
    if ~isempty(k.tool)
        name = sprintf('<a class="go" data-click="tool:%s" tabindex="0">%s</a>', k.tool, name);
    end
    s = [s '<div class="check"><span class="pill ' kind '">' gbd.ui.esc(state) '</span> ' name '<br><span class="muted">' ...
        gbd.ui.prose(words, 'html') '</span></div>']; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- the tables of the rules and sources

function s = facts(T, title, words, lang, lead)
s = ['<div class="card"><p>' text(lead, lang) '</p><dl>'];
for k = 1:height(T)
    s = [s '<dt>' gbd.ui.esc(char(T.([title '_' lang])(k))) '</dt><dd>' gbd.ui.esc(char(T.([words '_' lang])(k))) ...
        ' <span class="src">' source(T(k, :), lang) '</span></dd>']; %#ok<AGROW>
end
s = [s '</dl></div>'];
end

function s = levels(lang)
T = gbd.failure.data('levels');
s = ['<table class="grid"><thead><tr><th>' text('failure_col_class', lang) '</th><th>' text('failure_col_meaning', lang) '</th><th>' ...
    text('failure_col_limit', lang) '</th><th>' text('failure_col_source', lang) '</th></tr></thead><tbody>'];
for k = 1:height(T)
    s = [s '<tr><td><span class="lev ' char(T.id(k)) '">' gbd.ui.esc(char(T.(['name_' lang])(k))) '</span></td><td>' ...
        gbd.ui.esc(char(T.(['text_' lang])(k))) '</td><td data-head="' text('failure_col_limit', lang) '">' ...
        gbd.ui.esc(char(T.(['limit_' lang])(k))) '</td><td class="src">' source(T(k, :), lang) '</td></tr>']; %#ok<AGROW>
end
s = [s '</tbody></table>'];
end

function s = cases(F, lang)
if isempty(F)
    c = table2struct(convertvars(gbd.failure.data('cases'), @isstring, 'cellstr')).';
else
    c = F.cases;
end
s = ['<div class="card"><p>' text('failure_head_cases_text', lang) '</p>'];
for k = c
    s = [s '<div class="case"><b>' gbd.ui.esc(k.(['title_' lang])) '</b><p>' gbd.ui.esc(k.(['what_' lang])) '</p><p>' ...
        gbd.ui.esc(k.(['learn_' lang])) '</p><p class="src">' source(k, lang) '</p></div>']; %#ok<AGROW>
end
s = [s '</div>'];
end

function s = rates(lang)
T = gbd.failure.data('removal_rates');
s = ['<div class="card"><p>' text('failure_no_probability', lang) '</p><p>' text('failure_head_rates_text', lang) '</p>' ...
    '<table class="grid"><thead><tr><th>' text('failure_col_rate', lang) '</th><th>' text('failure_col_value', lang) '</th><th>' ...
    text('failure_col_meaning', lang) '</th></tr></thead><tbody>'];
for k = 1:height(T)
    s = [s '<tr><td class="main">' gbd.ui.esc(char(T.(['name_' lang])(k))) '</td><td class="num" data-head="' text('failure_col_value', lang) '">' ...
        gbd.ui.esc(gbd.failure.rateText(T(k, :), lang)) '</td><td>' gbd.ui.esc(char(T.(['text_' lang])(k))) ...
        ' <span class="src">' source(T(k, :), lang) '</span></td></tr>']; %#ok<AGROW>
end
s = [s '</tbody></table></div>'];
end

% ---------------------------------------------------------------- small things

function s = text(key, lang)
s = gbd.ui.esc(gbd.ui.str(key, lang));
end

function s = link(tool, lang)
s = ['<a class="go" data-click="tool:' tool '" tabindex="0">' ...
    sprintf(text('auditpage_open_page', lang), gbd.ui.esc(gbd.ui.str(['tool_' strrep(tool, '.', '_') '_title'], lang))) '</a>'];
end

function s = source(r, lang)
% The source of a row, with the first letter of an assumption in capitals.
s = char(r.(['source_' lang]));
if ~isempty(s)
    first = s(1);
    if first == 'i' && strcmp(lang, 'tr')
        first = char(304);
    end
    s = [upper(first) s(2:end)];
end
s = [text('failure_col_source', lang) ': ' gbd.ui.esc(s)];
end

function s = css()
s = ['p{margin:0 0 5px}a.go{color:#1f5fa8;cursor:pointer;text-decoration:underline}.muted{color:#5b6675;font-size:12.5px}.src{color:#7a8594;font-size:11.5px}' ...
    '.box{background:#fff;border:1px solid #dfe4ea;border-left:6px solid #c98a00;border-radius:9px;padding:11px 16px 8px}' ...
    '.q{color:#5b6675;font-weight:600}.a{font-size:19px;font-weight:650;line-height:1.3;color:#7a5200}.bad{color:#b42318;font-weight:600}' ...
    '.card{background:#fff;border:1px solid #dfe4ea;border-radius:9px;padding:11px 16px 8px}ul{margin:4px 0 6px;padding-left:20px}li{margin:0 0 4px}' ...
    'dl{margin:6px 0 4px}dt{font-weight:600}dd{margin:0 0 7px}.case{border-top:1px solid #e8ecf1;padding:8px 0 4px}' ...
    'table.grid{border-collapse:collapse;width:100%;background:#fff;border:1px solid #dfe4ea}' ...
    '.grid th{text-align:left;background:#eef2f7;padding:7px 9px;font-size:12.5px;vertical-align:bottom}' ...
    '.grid td{padding:7px 9px;border-top:1px solid #e8ecf1;vertical-align:top}.main{font-weight:600}.num{white-space:nowrap}' ...
    '.press{cursor:pointer}.press:hover{background:#f3f7fc}.c-alone{color:#b42318;font-weight:600}.c-second{color:#7a5200}.c-none{color:#8592a3}' ...
    '.chips{margin:0 0 8px}.chip{font:inherit;font-size:12.5px;border:1px solid #c9d2dd;background:#fff;border-radius:14px;padding:4px 11px;margin:0 6px 6px 0;cursor:pointer}' ...
    '.chip.on{background:#1f5fa8;border-color:#1f5fa8;color:#fff}.k{color:#5b6675;font-size:12px;margin-right:6px}.end{margin:0 0 3px}' ...
    '.lev{font-size:12px;border-radius:8px;padding:1px 7px;background:#eef0f3;color:#46505e;display:inline-block}' ...
    '.lev.minor{background:#e6effa;color:#1c4f8c}.lev.major{background:#fff4d9;color:#7a5200}.lev.hazardous{background:#fdecea;color:#b42318}' ...
    '.check{margin:5px 0;line-height:1.35}.pill{font-size:11.5px;font-weight:600;border-radius:8px;padding:1px 7px;background:#eef0f3;color:#5b6675}' ...
    '.pill.pass,.pill.cured{background:#e3f6ea;color:#16794a}.pill.fail{background:#fdecea;color:#b42318}.pill.not_evaluated{background:#fff4d9;color:#9a6700}' ...
    '@media(max-width:700px){.grid thead{display:none}.grid tr{display:block;border-top:2px solid #dfe4ea}.grid td{display:block;border:0;padding:4px 9px}' ...
    '.grid td[data-head]:before{content:attr(data-head);display:block;color:#5b6675;font-size:12px;font-weight:600}}'];
end
