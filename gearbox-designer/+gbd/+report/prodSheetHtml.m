function html = prodSheetHtml(Q, k, lang)
%PRODSHEETHTML The production sheet of a part as one HTML page.
%   html = gbd.report.prodSheetHtml(Q, k, lang) is the sheet of the part Q.items(k) of the
%   production plan Q (gbd.prod.plan, gbd.prod.shape) in lang, 'tr' or 'en': a whole UTF-8
%   HTML document that needs no other file, laid out for A4 upright. In this order:
%     - the name, number, quantity, material, blank, mass and size of the part, the design,
%       blank lines for the work order, and the sentence that this is a preliminary output;
%     - the points to watch: every finding with what to do, and how many subjects were not
%       evaluated;
%     - the part: its drawing with numbered surfaces, their table with fit and roughness
%       (Q.settings.proposals) and the data of its teeth;
%     - material, blank and heat treatment;
%     - the steps: number, operation and machine, purpose, acceptance criterion, time of one
%       piece [min] and an empty cell for signature and date; then the operations left out;
%     - the inspection: what, allowed values, method, after which step, and an empty cell for
%       the measured value;
%     - the results of the checks, the subjects that were not evaluated with their reasons,
%       and the sources of the information.
%   The texts give the work without addressing the reader, as every report of the app does.
%   A bought part has a purchase section in place of material, blank and heat treatment.
%   A limit that rests on an assumption is marked as unverified, what was not evaluated stands
%   only in its own section and never among the results. Prices are not on the sheet
%   (gbd.report.prodSheets has them). Table headings repeat on every page, no row is cut by a
%   page end; page number, part and the preliminary sentence stand in the page margins. The
%   page holds no date: the same plan gives the same page. gbd.report.printPdf prints it.
%   Error gbd:report:lang for a language other than 'tr' and 'en'.

lang = checkLang(lang);
it = Q.items(k);
part = it.part;
bought = strcmp(it.mfg, 'bought');
S = struct('id', {}, 'body', {});
S(end + 1) = struct('id', 'part', 'body', partSection(Q, it, lang));
if bought
    S(end + 1) = struct('id', 'purchase', 'body', purchase(part, lang));
else
    S(end + 1) = struct('id', 'material', 'body', materialSection(it, lang));
end
S(end + 1) = struct('id', 'steps', 'body', steps(Q, it, lang));
S(end + 1) = struct('id', 'inspection', 'body', inspection(it, lang));
[body, open] = checks(it, lang);
if ~isempty(body)
    S(end + 1) = struct('id', 'checks', 'body', body);
end
open = [open; uncovered(Q, part, lang)];
S(end + 1) = struct('id', 'open', 'body', openSection(open, lang));
S(end + 1) = struct('id', 'sources', 'body', sources(Q, k, lang));

out = cell(1, numel(S));
for i = 1:numel(S)
    head = ['sec_' S(i).id];
    if bought && strcmp(S(i).id, 'steps')
        head = 'sec_steps_bought';
    end
    out{i} = sprintf('<section class="%s">\n<h2><span>%d</span>%s</h2>\n%s</section>\n', S(i).id, i, ...
        esc(say(head, lang)), S(i).body);
end
name = part.(['name_' lang]);
title = strtrim(strjoin({say('kicker', lang), part.partNo, name}, ' '));
html = [sprintf(['<!DOCTYPE html>\n<html lang="%s">\n<head>\n<meta charset="utf-8">\n' ...
    '<meta name="viewport" content="width=device-width, initial-scale=1">\n<style>\n%s</style>\n' ...
    '<title>%s</title>\n</head>\n<body>\n<main>\n'], lang, css(Q, part, lang), esc(title)), ...
    header(Q, it, lang), watch(it, size(open, 1), find(strcmp({S.id}, 'open')), lang), [out{:}], ...
    sprintf('</main>\n</body>\n</html>\n')];
end

% ---------------------------------------------------------------- the head of the sheet

function s = header(Q, it, lang)
p = it.part;
facts = {say('qty', lang), num(p.qty, lang)};
if ~isempty(it.grade)
    facts(end + 1, :) = {say('material', lang), it.grade.name};
elseif isempty(p.bearing) && ~isempty(p.material) && ~isempty(it.route.ops)
    facts(end + 1, :) = {say('material', lang), gbd.cad.material(p.material).(['name_' lang])};
end
[from, mass] = deal('blank', 'mass');
if strcmp(it.mfg, 'bought')
    [from, mass] = deal('supply', 'blank_mass');
end
facts(end + 1, :) = {say(from, lang), gbd.ui.str(gbd.prod.blankKey(it), lang)};
if ~isnan(p.mass_kg)
    facts(end + 1, :) = {say(mass, lang), [gbd.ui.fmt(p.mass_kg, lang, 'Significant', 3) ' kg']};
end
if strcmp(p.kind, 'block')
    x = cellfun(@(id) len(p.params(strcmp({p.params.name}, id)).value, lang), {'length', 'width', 'height'}, 'UniformOutput', false);
    whole = [strjoin(x, ' × ') ' mm'];
else
    E = gbd.prod.envelope(p);
    whole = sprintf('Ø%s × %s mm', len(E.D, lang), len(E.L, lang));
end
facts(end + 1, :) = {say('size', lang), whole};
cells = cellfun(@(a, b) sprintf('<div><dt>%s</dt><dd>%s</dd></div>', esc(a), esc(gbd.ui.upperFirst(b, lang))), ...
    facts(:, 1), facts(:, 2), 'UniformOutput', false);
