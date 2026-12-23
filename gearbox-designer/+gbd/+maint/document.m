function B = document(M)
%DOCUMENT The maintenance handbook of a design as a report document.
%   B = gbd.maint.document(M), M of gbd.maint.plan, is a document as gbd.report.doc.new gives
%   one, for gbd.report.doc.html and gbd.report.printPdf, with chapters of its own in place of
%   the nine sections. It is written for a mechanic or a student who has not seen the app.
%   The chapters follow the contents a manual has by 14 CFR 33, Appendix A, A33.3:
%     unknowns      what the design does not know; it stands first
%     description   the gearbox with its parts                              (a)(1), (2)
%     servicing     the oil, what the gauges show, where to look            (a)(5)
%     schedule      every job with its time                                 (a)(6)
%     period        why the box is opened when it is, and the choice
%     line          the jobs on the aircraft
%     trouble       signs of trouble, and what to do after an event         (a)(7)
%     monitoring    the vibration
%     order         taking apart and putting together                       (a)(8), (b)(1), (5)
%     tools                                                                 (a)(9), (b)(8)
%     shop          the jobs in the workshop                                (b)(2)
%     limits        new sizes and limits                                    (b)(3), (4)
%     torques                                                               (b)(5)
%     trial         after the overhaul                                      (b)(6)
%     storage                                                               (b)(7)
%     sources
%   The foot of every page says that it is no approved maintenance document.
%   Error gbd:maint:noDesign for a plan without a design.

if ~M.ok
    error('gbd:maint:noDesign', '%s', strjoin(say('maintpage_no_design'), ' / '));
end
B = gbd.report.doc.new('maintenance', say('maintdoc_title'), 'Kicker', say('maintdoc_kicker', M.facts(strcmp({M.facts.id}, 'arrangement')).value), ...
    'Foot', say('maintdoc_foot'));
C = {
    'unknowns', unknowns(M)
    'description', description(M)
    'servicing', servicing(M)
    'schedule', schedule(M)
    'period', period(M)
    'line', jobs(M, 'line')
    'trouble', trouble(M)
    'monitoring', monitoring(M)
    'order', order(M)
    'tools', tools(M)
    'shop', jobs(M, 'shop')
    'limits', limits(M)
    'torques', torques(M)
    'trial', trial(M)
    'storage', storage(M)
    'sources', sources(M)};
S = struct('id', C(:, 1), 'title_tr', '', 'title_en', '', 'why_tr', '-', 'why_en', '-', 'blocks', C(:, 2));
for k = 1:numel(S)
    t = say(['maintdoc_ch_' S(k).id], hoursOf(M.period.value));
    if strcmp(S(k).id, 'period') && isnan(M.period.value)
        t = say('maintdoc_ch_period_open');
    end
    [S(k).title_tr, S(k).title_en] = t{:};
end
B.sections = reshape(S, 1, []);
B.lead = lead(M, B.sections);
end

% ---------------------------------------------------------------- the front page

function b = lead(M, S)
if isnan(M.period.value)
    b = {big('maintdoc_lead_open')};
else
    b = {big('maintdoc_lead', hoursOf(M.period.value)), para(M.period.reason_tr, M.period.reason_en)};
end
b = [b, {words('maintdoc_lead_not_approved'), words('maintdoc_lead_read')}];
tr = cell(1, numel(S));
en = tr;
for k = 1:numel(S)
    about = say(['maintdoc_about_' S(k).id]);
    tr{k} = sprintf('%d. %s. %s', k, noMark(S(k).title_tr), about{1});
    en{k} = sprintf('%d. %s. %s', k, noMark(S(k).title_en), about{2});
end
b{end + 1} = gbd.report.doc.text(tr, en);
end

function b = unknowns(M)
D = arrayfun(@(u) {{u.text_tr, u.text_en}, {u.where_tr, u.where_en}}, M.unknowns, 'UniformOutput', false);
b = {words('maintdoc_unknowns_intro', numel(D)), ...
    gbd.report.doc.table(vertcat(D{:}), columns({'what', 'text', 58; 'where', 'text', 42}))};
end

% ---------------------------------------------------------------- the gearbox and its oil

function b = description(M)
[~, list] = gbd.maint.section([], 'tr', M.P);
D = arrayfun(@(p) {p.no, {p.name_tr, p.name_en}, p.qty, partJobs(M, p.id)}, list, 'UniformOutput', false);
F = gbd.maint.figures(M);
b = [{words('maintdoc_description_intro')}, factsTable(M.facts), {drawing(F, 'section'), ...
    gbd.report.doc.table(vertcat(D{:}), columns({'no', 'number', 8; 'part', 'text', 52; 'count', 'number', 10; ...
    'jobs', 'text', 30}), 'Title', say('maintdoc_parts_title'))}];
end

function t = partJobs(M, id)
% The numbers of the jobs that look at a part of the plan.
kind = M.P.parts(strcmp({M.P.parts.id}, id)).kind;
JOBS = struct('gear', {{'gears'}}, 'ring', {{'gears'}}, 'shaft', {{'shafts'}}, 'carrier', {{'carrier'}}, ...
    'pin', {{'planet_rollers', 'planet_plain'}}, 'bearing', {{'bearings'}}, 'housing', {{'housing'}});
ids = {};
if isfield(JOBS, kind)
    ids = JOBS.(kind);
end
if startsWith(id, 'planet_rollers')
    ids = {'planet_rollers'};
elseif startsWith(id, 'prop_shaft')
    ids = {'prop_shaft_crack', 'prop_seal', 'shafts'};
elseif startsWith(id, {'sun', 'planet'}) && strcmp(kind, 'gear')
    ids = {'gears', 'sun_planets'};
end
n = [M.jobs(ismember({M.jobs.id}, ids)).no];
t = strjoin(arrayfun(@(k) sprintf('%d', k), n, 'UniformOutput', false), ', ');
t = {t, t};
end

function b = factsTable(R)
D = cell(numel(R), 4);
for k = 1:numel(R)
    D(k, :) = {{R(k).label_tr, R(k).label_en}, valueOf(R(k).value), R(k).unit, {R(k).note_tr, R(k).note_en}};
end
b = {gbd.report.doc.table(D, columns({'quantity', 'text', 36; 'value', 'number', 48; 'unit', 'text', 16; 'note', 'note', []}))};
end

function b = servicing(M)
D = arrayfun(@(p) {{p.label_tr, p.label_en}, {p.where_tr, p.where_en}, jobNumbers(M, p.jobs)}, M.points, 'UniformOutput', false);
b = [{words('maintdoc_servicing_intro')}, factsTable(M.oil), {gbd.report.doc.table(vertcat(D{:}), ...
    columns({'part', 'text', 24; 'place', 'text', 56; 'jobs', 'text', 20}), 'Title', say('maintdoc_points_title'))}];
end

function t = jobNumbers(M, ids)
n = [M.jobs(ismember({M.jobs.id}, ids)).no];
t = say('maintdoc_job_elsewhere');
if ~isempty(n)
    s = strjoin(arrayfun(@(k) sprintf('%d', k), n, 'UniformOutput', false), ', ');
    t = {s, s};
end
end

% ---------------------------------------------------------------- when

function b = schedule(M)
D = cell(numel(M.jobs), 5);
for k = 1:numel(M.jobs)
    j = M.jobs(k);
    D(k, :) = {say(['maintdoc_level_' j.level]), j.no, {j.title_tr, j.title_en}, gbd.maint.whenText(j.interval), ...
        say(['maintdoc_basis_' j.interval.basis])};
end
b = {words('maintdoc_schedule_intro'), gbd.report.doc.table(D, columns({'level', 'group', []; 'no', 'number', 6; ...
    'job', 'text', 34; 'when', 'text', 40; 'basis', 'text', 20})), words('maintdoc_schedule_basis')};
end

function b = period(M)
F = gbd.maint.figures(M);
b = cellfun(@(tr, en) para(tr, en), reshape(M.why.text_tr, 1, []), reshape(M.why.text_en, 1, []), 'UniformOutput', false);
if ~any(strcmp({F.id}, 'chance'))
    return