line = {sprintf(say('project', lang), Q.project), sprintf(say('design', lang), gbd.ui.fmtNumbers(Q.design_line, lang))};
line = line(~cellfun(@isempty, {Q.project, Q.design_line}));
s = sprintf(['<header>\n<div class="top"><div><p class="kicker">%s</p>\n<h1>%s</h1></div>\n' ...
    '<div class="partno"><span>%s</span>%s</div></div>\n<dl class="facts">%s</dl>\n<p class="design">%s</p>\n' ...
    '<p class="fields"><span>%s</span><span>%s</span></p>\n<p class="prelim">%s</p>\n</header>\n'], ...
    esc(say('kicker', lang)), esc(p.(['name_' lang])), esc(say('part_no', lang)), esc(numberOf(p, lang)), [cells{:}], ...
    prose(strjoin(line, '  ·  ')), esc(say('order', lang)), esc(say('lot', lang)), ...
    esc(gbd.ui.str('production_disclaimer', lang)));
end

function s = watch(it, open, section, lang)
% The findings of the part and the number of subjects that were not evaluated.
rows = {};
for f = reshape(it.part.findings, 1, [])
    rows{end + 1} = sprintf('<li>%s</li>\n', prose(gbd.ui.sentence(f.(['msg_' lang]), lang))); %#ok<AGROW>
end
for c = [every(it), num2cell(reshape(it.inspection, 1, []))]
    c = c{1}; %#ok<FXSET>
    if strcmp(c.state, 'finding')
        [why, action] = deal(c.(['reason_' lang]), '');
        if isfield(c, 'evidence_tr')
            [why, action] = deal(c.(['evidence_' lang]), c.(['action_' lang]));
        end
        label = 'label_';
        if ~isfield(c, 'label_tr')
            label = 'name_';               % a line of the inspection
        end
        rows{end + 1} = sprintf('<li><strong>%s.</strong> %s', prose(gbd.ui.upperFirst(c.([label lang]), lang)), ...
            prose(gbd.ui.sentence(why, lang))); %#ok<AGROW>
        if ~isempty(action)
            rows{end} = [rows{end} ' <span class="todo">' prose(gbd.ui.sentence(sprintf(say('action', lang), gbd.ui.upperFirst(action, lang)), lang)) '</span>'];
        end
        rows{end} = [rows{end} sprintf('</li>\n')];
    end
end
class = 'watch';
if isempty(rows)
    class = 'watch calm';
    if open > 0
        class = 'watch amber';
    end
    if any(cellfun(@(c) strcmp(c.state, 'pass'), every(it)))
        rows = {sprintf('<li>%s</li>\n', esc(say('watch_none', lang)))};
    end
end
if open > 0
    rows{end + 1} = sprintf('<li class="open">%s</li>\n', esc(sprintf(say('watch_open', lang), num(open, lang), num(section, lang))));
end
s = sprintf('<section class="%s">\n<h2>%s</h2>\n<ul>\n%s</ul>\n</section>\n', class, esc(say('watch', lang)), [rows{:}]);
end

% ---------------------------------------------------------------- the part

function s = partSection(Q, it, lang)
p = it.part;
[svg, marks] = partSvg(p, lang);
if isempty(svg)
    names = {'D', 'd', 'bore', 'd_bore', 'd_main', 'L', 'length', 'width', 'height', 'wall', 'n_bends', 'bend_r'};
    rows = cell(0, 2);
    for q = reshape(p.params, 1, [])
        if any(strcmp(q.name, names))
            rows(end + 1, :) = {say(['dim_' q.name], lang), strtrim([len(q.value, lang) ' ' erase(q.unit, '–')])}; %#ok<AGROW>
        end
    end
    why = 'no_drawing';
    if ~isempty(p.features)
        why = 'no_section';
    end
    s = [sprintf('<p class="intro">%s</p>\n', esc(say(why, lang))), pairs(rows)];
    return
end
intro = 'part_intro';
if isempty(marks)
    intro = 'envelope_intro';
end
s = [sprintf('<p class="intro">%s</p>\n', esc(say(intro, lang))), svg];
T = [];
P = Q.settings.proposals;
if isa(P, 'containers.Map') && isKey(P, p.id)
    T = P(p.id);
end
seen = marks(~isnan([marks.no]));
if ~isempty(seen)
    head = {'col_no', 'col_surface', 'col_d', 'col_place'};
    wide = [6 38 22 34];
    if ~isempty(T)
        head = [head, {'col_fit', 'col_ra'}];
        wide = [6 34 14 20 11 15];
    end
    rows = cell(numel(seen), 1);
    for k = 1:numel(seen)
        m = seen(k);
        name = surfaceName(m.type, lang);
        if m.count > 1
            name = sprintf(say('places', lang), name, num(m.count, lang));
        else
            name = strtrim([name ' ' regexp(m.ids{1}, '(?<=_)\d+$', 'match', 'once')]);
        end
        place = len(m.from, lang);
        if m.to - m.from > 1e-6
            place = sprintf(say('between', lang), len(m.from, lang), len(m.to, lang));
        end
        cells = {sprintf('<span class="ballnote">%d</span>', m.no), esc(name), esc(len(m.d, lang)), esc(place)};
        if ~isempty(T)
            cells = [cells, {esc(textOf(T.fits, m.ids, 'class', lang)), esc(textOf(T.surfaces, m.ids, 'Ra', lang))}]; %#ok<AGROW>
        end
        rows{k} = row(cells, [0 0 1 1 3 1]);
    end
    s = [s, sprintf('<h3>%s</h3>\n', esc(say('surfaces', lang))), tableOf(head, wide, [0 0 1 1 3 1], {[rows{:}]}, lang)];
    if isempty(T) && strcmp(p.make_buy, 'make')
        s = [s, sprintf('<p class="note">%s</p>\n', esc(say('no_proposals', lang)))];
    end
end
if ~isempty(p.gear)
    s = [s, sprintf('<div class="keep"><h3>%s</h3>\n%s</div>\n', esc(say('teeth', lang)), pairs(toothRows(p.gear, lang)))];
end
end

function s = surfaceName(type, lang)
% The word for a type of surface, a plain one for a type this sheet does not know.
T = gbd.ui.str(lang);
if ~isfield(T, ['prodsheet_surface_' type])
    type = 'other';
end
s = T.(['prodsheet_surface_' type]);
end

function s = textOf(list, ids, field, lang)
% The value a proposal gives one of the surfaces ids, a dash for none.
s = '–';
for q = reshape(list, 1, [])
    if any(strcmp(q.surfaceId, ids))
        s = q.(field);
        if isnumeric(s)
            s = num(s, lang);
        end
        return
    end
end
end

function rows = toothRows(g, lang)
% The data of the teeth: name with its symbol, value.
mm = @(x) [len(x, lang) ' mm'];
type = 'teeth_external';
if g.internal
    type = 'teeth_internal';
end
helix = say('teeth_spur', lang);
if g.beta ~= 0
    helix = sprintf(say(['teeth_' g.hand], lang), [num(g.beta, lang) '°']);
end
rows = {'type', '', say(type, lang); 'z', 'z', num(g.z, lang); 'mn', 'm_{n}', mm(g.mn)
    'alpha', '\alpha_{n}', [num(g.alpha_n, lang) '°']; 'beta', '\beta', helix; 'x', 'x', num(g.x, lang)
    'b', 'b', mm(g.b); 'd', 'd', mm(g.d); 'da', 'd_{a}', mm(g.da); 'df', 'd_{f}', mm(g.df)};
for k = 1:size(rows, 1)
    symbol = '';
    if ~isempty(rows{k, 2})
        symbol = [' <i>' gbd.ui.sym(rows{k, 2}, 'html') '</i>'];
    end
    rows{k, 1} = struct('html', [esc(say(['teeth_' rows{k, 1}], lang)) symbol]);
end
rows = rows(:, [1 3]);
end

% ---------------------------------------------------------------- material and purchase

function s = materialSection(it, lang)
% Three columns: the material, the blank, the heat treatment.
[g, B, h] = deal(it.grade, it.blank, it.heat);
rows = cell(0, 2);
if ~isempty(g)
    rows = {say('grade', lang), g.name; 'AMS', strrep(g.ams, 'AMS ', ''); 'EN', g.en
        say('wnr', lang), g.wnr; 'UNS', g.uns; say('condition', lang), g.(['condition_' lang])
        say('rm', lang), range(g.Rm_MPa, NaN, 'MPa', lang); say('rp', lang), range(g.Rp02_MPa, NaN, 'MPa', lang)};
end
if isempty(rows)
    list = sprintf('<p>%s</p>\n', esc(say('no_grade', lang)));
else
    list = pairs(rows);
end
material = sprintf('<div><h3>%s</h3>\n%s</div>\n', esc(say('material', lang)), list);

form = B.shape;
if isempty(form)
    form = 'unknown';                      % a part whose plan could not be made
end
form = say(['shape_' form], lang);
if ~strcmp(B.shape, 'pipe')
    form = [word('mfg', it.mfg, lang) ', ' form];
end
rows = {say('shape', lang), form};
if strcmp(B.shape, 'stepped')
    rows(end + 1, :) = {say('blank_size', lang), sprintf(say('blank_stepped', lang), len(B.D, lang), len(B.L, lang))};
elseif strcmp(B.shape, 'die')
    hole = say('blank_nohole', lang);
    if B.d > 0
        hole = ['Ø' len(B.d, lang)];
    end
    rows(end + 1, :) = {say('blank_size', lang), sprintf(say('blank_die', lang), len(B.D, lang), hole, len(B.L, lang))};
elseif strcmp(B.shape, 'plate')
    rows(end + 1, :) = {say('blank_size', lang), sprintf(say('blank_plate', lang), len(B.L, lang), len(B.D, lang), len(B.d, lang))};
elseif any(strcmp(B.shape, {'tube', 'pipe'}))
    rows(end + 1, :) = {say('blank_size', lang), sprintf(say('blank_hollow', lang), len(B.D, lang), len(B.d, lang), len(B.L, lang))};
else
    rows(end + 1, :) = {say('blank_size', lang), sprintf(say('blank_solid', lang), len(B.D, lang), len(B.L, lang))};
end
mass = @(m) [gbd.ui.fmt(m, lang, 'Significant', 3) ' kg'];
if isempty(B.shape)
    rows = rows(1, :);
else
    rows = [rows; {say('blank_mass', lang), mass(B.mass_kg)
        say('blank_chip', lang), mass(B.mass_kg * (1 - B.V_part / B.V_blank))
        say('blank_ratio', lang), gbd.ui.fmt(round(B.V_blank / B.V_part, 2), lang)}];
end
blank = sprintf('<div><h3>%s</h3>\n%s</div>\n', esc(say('blank', lang)), pairs(rows));

if isempty(h) || strcmp(h.process, 'none')
    heat = sprintf('<p>%s</p>\n', esc(say('heat_none', lang)));