end
b = [b(1:4), {drawing(F, 'chance')}, b(5), {drawing(F, 'share')}, b(6:end)];
I = M.life.items;
D = cell(numel(I), 6);
for k = 1:numel(I)
    i = I(k);
    chance = NaN;
    if isfinite(i.L10_h) && isfinite(M.period.value)
        one = gbd.maint.life('set', i.L10_h, i.kind);
        chance = floor(1000 * gbd.maint.life('reliability', one, M.period.value) + 1e-6) / 10;
    end
    life = floor(i.L10_h);
    note = {i.note_tr, i.note_en};
    if ~isfinite(i.L10_h)
        life = {'—', '—'};
    end
    D(k, :) = {{i.label_tr, i.label_en}, i.count, life, chance, round(100 * i.share), note};
end
b{end + 1} = gbd.report.doc.table(D, columns({'part', 'text', 42; 'count', 'number', 10; 'L10', 'number', 16; ...
    'chance', 'number', 18; 'share', 'number', 14; 'why', 'note', []}), 'Title', say('maintdoc_lives_title'));
b{end + 1} = head('maintdoc_choice_title');
R = M.rel;
b = [b, cellfun(@(tr, en) para(tr, en), reshape(R.text_tr([1 3 4 6]), 1, []), reshape(R.text_en([1 3 4 6]), 1, []), 'UniformOutput', false)];
b{end + 1} = drawing(F, 'period');
D = cell(height(R.rows), 3);
for k = 1:height(R.rows)
    r = R.rows(k, :);
    D(k, :) = {r.pct, {char(r.text_tr), char(r.text_en)}, {char(r.source_tr), char(r.source_en)}};
end
b{end + 1} = gbd.report.doc.table(D, columns({'pct', 'number', 14; 'meaning', 'text', 86; 'source', 'note', []}), ...
    'Title', say('maintdoc_percent_title'));
b{end + 1} = head('maintdoc_duty_title');
b{end + 1} = para(M.duty.note_tr, M.duty.note_en);
end

% ---------------------------------------------------------------- the jobs

function b = jobs(M, level)
% Each job with what is done, why, when, with what, and what to do with a finding.
b = {words(['maintdoc_' level '_intro'])};
for j = M.jobs(strcmp({M.jobs.level}, level))
    b{end + 1} = headOf(sprintf('%d. %s', j.no, j.title_tr), sprintf('%d. %s', j.no, j.title_en)); %#ok<AGROW>
    items = {say('maintdoc_item_what', {j.what_tr, j.what_en}); say('maintdoc_item_why', {j.why_tr, j.why_en}); whenItem(j)};
    if ~isempty(j.parts)
        items{end + 1, 1} = say('maintdoc_item_parts', partList(j.parts)); %#ok<AGROW>
    end
    items{end + 1, 1} = say('maintdoc_item_found', {j.found_tr, j.found_en}); %#ok<AGROW>
    items{end + 1, 1} = say('maintdoc_item_tools', joined({j.tools.name_tr}, {j.tools.name_en})); %#ok<AGROW>
    if isnan(j.minutes)
        items{end + 1, 1} = say('maintdoc_item_time_open', j.people); %#ok<AGROW>
    else
        items{end + 1, 1} = say('maintdoc_item_time', 5 * round(j.minutes / 5), j.people); %#ok<AGROW>
    end
    items = vertcat(items{:});
    b{end + 1} = gbd.report.doc.text(items(:, 1), items(:, 2)); %#ok<AGROW>
    b = [b, examples(j.interval.examples)]; %#ok<AGROW>
end
end

function t = whenItem(j)
% When the job is due. The reason of the overhaul has a chapter of its own; what is not known
% stands in the first chapter.
i = j.interval;
switch i.basis
    case {'condition', 'published'}
        t = say('maintdoc_item_when', {i.reason_tr, i.reason_en});
    case 'none'
        t = say('maintdoc_item_when_none');
    case 'computed'
        t = say('maintdoc_item_when_overhaul', hoursOf(i.value));
        if strcmp(j.id, 'overhaul')
            t = say('maintdoc_item_when_chapter', gbd.maint.whenText(i));
        end
    otherwise
        t = say('maintdoc_item_when', strcat(gbd.maint.whenText(i), {'. '}, {i.reason_tr, i.reason_en}));