else
    rows = {say('heat_process', lang), word('heat', h.process, lang)
        say('heat_depth', lang), range(h.depth_lo, h.depth_hi, 'mm', lang)};
    if h.stock > 0
        rows = [rows; {say('heat_before', lang), range(h.before_lo, h.before_hi, 'mm', lang)
            say('heat_stock', lang), range(h.stock, h.stock, 'mm', lang)}];
    end
    rows = [rows; {say('heat_limit', lang), range(h.limit_HV(1), h.limit_HV(end), 'HV', lang)
        say('heat_case', lang), range(h.case_HRC(1), h.case_HRC(end), 'HRC', lang)
        say('heat_case', lang), nitridedHardness(h, g, lang)
        say('heat_core', lang), range(h.core_HRC(1), h.core_HRC(end), 'HRC', lang)
        say('heat_grade', lang), h.iso_grade}];
    if ~isnan(h.time_h)
        rows(end + 1, :) = {say('heat_time', lang), sprintf(say('hours', lang), gbd.ui.fmt(h.time_h, lang, 'Significant', 3))};
    end
    heat = pairs(rows);
end
s = sprintf('<div class="three">\n%s%s<div><h3>%s</h3>\n%s</div>\n</div>\n', material, blank, esc(say('heat', lang)), heat);
if ~isempty(g) && ~isempty(g.(['note_' lang]))
    s = [s, sprintf('<p class="note"><strong>%s:</strong> %s</p>\n', esc(say('note', lang)), prose(g.(['note_' lang])))];
end
end

function s = nitridedHardness(h, g, lang)
% The hardness of a nitrided surface, which the grade gives in HV; '' for any other.
s = '';
if strcmp(h.process, 'nitride') && isfield(g, 'case_HV') && ~isnan(g.case_HV)
    s = sprintf(say('about', lang), [num(g.case_HV, lang) ' HV']);
end
end

function s = purchase(p, lang)
s = sprintf('<p class="intro">%s</p>\n', esc(say('purchase_intro', lang)));
b = p.bearing;
if isempty(b)
    return
end
s = [s, pairs({say('designation', lang), b.designation; say('catalog', lang), b.catalog_ref
    say('dim_d', lang), [num(b.d, lang) ' mm']; say('dim_D', lang), [num(b.D, lang) ' mm']
    say('dim_L', lang), [num(b.B, lang) ' mm']})];
wants = gbd.cad.plan.wantsText(b, lang);
if ~isempty(wants)
    s = [s, sprintf('<p>%s: %s</p>\n', esc(say('wants', lang)), esc(strjoin(wants, '; ')))];
end
if p.representative
    s = [s, sprintf('<p class="todo">%s</p>\n', esc(say('not_selected', lang)))];
end
end

% ---------------------------------------------------------------- the steps

function s = steps(Q, it, lang)
r = it.route;
[time, outside] = gbd.prod.stepTimes(it);
rows = cell(1, numel(r.ops));
for k = 1:numel(r.ops)
    o = r.ops(k);
    name = sprintf('<strong>%s</strong>', esc(o.(['name_' lang])));
    machine = named('machines', 'id', o.machine, lang);
    if ~isempty(machine)
        name = [name '<br><span class="sub">' esc(machine) '</span>']; %#ok<AGROW>
    end
    if strcmp(o.origin, 'kullanıcı')
        name = [name '<br><span class="tag">' esc(say('by_user', lang)) '</span>']; %#ok<AGROW>
    end
    gate = prose(gbd.ui.sentence(o.(['gate_' lang]), lang));
    if ~isempty(o.spec)
        gate = strjoin([{gate}, {['<span class="sub">' esc(o.spec) '</span>']}], '<br>');
        gate = regexprep(gate, '^<br>', '');
    end
    minutes = num(round(time(k), double(time(k) < 10)), lang);        % whole minutes from ten on
    if outside(k)
        minutes = say('outside', lang);
    end
    rows{k} = row({num(o.no, lang), name, prose(gbd.ui.sentence(o.(['why_' lang]), lang)), orDash(gate), esc(minutes), ''}, ...
        [1 0 0 0 1 2]);
end
s = [sprintf('<p class="intro">%s</p>\n', esc(say('steps_intro', lang))), ...
    tableOf({'col_no', 'col_step', 'col_why', 'col_gate', 'col_time', 'col_sign'}, [5 19 30 25 8 13], [1 0 0 0 1 0], ...
    {[rows{:}]}, lang)];
t = it.cost.time_min;
if ~all(outside)
    total = say('time_unknown', lang);
    if ~isnan(t)
        total = sprintf(say('time_total', lang), num(round(t), lang), num(round(t / 60, 1), lang));
        if it.cost.time_hi > it.cost.time_lo
            total = [total ' ' sprintf(say('time_range', lang), num(round(it.cost.time_lo / 60, 1), lang), ...
                num(round(it.cost.time_hi / 60, 1), lang))];
        end
    end
    note = say('time_note', lang);
    if isequal(Q.settings.batch > 1, true)
        note = [sprintf(say('batch', lang), num(Q.settings.batch, lang)) ' ' note];
    end
    s = [s, sprintf('<p class="total"><strong>%s</strong> %s</p>\n', esc(total), esc(note))];
end
if any(~cellfun(@isempty, {r.ops.spec}))
    s = [s, sprintf('<p class="intro">%s</p>\n', esc(say('spec_note', lang)))];
end
if ~isempty(r.skipped)
    rows = arrayfun(@(q) row({['<strong>' esc(named('operations', 'op', q.op, lang)) '</strong>'], ...
        prose(gbd.ui.sentence(q.(['why_' lang]), lang))}, [0 0]), reshape(r.skipped, 1, []), 'UniformOutput', false);
    s = [s, sprintf('<div class="keep"><h3>%s</h3>\n<p class="intro">%s</p>\n', esc(say('skipped', lang)), ...
        esc(say('skipped_intro', lang))), tableOf({'col_op', 'col_why_not'}, [27 73], [0 0], {[rows{:}]}, lang), ...
        sprintf('</div>\n')];
end
end