end
end

function t = partList(P)
one = @(p, lang) sprintf('%s (%d)', p.(['label_' lang]), p.count);
t = {strjoin(arrayfun(@(p) one(p, 'tr'), P, 'UniformOutput', false), ', '), ...
    strjoin(arrayfun(@(p) one(p, 'en'), P, 'UniformOutput', false), ', ')};
end

function b = examples(E)
b = {};
if ~isempty(E)
    b = {gbd.report.doc.text(gbd.ui.str('maintdoc_examples', 'tr'), gbd.ui.str('maintdoc_examples', 'en'), 'Style', 'note'), ...
        gbd.report.doc.text({E.text_tr}, {E.text_en}, 'Style', 'note')};
end
end

% ---------------------------------------------------------------- trouble

function b = trouble(M)
b = {words('maintdoc_trouble_intro'), head('maintdoc_symptoms_title')};
D = arrayfun(@(s) {{s.sign_tr, s.sign_en}, {s.causes_tr, s.causes_en}, {s.steps_tr, s.steps_en}}, M.symptoms, 'UniformOutput', false);
b{end + 1} = gbd.report.doc.table(vertcat(D{:}), columns({'sign', 'text', 20; 'causes', 'text', 36; 'steps', 'text', 44}));
b = [b, {head('maintdoc_events_title'), words('maintdoc_events_intro')}];
for e = M.events
    b{end + 1} = headOf(e.title_tr, e.title_en); %#ok<AGROW>
    b{end + 1} = para(e.about_tr, e.about_en); %#ok<AGROW>
    if strcmp(e.state, 'not_evaluated')
        b{end + 1} = para(e.reason_tr, e.reason_en); %#ok<AGROW>
    end
    if isnan(e.zones(1).lo)
        z = e.zones(1);
        items = [say('maintdoc_item_what', {z.do_tr, z.do_en}); say('maintdoc_item_why', {z.why_tr, z.why_en})];
        b{end + 1} = gbd.report.doc.text(items(:, 1), items(:, 2)); %#ok<AGROW>
    else
        D = arrayfun(@(z) {rangeOf(z), {z.do_tr, z.do_en}, {z.why_tr, z.why_en}}, e.zones, 'UniformOutput', false);
        b{end + 1} = gbd.report.doc.table(vertcat(D{:}), columns({['range_' e.id], 'text', 34; 'do', 'text', 66; ...
            'why', 'note', []})); %#ok<AGROW>
        b{end + 1} = firstParts(e); %#ok<AGROW>
    end
    b = [b, examples(e.examples)]; %#ok<AGROW>
end
end

function b = firstParts(e)
% The parts in the order they reach their limit, so that the mechanic knows which one to
% replace.
one = e.zones(1).lo_abs / e.zones(1).lo;    % the unit for one per cent
D = cell(numel(e.parts), 4);
for k = 1:numel(e.parts)
    p = e.parts(k);
    D(k, :) = {{p.label_tr, p.label_en}, digits4(100 * p.ratio), withUnit(100 * p.ratio * one, e.zones(1).abs_unit), ...
        {p.cause_tr, p.cause_en}};
end
b = gbd.report.doc.table(D, columns({'part', 'text', 50; 'ratio', 'number', 25; 'absolute', 'number', 25; 'cause', 'note', []}), ...
    'Title', say(['maintdoc_first_parts_' e.id]));
end

function t = withUnit(x, unit)
t = strcat(digits4(x), {[' ' unit]});
end

function t = rangeOf(z)
% A range in per cent and in its unit.
f = @(x, lang) gbd.ui.fmt(x, lang, 'Significant', 4);
t = say('maintdoc_range', {f(z.lo, 'tr'), f(z.lo, 'en')}, {f(z.hi, 'tr'), f(z.hi, 'en')}, ...
    {f(z.lo_abs, 'tr'), f(z.lo_abs, 'en')}, {f(z.hi_abs, 'tr'), f(z.hi_abs, 'en')}, z.abs_unit);
if isinf(z.hi)
    t = say('maintdoc_range_over', {f(z.lo, 'tr'), f(z.lo, 'en')}, {f(z.lo_abs, 'tr'), f(z.lo_abs, 'en')}, z.abs_unit);
end
end

function b = monitoring(M)
F = M.monitoring;
known = F(isfinite([F.hz]));
D = cell(numel(known), 4);
for k = 1:numel(known)
    f = known(k);
    side = {'—', '—'};
    if ~isempty(f.side_hz)
        side = {strjoin(arrayfun(@(x) gbd.ui.fmt(x, 'tr', 'Significant', 4), f.side_hz, 'UniformOutput', false), ' / '), ...
            strjoin(arrayfun(@(x) gbd.ui.fmt(x, 'en', 'Significant', 4), f.side_hz, 'UniformOutput', false), ' / ')};
    end
    D(k, :) = {{f.label_tr, f.label_en}, digits4(f.hz), side, {f.mean_tr, f.mean_en}};
end
b = {words('maintdoc_monitoring_intro'), drawing(gbd.maint.figures(M), 'lines'), gbd.report.doc.table(D, ...
    columns({'line', 'text', 52; 'hz', 'number', 18; 'side', 'number', 30; 'mean', 'note', []}))};
open = F(~isfinite([F.hz]));
if ~isempty(open)
    b{end + 1} = head('maintdoc_monitoring_open');
    b{end + 1} = gbd.report.doc.text(strcat({open.label_tr}, {': '}, {open.reason_tr}), strcat({open.label_en}, {': '}, {open.reason_en}));
end
end

% ---------------------------------------------------------------- the workshop

function b = order(M)
S = M.order;
D = cell(numel(S), 3);
for k = 1:numel(S)
    D(k, :) = {k, {S(k).title_tr, S(k).title_en}, {S(k).apart_tr, S(k).apart_en}};
end
G = cell(numel(S), 3);
for k = 1:numel(S)
    s = S(end + 1 - k);
    G(k, :) = {k, backTitle(s), {s.together_tr, s.together_en}};
end
W = columns({'step', 'number', 8; 'part', 'text', 32; 'do', 'text', 60});
before = say('maintdoc_order_before');
b = {words('maintdoc_order_intro'), head('maintdoc_order_apart'), gbd.report.doc.text(before{:}), ...
    gbd.report.doc.table(D, W), head('maintdoc_order_together'), words('maintdoc_order_back'), gbd.report.doc.table(G, W)};
end

function t = backTitle(s)
% The part of a step without the word for taking it off.
t = {regexprep(s.title_tr, '^[^:]*:\s*', ''), regexprep(s.title_en, '^[^:]*:\s*', '')};
if strcmp(s.id, 'joint')
    t = say('maintdoc_joint_back');
end
end

function b = tools(M)
T = M.tools;
D = cell(numel(T), 4);
for k = 1:numel(T)
    n = strjoin(arrayfun(@(j) sprintf('%d', j.no), M.jobs(ismember({M.jobs.id}, T(k).jobs)), 'UniformOutput', false), ', ');
    D(k, :) = {{T(k).name_tr, T(k).name_en}, {T(k).use_tr, T(k).use_en}, {n, n}, {T(k).size_tr, T(k).size_en}};
end
b = {words('maintdoc_tools_intro'), gbd.report.doc.table(D, columns({'tool', 'text', 34; 'use', 'text', 44; 'jobs', 'text', 22; ...
    'size', 'note', []}))};
end