% ---------------------------------------------------------------- inspection and checks

function s = inspection(it, lang)
I = reshape(it.inspection, 1, []);
I = I(~strcmp({I.state}, 'not_evaluated'));
if isempty(I)
    s = sprintf('<p>%s</p>\n', esc(say('inspection_none', lang)));
    return
end
ops = it.route.ops;
bodies = {};
for g = unique({I.group}, 'stable')
    rows = {sprintf('<tr class="group"><td colspan="6">%s</td></tr>\n', esc(word('group', g{1}, lang)))};
    for c = I(strcmp({I.group}, g{1}))
        name = ['<strong>' prose(c.(['name_' lang])) '</strong>'];
        if ~isempty(c.symbol)
            name = [name ' <i>' gbd.ui.sym(c.symbol, 'html') '</i>']; %#ok<AGROW>
        end
        if ~isempty(c.spec)
            name = [name '<br><span class="sub">' esc(c.spec) '</span>']; %#ok<AGROW>
        end
        if ~isempty(c.(['reason_' lang]))
            name = [name '<br><span class="sub">' prose(gbd.ui.sentence(c.(['reason_' lang]), lang)) '</span>']; %#ok<AGROW>
        end
        allowed = range(c.lo, c.hi, c.unit, lang);
        if isempty(allowed)
            allowed = ['<span class="sub">' esc(say('no_number', lang)) '</span>'];
        else
            allowed = ['<strong>' esc(allowed) '</strong>' unverified(c, lang)];
        end
        how = strjoin(cellfun(@(x) prose(gbd.ui.sentence(x, lang)), {c.(['method_' lang]), c.(['sample_' lang])}, ...
            'UniformOutput', false), '<br>');
        after = esc(named('operations', 'op', c.after_op, lang));
        n = find(strcmp({ops.op}, c.after_op), 1, 'last');
        if ~isempty(n)
            after = [num(ops(n).no, lang) ' ' after]; %#ok<AGROW>
        end
        rows{end + 1} = row({num(c.no, lang), name, allowed, how, orDash(after), ''}, [1 0 0 0 0 2]); %#ok<AGROW>
    end
    bodies{end + 1} = [rows{:}]; %#ok<AGROW>
end
s = [sprintf('<p class="intro">%s</p>\n', esc(say('inspection_intro', lang))), ...
    tableOf({'col_no', 'col_what', 'col_allowed', 'col_how', 'col_after', 'col_measured'}, [5 27 16 27 12 13], ...
    [1 0 0 0 0 0], bodies, lang)];
if marksLimits(it, lang)
    s = [s, sprintf('<p class="note">%s</p>\n', esc(say('unverified_note', lang)))];
end
end

function yes = marksLimits(it, lang)
% Whether a limit of the inspection is marked as unverified; the sheet explains the mark once.
yes = false;
for c = reshape(it.inspection, 1, [])
    yes = yes || ~strcmp(c.state, 'not_evaluated') && ~(isnan(c.lo) && isnan(c.hi)) && ~isempty(unverified(c, lang));
end
end

function [s, open] = checks(it, lang)
% The results of the checks by subject, '' without any, and what was not evaluated: rows
% subject, name, reason.
open = cell(0, 3);
bodies = {};
marked = false;
lists = {'heat', []; 'route', it.route.checks; 'dfm', it.dfm};
if ~isempty(it.heat)
    lists{1, 2} = it.heat.checks;
end
for k = 1:3
    rows = {};
    for c = reshape(lists{k, 2}, 1, [])
        why = c.(['reason_' lang]);
        if isfield(c, 'evidence_tr') && ~isempty(c.(['evidence_' lang]))
            why = c.(['evidence_' lang]);
        end
        if strcmp(c.state, 'not_evaluated')
            open(end + 1, :) = {word('group', lists{k, 1}, lang), c.(['label_' lang]), why}; %#ok<AGROW>
            continue
        end
        digits = digitsOf(c.value, c.limit);
        limit = quantity(c.limit, c.unit, lang, digits);
        if ~strcmp(limit, '–')
            tag = unverified(c, lang);
            marked = marked || ~isempty(tag);
            limit = [esc(limit) tag];
        end
        name = ['<strong>' prose(gbd.ui.upperFirst(c.(['label_' lang]), lang)) '</strong>'];
        if isfield(c, 'formula') && ~isempty(c.formula)
            name = [name '<br><span class="sub">' prose(gbd.ui.texText(c.formula, lang)) '</span>']; %#ok<AGROW>
        end
        state = sprintf('<span class="%s">%s</span>', c.state, esc(gbd.ui.upperFirst(word('state', c.state, lang), lang)));
        rows{end + 1} = row({name, state, esc(quantity(c.value, c.unit, lang, digits)), limit, ...
            orDash(prose(gbd.ui.sentence(why, lang)))}, [0 0 1 1 0]); %#ok<AGROW>
    end
    if ~isempty(rows)
        bodies{end + 1} = [sprintf('<tr class="group"><td colspan="5">%s</td></tr>\n', ...
            esc(word('group', lists{k, 1}, lang))), rows{:}]; %#ok<AGROW>
    end
end
for c = reshape(it.inspection, 1, [])
    if strcmp(c.state, 'not_evaluated')
        open(end + 1, :) = {word('group', c.group, lang), c.(['name_' lang]), c.(['reason_' lang])}; %#ok<AGROW>
    end
end
s = '';
if ~isempty(bodies)
    s = [sprintf('<p class="intro">%s</p>\n', esc(say('checks_intro', lang))), ...
        tableOf({'col_check', 'col_result', 'col_found', 'col_limit', 'col_explanation'}, [22 10 10 13 45], ...
        [0 0 1 1 0], bodies, lang)];
    if marked && ~marksLimits(it, lang)
        s = [s, sprintf('<p class="note">%s</p>\n', esc(say('unverified_note', lang)))];
    end