function b = limits(M)
% One table for each kind of size: how it is measured, why the limit lies there and what to do
% beyond it stand once above the table; a reason that differs from part to part under its row.
b = {words('maintdoc_limits_intro')};
for kind = unique({M.wear.kind}, 'stable')
    W = M.wear(strcmp({M.wear.kind}, kind{1}));
    b{end + 1} = head(['maintdoc_kind_' kind{1}]); %#ok<AGROW>
    items = say('maintdoc_limit_how', {W(1).what_tr, W(1).what_en});
    same = isscalar(unique({W.reason_tr}));
    if same
        items(end + 1, :) = say('maintdoc_limit_why', {W(1).reason_tr, W(1).reason_en}); %#ok<AGROW>
    end
    items(end + 1, :) = say('maintdoc_limit_act', {W(1).act_tr, W(1).act_en}); %#ok<AGROW>
    b{end + 1} = gbd.report.doc.text(items(:, 1), items(:, 2)); %#ok<AGROW>
    D = cell(numel(W), 4);
    for k = 1:numel(W)
        w = W(k);
        [new, limit] = gbd.maint.limitText(w);
        label = {w.label_tr, w.label_en};
        if w.count > 1
            label = strcat(label, {' '}, say('maintdoc_times', w.count));
        end
        reason = {'', ''};
        if ~same
            reason = {w.reason_tr, w.reason_en};
        end
        D(k, :) = {label, new, limit, reason};
    end
    b{end + 1} = gbd.report.doc.table(D, columns({'part', 'text', 50; 'new', 'text', 26; 'limit', 'text', 24; 'reason', 'note', []})); %#ok<AGROW>
    if strcmp(kind{1}, 'tooth')
        b{end + 1} = words('maintdoc_limits_strength'); %#ok<AGROW>
    end
end
end

function b = torques(M)
T = M.torques;
D = cell(numel(T), 5);
for k = 1:numel(T)
    t = T(k);
    size = {'—', '—'};
    if ~isempty(t.size)
        size = say('maintdoc_bolt_size', t.count, t.size, t.class);
    end
    x = say('maintdoc_torque_open');
    if ~isnan(t.torque_Nm)
        x = {[gbd.ui.fmt(t.torque_Nm, 'tr', 'Significant', 3) ' N·m'], [gbd.ui.fmt(t.torque_Nm, 'en', 'Significant', 3) ' N·m']};
    end
    note = {t.reason_tr, t.reason_en};
    if ~isempty(t.examples)
        note = strcat(note, {' '}, say('maintdoc_example', {t.examples(1).text_tr, t.examples(1).text_en}));
    end
    D(k, :) = {{t.label_tr, t.label_en}, size, x, {t.how_tr, t.how_en}, note};
end
b = {words('maintdoc_torques_intro'), gbd.report.doc.table(D, columns({'part', 'text', 30; 'bolt', 'text', 18; 'torque', 'text', 16; ...
    'how', 'text', 36; 'reason', 'note', []}))};
end

function b = trial(M)
b = {words('maintdoc_trial_intro')};
n = @(id) M.jobs(strcmp({M.jobs.id}, id)).no;
back = M.wear(strcmp({M.wear.kind}, 'backlash'));
list = [say('maintdoc_trial_turn'); say('maintdoc_trial_backlash', joined( ...
    arrayfun(@(w) sprintf('%s: %s', w.label_tr, newSize(w, 1)), back, 'UniformOutput', false), ...
    arrayfun(@(w) sprintf('%s: %s', w.label_en, newSize(w, 2)), back, 'UniformOutput', false))); ...
    say('maintdoc_trial_run', n('after_fit')); say('maintdoc_trial_vibration', n('vibration'))];
b{end + 1} = gbd.report.doc.text(list(:, 1), list(:, 2));
end

function s = newSize(w, k)
new = gbd.maint.limitText(w);
s = new{k};
end

function b = storage(M)
S = M.storage;
D = cell(numel(S), 4);
for k = 1:numel(S)
    D(k, :) = {say(['maintdoc_storage_' S(k).when]), k, {S(k).title_tr, S(k).title_en}, {S(k).text_tr, S(k).text_en}};
end
b = {words('maintdoc_storage_intro'), gbd.report.doc.table(D, columns({'when', 'group', []; 'step', 'number', 8; 'title', 'text', 28; ...
    'do', 'text', 64}))};
end

% ---------------------------------------------------------------- the sources