end
end

function open = uncovered(Q, part, lang)
% What the plan does not judge for this part or for any.
open = cell(0, 3);
for u = reshape(Q.uncovered, 1, [])
    if isempty(u.part) || strcmp(u.part, part.id)
        open(end + 1, :) = {word('group', u.group, lang), u.(['name_' lang]), u.(['reason_' lang])}; %#ok<AGROW>
    end
end
end

function s = openSection(open, lang)
if isempty(open)
    s = sprintf('<p>%s</p>\n', esc(say('open_none', lang)));
    return
end
rows = cell(1, size(open, 1));
for k = 1:numel(rows)
    rows{k} = row({['<strong>' prose(gbd.ui.upperFirst(open{k, 2}, lang)) '</strong>'], esc(open{k, 1}), ...
        prose(gbd.ui.sentence(open{k, 3}, lang))}, [0 0 0]);
end
s = [sprintf('<p class="intro">%s</p>\n', esc(say('open_intro', lang))), ...
    tableOf({'col_check', 'col_subject', 'col_reason'}, [30 22 48], [0 0 0], {[rows{:}]}, lang)];
end

function s = sources(Q, k, lang)
% The sources of everything on the sheet: those of the rows of the part but the prices, and
% the rule files.
Q.items = Q.items(k);
C = gbd.prod.rows(Q, 'sources', lang);
C = C(~strcmp(C(:, 3), word('group', 'cost', lang)), :);
C = C(~strcmp(C(:, 3), word('group', 'rules', lang)), 3:5);
T = gbd.ui.str(lang);
rules = cell(1, numel(Q.versions));        % the rule files by name, in one line
for i = 1:numel(rules)
    v = Q.versions(i);
    name = strrep(v.file, '_', ' ');
    if isfield(T, ['prodsheet_rule_' v.file])
        name = T.(['prodsheet_rule_' v.file]);
    end
    rules{i} = sprintf(say('rule', lang), name, v.version);
end
if ~isempty(rules)
    C(end + 1, :) = {word('group', 'rules', lang), sprintf(say('rules', lang), strjoin(rules, ', ')), ''};
end
rows = cell(1, size(C, 1));
for i = 1:numel(rows)
    subject = esc(C{i, 1});
    if i > 1 && strcmp(C{i, 1}, C{i - 1, 1})
        subject = '';                      % the same as above
    end
    rows{i} = row({subject, esc(C{i, 2}), orDash(esc(C{i, 3}))}, [0 0 0]);
end
s = [sprintf('<p class="intro">%s</p>\n', esc(say('sources_intro', lang))), ...
    tableOf({'col_subject', 'col_source', 'col_basis'}, [17 72 11], [0 0 0], {[rows{:}]}, lang)];
end

function C = every(it)
% Every check of a part as cells: heat treatment, route, manufacturability.
C = [num2cell(reshape(it.route.checks, 1, [])), num2cell(reshape(it.dfm, 1, []))];
if ~isempty(it.heat)
    C = [num2cell(reshape(it.heat.checks, 1, [])), C];
end
end

% ---------------------------------------------------------------- texts and values

function s = say(id, lang)
s = gbd.ui.str(['prodsheet_' id], lang);
end

function s = word(kind, id, lang)
% A word of the production dictionary.
s = gbd.ui.str(['production_' kind '_' id], lang);
end

function s = named(file, key, id, lang)
% The name of an operation or a machine; '' for none.
s = '';
if ~isempty(id)
    T = gbd.prod.data(file);
    s = char(T.(['name_' lang])(T.(key) == string(id)));
end
end

function s = numberOf(part, lang)
% The number of the part, or that it has none yet.
s = part.partNo;
if isempty(s)
    s = say('no_part_no', lang);
end
end

function s = len(x, lang)
% A length of the design [mm], to a thousandth.
s = num(round(x, 3), lang);
end

function s = num(x, lang)
% A number with up to seven digits, so that a tolerance is not rounded; a dash when not known.
s = '–';
if ~isempty(x) && ~any(isnan(x))
    s = gbd.ui.valueText(double(x), lang, 'Significant', 7);
end
end

function n = digitsOf(value, limit)
% The significant digits a value and its limit are shown with: four, more where they would
% otherwise read as equal or the other way round.
n = 4;
if ~(isnumeric(value) && isscalar(value) && isnumeric(limit) && isscalar(limit))
    return
end
while n < 7 && isfinite(value - limit) && ...
        sign(round(value, n, 'significant') - round(limit, n, 'significant')) ~= sign(value - limit)
    n = n + 1;
end
end

function s = quantity(x, unit, lang, digits)
% The value of a check with its unit, a text as it is.
if ischar(x) || isstring(x)
    s = char(x);
    return
end
s = '–';
if ~isempty(x) && ~any(isnan(x))
    s = gbd.ui.valueText(double(x), lang, 'Significant', digits);
end
if ~strcmp(s, '–')
    s = gbd.ui.withUnit(s, unit, lang);
end
end

function s = range(lo, hi, unit, lang)
% Two limits and their unit in words; '' when neither is known.
if any(strcmp(unit, {'–', '-'}))
    unit = '';
end
if isnan(lo) && isnan(hi)
    s = '';
elseif isnan(hi)
    s = strtrim(sprintf(say('at_least', lang), [num(lo, lang) ' ' unit]));
elseif isnan(lo)
    s = strtrim(sprintf(say('at_most', lang), [num(hi, lang) ' ' unit]));
elseif lo == hi
    s = strtrim([num(lo, lang) ' ' unit]);
elseif lo == -hi
    s = strtrim(['±' num(hi, lang) ' ' unit]);
else
    s = strtrim([sprintf(say('between', lang), num(lo, lang), num(hi, lang)) ' ' unit]);
end
end

function s = unverified(c, lang)
% The mark of a limit that rests on an assumption of the app.
s = '';
if ~isfield(c, 'source_tr') || isempty(c.source_tr)
    return
end
from = regexp(c.source_tr, '^Sınır:(.*)Yöntem:', 'tokens', 'once');   % an inspection line names both
if isempty(from)
    from = {c.source_tr};
end
if strcmp(gbd.prod.basis(from{1}), 'assumption')
    s = ['<br><span class="tag">' esc(say('unverified', lang)) '</span>'];
end
end

function s = prose(s)
s = gbd.ui.prose(s, 'html');
end

function s = orDash(s)
if isempty(s)
    s = '–';
end
end

% ---------------------------------------------------------------- HTML

function s = row(cells, kind)
% A table row; kind 1 for a number, 2 for an empty cell to be filled in by hand, 3 for a
% short text in the middle of its cell.
class = {'', ' class="num"', ' class="fill"', ' class="mid"'};
s = cell(1, numel(cells));
for k = 1:numel(cells)
    s{k} = sprintf('<td%s>%s</td>', class{1 + kind(k)}, cells{k});
end
s = [sprintf('<tr>%s</tr>', [s{:}]), newline];
end

function s = tableOf(heads, wide, kind, bodies, lang)
% A table: the ids of its headings, the widths of its columns [%], their kind as in row, its
% bodies of rows.
class = {'', ' class="num"', '', ' class="mid"'};
cols = arrayfun(@(w) sprintf('<col style="width:%g%%">', w), wide, 'UniformOutput', false);
th = cell(1, numel(heads));
for k = 1:numel(heads)
    th{k} = sprintf('<th%s>%s</th>', class{1 + kind(k)}, esc(say(heads{k}, lang)));
end
bodies = cellfun(@(b) sprintf('<tbody>\n%s</tbody>\n', b), bodies, 'UniformOutput', false);
s = sprintf('<table>\n<colgroup>%s</colgroup>\n<thead><tr>%s</tr></thead>\n%s</table>\n', [cols{:}], [th{:}], [bodies{:}]);
end

function s = pairs(rows)
% Names and values, those without a value left out; a name may be a struct with html.
s = '';
for k = 1:size(rows, 1)
    if ~isempty(rows{k, 2})
        name = rows{k, 1};
        if isstruct(name)
            name = name.html;
        else
            name = esc(name);
        end
        class = '';
        if numel(rows{k, 2}) > 40
            class = ' class="long"';       % under its name, not beside it
        end
        s = [s, sprintf('<div%s><dt>%s</dt><dd>%s</dd></div>\n', class, name, prose(rows{k, 2}))]; %#ok<AGROW>
    end
end
s = sprintf('<dl class="pairs">\n%s</dl>\n', s);
end