function b = sources(M)
% Every document once, in the order of the chapters: what was read in it, and its address. A
% calculation of the app is no document and is left out.
L = cell(0, 3);
    function take(S)
        for s = reshape(S, 1, [])
            url = '';
            if isfield(s, 'source_url')
                url = s.source_url;
            end
            if ~isempty(url) || (isfield(s, 'kind') && strcmp(s.kind, 'runout'))
                L(end + 1, :) = {s.source_tr, s.source_en, url};
            end
        end
    end
take(M.period);
take(struct('source_tr', cellstr(M.rel.rows.source_tr), 'source_en', cellstr(M.rel.rows.source_en), 'source_url', cellstr(M.rel.rows.source_url)));
take(M.jobs);
for j = M.jobs
    take(j.interval.examples);
end
for e = M.events
    take(e.examples);
end
take(M.symptoms);
take(M.monitoring);
take(M.wear);
for t = M.torques
    take(t.examples);
end
take(M.storage);
key = L(:, 3);
key(cellfun(@isempty, key)) = L(cellfun(@isempty, key), 1);
key = regexprep(key, '_\d+\.html?$', '');     % the pages of one manual
keys = unique(key, 'stable');
C = cell(numel(keys), 2);
for k = 1:numel(keys)
    mine = L(strcmp(key, keys{k}), :);
    for q = 1:2
        C{k, q} = strtrim([together(mine(:, q)) ' ' mine{1, 3}]);
    end
end
b = {words('maintdoc_sources_intro'), gbd.report.doc.text(C(:, 1), C(:, 2), 'Style', 'note'), words('maintdoc_sources_assumed')};
end

function s = together(texts)
% The places of one document in a row, its name only once.
texts = unique(texts, 'stable');
name = nameOf(texts{1});
for k = 2:numel(texts)
    if ~isempty(name) && startsWith(texts{k}, name)
        texts{k} = texts{k}(numel(name) + 1:end);
    end
end
s = strjoin(texts, ' · ');
end

function name = nameOf(text)
% The name of a document with the comma after it: up to the first comma outside brackets that
% comes before a colon; '' without one.
name = '';
open = cumsum(text == '(') - cumsum(text == ')');
stop = find((text == ',' | text == ':') & open == 0, 1);
if ~isempty(stop) && text(stop) == ',' && stop < numel(text)
    name = text(1:stop + 1);
end
end

% ---------------------------------------------------------------- helpers

function b = drawing(F, id)
f = F(strcmp({F.id}, id));
b = gbd.report.doc.figure(f.draw, {'', ''}, {f.note_tr, f.note_en});
end

function W = columns(C)
% The columns of a table: id, type and width; the label is the row maintdoc_col_<id>.
W = struct('id', C(:, 1), 'label_tr', '', 'label_en', '', 'type', C(:, 2), 'width', C(:, 3));
for k = 1:numel(W)
    if ~any(strcmp(W(k).type, {'group', 'note'}))
        t = say(['maintdoc_col_' W(k).id]);
        [W(k).label_tr, W(k).label_en] = t{:};
    end
end
W = reshape(W, 1, []);
end

function x = valueOf(x)
% A value of a table: a text as it is, a number with at most four digits.
if isnumeric(x)
    x = digits4(x);
end
end

function t = digits4(x)
t = {gbd.ui.fmt(x, 'tr', 'Significant', 4), gbd.ui.fmt(x, 'en', 'Significant', 4)};
end

function t = hoursOf(x)
t = {gbd.ui.fmt(x, 'tr'), gbd.ui.fmt(x, 'en')};
end

function t = joined(tr, en)
t = {strjoin(tr, ', '), strjoin(en, ', ')};
end

function s = noMark(s)
% A title without the mark at its end, as a sentence goes on after it.
s = regexprep(s, '[?.]$', '');
end

function b = para(tr, en)
b = gbd.report.doc.text(tr, en);
end

function b = words(key, varargin)
t = say(key, varargin{:});
b = gbd.report.doc.text(t{:});
end

function b = big(key, varargin)
t = say(key, varargin{:});
b = gbd.report.doc.text(t{:}, 'Style', 'big');
end

function b = head(key)
t = say(key);
b = headOf(t{:});
end

function b = headOf(tr, en)
b = gbd.report.doc.text(tr, en, 'Style', 'heading');
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end