function s = css(Q, part, lang)
% The style of the sheet; the margins of the printed pages name part, project and page.
q = @(t) ['"' regexprep(char(t), {'\\', '"', '[\r\n<]'}, {'\\\\', '\\"', ' '}) '"'];
s = [ ...
    '@page{size:A4;margin:15mm 12mm 14mm;' ...
    '@top-left{content:' q(strjoin([repmat({part.partNo}, 1, ~isempty(part.partNo)), {part.(['name_' lang])}], '  ·  ')) ';font:bold 8.5pt Arial,sans-serif;color:#1b3b63}' ...
    '@top-right{content:' q([say('kicker', lang) '  ·  ' char(Q.project)]) ';font:8pt Arial,sans-serif;color:#4a5665}' ...
    '@bottom-left{content:' q(gbd.ui.str('production_disclaimer', lang)) ';font:8pt Arial,sans-serif;color:#4a5665}' ...
    '@bottom-right{content:' q([say('page', lang) ' ']) ' counter(page) " / " counter(pages);font:8pt Arial,sans-serif;color:#4a5665}}' newline ...
    '@page:first{margin-top:10mm;@top-left{content:none}@top-right{content:none}}' newline ...
    '*{box-sizing:border-box}html{-webkit-print-color-adjust:exact;print-color-adjust:exact}' newline ...
    'body{margin:0;background:#fff;color:#1d2733;font:9.2pt/1.38 Arial,sans-serif}' newline ...
    'main{max-width:186mm;margin:0 auto;overflow-wrap:anywhere}p{margin:0}strong{font-weight:700}' newline ...
    '.top{display:flex;justify-content:space-between;align-items:flex-end;gap:8mm;border-bottom:.7mm solid #1b3b63;padding-bottom:2mm}' newline ...
    '.kicker{font-size:9pt;font-weight:700;color:#4a5665}h1{margin:.5mm 0 0;font-size:21pt;line-height:1.12}' newline ...
    '.partno{flex:none;max-width:70mm;border:.5mm solid #1b3b63;border-radius:1.5mm;padding:1mm 4mm 1.4mm;font-size:16pt;font-weight:700;line-height:1.15}' newline ...
    '.partno span{display:block;font-size:8pt;font-weight:400;color:#4a5665}' newline ...
    'dl{margin:0}dt{color:#4a5665}dd{margin:0}' newline ...
    '.facts{display:flex;justify-content:space-between;gap:5mm;margin:2.6mm 0 1.6mm}.facts dt{font-size:8pt}.facts dd{font-size:11pt;font-weight:700}' newline ...
    '.design{color:#4a5665;font-size:8.5pt}' newline ...
    '.fields{display:flex;gap:8mm;margin:2.6mm 0}.fields span{flex:1;border-bottom:.25mm solid #6b7786;padding-bottom:.6mm;color:#4a5665}' newline ...
    '.prelim{margin:2mm 0;padding:1mm 2.5mm;background:#eef1f5;font-weight:700;font-size:8.8pt}' newline ...
    '.watch{border:.4mm solid #b42318;border-left-width:2mm;border-radius:1mm;padding:1.6mm 3.5mm 2mm;margin:2.6mm 0;break-inside:avoid}' newline ...
    '.watch h2{margin:0 0 .8mm;font-size:11.5pt;color:#b42318}.watch ul{margin:0;padding-left:4.5mm}.watch li{margin:.7mm 0}' newline ...
    '.calm{border-color:#16794a}.calm h2{color:#16794a}.amber{border-color:#9a6700}.amber h2{color:#7a5200}.watch .open{color:#7a5200}' newline ...
    'h2{margin:5mm 0 1.4mm;font-size:13pt;line-height:1.2;color:#1b3b63;break-after:avoid}' newline ...
    'h2 span{display:inline-block;min-width:6.5mm;margin-right:2mm;padding:.3mm 1mm;background:#1b3b63;color:#fff;border-radius:1mm;font-size:11pt;text-align:center}' newline ...
    'h3{margin:2.6mm 0 .8mm;font-size:9.8pt;break-after:avoid}.intro{margin:0 0 1.6mm;break-after:avoid}' newline ...
    '.note,.total{margin-top:1.4mm;break-before:avoid}.note,.sub{color:#4a5665}.sub{font-size:8pt}.keep{break-inside:avoid}' newline ...
    '.todo{font-weight:700}.tag{display:inline-block;margin-top:.4mm;padding:0 .8mm;border:.25mm solid #9a6700;border-radius:.8mm;color:#7a5200;font-size:7.4pt;overflow-wrap:normal}' newline ...
    'table{width:100%;border-collapse:collapse;table-layout:fixed}thead{display:table-header-group}' newline ...
    'tr{break-inside:avoid}tbody{break-inside:auto}.group{break-after:avoid}' newline ...
    'th{padding:1mm 1.4mm;text-align:left;vertical-align:bottom;font-size:8.4pt;line-height:1.2;background:#1b3b63;color:#fff;overflow-wrap:normal}' newline ...
    'table{font-size:8.8pt;line-height:1.32}td{padding:.8mm 1.4mm;vertical-align:top;border-bottom:.2mm solid #c3cad3}.num{text-align:right}th.mid,td.mid{text-align:center}' newline ...
    '.group td{font-weight:700;background:#eef1f5;padding:.7mm 1.4mm}td.fill{height:9mm;border:.25mm solid #6b7786}' newline ...
    '.pass{color:#16794a;font-weight:700}.finding{color:#b42318;font-weight:700}' newline ...
    '.pairs{columns:2;column-gap:8mm}.pairs>div{display:flex;justify-content:space-between;gap:3mm;padding:.55mm 0;border-bottom:.2mm solid #dde2e8;break-inside:avoid}' newline ...
    '.pairs dt{flex:1 1 0;min-width:min-content;overflow-wrap:normal}.pairs dd{flex:0 1 auto;max-width:82%;text-align:right;font-weight:700}' newline ...
    '.pairs .long{display:block}.pairs .long dd{max-width:none;text-align:left;font-weight:400}.material{break-inside:avoid}.sources table{font-size:7.8pt}.sources td{padding:.5mm 1.4mm}' newline ...
    '.three{display:grid;grid-template-columns:1fr 1fr 1.25fr;gap:7mm}.three h3{margin-top:0;border-bottom:.4mm solid #1b3b63}.three .pairs{columns:1}' newline ...
    '.ballnote{display:inline-block;width:4.4mm;height:4.4mm;line-height:4.2mm;border:.3mm solid #1b3b63;border-radius:50%;text-align:center;font-weight:700;font-size:8pt;color:#1b3b63}' newline ...
    'svg.part{display:block;width:100%;height:auto;break-inside:avoid}' newline ...
    'svg .metal{fill:#e6ebf1;stroke:none}svg .void{fill:#fff}svg .solid{stroke:#1d2733;stroke-width:1.3;stroke-linejoin:round}' newline ...
    'svg path.solid:not(.metal):not(.void),svg .teeth,svg .thin:not(.void),svg circle.solid:not(.metal):not(.void),svg .hidden{fill:none}' newline ...
    'svg .teeth{stroke:#1d2733;stroke-width:1.3}svg .thin{stroke:#1d2733;stroke-width:.8}svg .hatch{fill:none;stroke:#5b6b80;stroke-width:.5}' newline ...
    'svg .axis{fill:none;stroke:#b42318;stroke-width:.7;stroke-dasharray:12 3 2 3}svg .hidden{stroke:#1d2733;stroke-width:.8;stroke-dasharray:5 3}' newline ...
    'svg .lead,svg .ext{stroke:#1b3b63;stroke-width:.6}svg .dot,svg .arrow{fill:#1b3b63}svg .ball{fill:#fff;stroke:#1b3b63;stroke-width:1.1}' newline ...
    'svg text{font-family:Arial,sans-serif;fill:#1d2733;text-anchor:middle}svg .ballno{font-size:10.5px;font-weight:700;fill:#1b3b63}' newline ...
    'svg .dim{font-size:11.5px}svg .cap{font-size:11.5px;fill:#4a5665}' newline ...
    '@media screen{body{background:#e9edf2;padding:4mm 0}main{max-width:210mm;background:#fff;padding:10mm 12mm}}' newline];
end
