function T = table(F, L)
%TABLE How far a design is: each part with the state of each step.
%   T = gbd.status.table(F, L) for the facts F (gbd.status.facts) and the log L (gbd.status.Log) is a
%   matrix of structs, a row per part and a column per step (gbd.status.steps), with the fields
%     row, step   their ids
%     state       'done', 'finding' (done, and a condition is not met), 'uncertain' (done, and something
%                 could not be evaluated), 'todo' (not done yet), 'again' (it was done for something that
%                 has changed since), 'none' (the part has no such step) or 'wait' (F.fea is [])
%     why_tr/en   why, in one sentence, and for 'again' what changed
%     act         what to press (gbd.status.actions), '' for nothing
%     do_tr/en    the sentence that names the page and its button, '' without act
%     page        the page a click opens
%   Nothing is calculated here. The states come from what the app has kept: the full check, the finite
%   element results, the materials, the housing sizing, the edited parts, the CATIA job and its drawings.
%   A step that was complete is noted in L with what it was done for. When its results no longer count,
%   the state is 'again', and L says what changed. Without a design T is empty.

[rows, columns] = gbd.status.steps();
T = struct('row', {}, 'step', {}, 'state', {}, 'why_tr', {}, 'why_en', {}, 'act', {}, 'do_tr', {}, 'do_en', {}, 'page', {});
if isempty(F.res)
    return
end
place = places();
for r = 1:numel(rows)
    for c = 1:numel(columns)
        [row, step] = deal(rows(r).id, columns(c).id);
        switch step
            case 'size'
                x = sizeOf(F, row);
            case 'strength'
                x = strengthOf(F, row, place);
            case 'fea'
                x = feaOf(F, row, place);
            case 'material'
                x = materialOf(F, row, place);
            case 'drawing'
                x = drawingOf(F, row, place);
            case 'catia'
                x = catiaOf(F, row);
        end
        x = remembered(F, L, x, [row '_' step]);
        T(r, c) = cellOf(row, step, x);
    end
end
end

function t = cellOf(row, step, x)
% The cell as the page shows it.
page = x.page;
do = {'', ''};
if ~isempty(x.act)
    [to, do] = gbd.status.actions(x.act);
    if isempty(page)
        page = to;
    end
end
t = struct('row', row, 'step', step, 'state', x.state, 'why_tr', x.why{1}, 'why_en', x.why{2}, 'act', x.act, ...
    'do_tr', do{1}, 'do_en', do{2}, 'page', page);
end

function x = finding(state, why, act, page, full, mark)
% What is known of a step now: its state, the reason, what to press, the page of a click, whether the
% step is complete, and what tells its results from others.
x = struct('state', state, 'why', {why}, 'act', act, 'page', page, 'full', full, 'mark', mark);
end

function x = remembered(F, L, x, cell)
% The state against what is known of the step before.
now = F.snap;
if x.full
    note(L, cell, x.mark, now);
    if F.stale                                      % the result shown is that of other inputs
        new = now;
        new.inputs = F.inputs;
        x = again(x, gbd.status.changed(now, new), 'calc');
    end
elseif strcmp(x.state, 'todo') || strcmp(cell, 'agb_size') && strcmp(x.state, 'none')
    old = of(L, cell);
    if ~isempty(old) && isequal(engineOf(old), engineOf(now))   % another engine is another gearbox
        act = x.act;
        if isempty(act)
            act = 'box';
        end
        x = again(x, gbd.status.changed(old, now), act);
    end
end
if strcmp(x.state, 'again') && isempty(x.why{1})
    x.why = gbd.calc.shared.say('statuspage_why_else');
end
end

function e = engineOf(snap)
e = '';
if isfield(snap.inputs, 'engine_id')
    e = snap.inputs.engine_id;
end
end

function x = again(x, why, act)
[x.state, x.why, x.act, x.page] = deal('again', why, act, '');
end

% ---------------------------------------------------------------- the steps

function x = sizeOf(F, row)
% The sizes: the design has those of most parts. The walls of the housing and the planet carrier are
% sized on a page of their own, and the accessory gearbox is a calculation of its own.
say = @gbd.calc.shared.say;
x = finding('done', say('statuspage_size_done'), '', 'design.result', true, F.snap.design);
if any(strcmp(row, {'housing', 'carrier'}))
    x.page = 'cad.mounts';
    if ~F.sized
        x = finding('todo', say(['statuspage_size_' row]), 'housing', '', false, '');
    elseif F.other && strcmp(row, 'housing')
        x = finding('again', say('statuspage_size_bearings'), 'housing', '', false, '');
    elseif F.open && strcmp(row, 'carrier')
        p = gbd.calc.shared.toolbox('pde');
        x = finding('todo', say('statuspage_size_carrier'), 'housing', '', false, '');
        if ~p.ok                                         % sizing the housing once more would not do it
            x = finding('uncertain', {p.reason_tr, p.reason_en}, '', 'cad.mounts', false, '');
        end
    else
        x.why = say('statuspage_size_loads');
        x.mark = F.snap.sized;
    end
elseif strcmp(row, 'agb')
    x = finding('none', say('statuspage_size_no_box'), '', 'design.agb', false, '');
    if F.box == 1
        x = finding('done', say('statuspage_size_box'), '', 'design.agb', true, F.snap.box);
    elseif F.box == 0
        x = finding('finding', say('statuspage_size_box_none'), '', 'design.agb', true, F.snap.box);
    end
end
x = withoutPart(F, row, x);
end

function x = strengthOf(F, row, place)
say = @gbd.calc.shared.say;
if strcmp(row, 'agb') && F.box < 1
    x = finding('none', say('statuspage_size_no_box'), '', 'design.agb', false, '');
    return
end
x = withoutPart(F, row, fromCheck(F, row, 'strength', place, true));
weak = F.edits(strcmp({F.edits.row}, row) & [F.edits.weaker]);
if ~isempty(weak) && any(strcmp(x.state, {'done', 'finding', 'uncertain', 'todo'}))
    why = say('statuspage_why_weaker', {strjoin({weak.name_tr}, ', '), strjoin({weak.name_en}, ', ')});
    x = finding('again', why, 'edit', '', false, '');
end
end

function x = feaOf(F, row, place)
% The finite element analyses of the part: those of the detailed check, else the stored ones.
say = @gbd.calc.shared.say;
p = place(strcmp({place.row}, row) & strcmp({place.column}, 'fea'));
x = finding('none', say('statuspage_no_step'), '', '', false, '');
if isempty(p) || any(strcmp(row, {'carrier', 'planets'})) && ~F.planets
    return
end
if ~isempty(F.check) && strcmp(F.check.tier, 'final')
    x = fromCheck(F, row, 'fea', place, false);
    if x.full
        x.page = 'design.fea';
        return
    end
end
if isempty(F.fea)                                   % their keys are not known yet (gbd.status.facts)
    x = finding('wait', say('statuspage_fea_wait'), '', 'design.fea', false, '');
    return
end
p = p(startsWith({p.tool}, 'advanced.'));             % a condition of the full check alone has no stored result
ids = strrep({p.tool}, 'advanced.', '');
R = cellfun(@(id) F.fea.(id), ids, 'UniformOutput', false);
R = [R{:}];
[n, there] = deal(sum([R.n]), sum([R.found]));
if n == 0
    x = finding('uncertain', say('statuspage_fea_no_values'), '', 'design.fea', false, '');
elseif there == 0
    x = finding('todo', say('statuspage_fea_todo'), 'fea', '', false, '');
elseif there < n
    x = finding('todo', say('statuspage_fea_part', there, n), 'fea', '', false, '');
else
    k = find(strcmp({R.state}, 'finding'), 1);
    [state, why] = deal('finding', []);
    if isempty(k)
        k = find(strcmp({R.state}, 'not_evaluated'), 1);
        state = 'uncertain';
    end
    if isempty(k)
        [state, why] = deal('done', say('statuspage_fea_done', n));
    else
        why = {R(k).why_tr, R(k).why_en};
        if isempty(why{1})
            why = say('statuspage_fea_open');
        end
    end
    x = finding(state, why, '', 'design.fea', true, strjoin({R.mark}, ' '));
end
end

function x = materialOf(F, row, place)
% The materials of the part and their heat treatment.
say = @gbd.calc.shared.say;
x = finding('none', say('statuspage_no_step'), '', '', false, '');
of = struct('gears', {{'gear', 'ring'}}, 'planets', {{'race', 'pin'}}, 'carrier', {{'carrier'}}, 'shafts', {{'shaft'}}, ...
    'bearings', {{'race'}}, 'housing', {{'housing'}});
if ~isfield(of, row)
    return
end
if ~isfield(F.res, 'materials') || isempty(fieldnames(F.res.materials))
    x = finding('uncertain', say('statuspage_material_old'), 'calc', '', false, '');
    return
end
[bad, grades] = deal([], {});
for p = gbd.mat.inputs()
    if ~any(strcmp(p.part, of.(row))) || ~isfield(F.res.materials, p.part)
        continue
    end
    m = F.res.materials.(p.part);
    grades{end + 1} = char(m.grade); %#ok<AGROW>
    if ~m.ok
        bad = [bad, p]; %#ok<AGROW>
    end
end
if ~isempty(bad)
    x = finding('finding', say('statuspage_material_bad', {lowerFirst(bad(1).label_tr, 'tr'), lowerFirst(bad(1).label_en, 'en')}), ...
        'materials', '', true, strjoin(grades, ' '));
    x = withoutPart(F, row, x);
    return
end
x = fromCheck(F, row, 'material', place, false);
if ~x.full && ~strcmp(x.state, 'todo') || strcmp(x.state, 'none')
    x = finding('done', say('statuspage_material_done', strjoin(grades, ', ')), '', 'design.materials', true, '');
elseif strcmp(x.state, 'finding')
    [x.act, x.page] = deal('heat', '');
elseif strcmp(x.state, 'done')
    [x.why, x.page] = deal(say('statuspage_material_done', strjoin(grades, ', ')), 'design.materials');
end
x.mark = strjoin(grades, ' ');
x = withoutPart(F, row, x);
end

function x = drawingOf(F, row, place)
% The tolerances (manufacturability, fits, chain of the gaps) and the drawings of the part.
say = @gbd.calc.shared.say;
x = finding('none', say('statuspage_no_step'), '', '', false, '');
if strcmp(row, 'agb') && F.box < 1
    return
end
c = fromCheck(F, row, 'drawing', place, false);
if strcmp(c.state, 'finding')
    x = c;
    [x.act, x.page] = deal('dfm', '');
    x = withoutPart(F, row, x);
    return
end
s = F.sheets(strcmp({F.sheets.row}, row));
if strcmp(row, 'whole') && isempty(s)
    x = finding('todo', say('statuspage_drawing_todo'), 'draw', '', false, '');
elseif isempty(s)
    x = finding('todo', say('statuspage_drawing_todo'), 'draw', '', false, '');
    if any(strcmp(row, {'planets', 'bearings'}))        % bought parts have no drawing of their own
        x = c;
        if strcmp(row, 'planets')                       % and planet bearings no fit that is checked
            x = finding('none', say('statuspage_no_step'), '', '', false, '');
        end
    end
elseif ~F.job.current
    x = finding('again', gbd.status.changed(F.job.snap, F.snap), 'draw', '', false, '');
elseif any(strcmp({s.state}, 'not_drawn'))
    x = finding('todo', say('statuspage_drawing_written'), 'draw', '', false, '');
else
    x = built(s, 'draw', 'cad.drawings', 'drawing', F.job.mark);
end
x = withoutPart(F, row, x);
end

function x = catiaOf(F, row)
% The parts CATIA has built, against the plan they were made of.
say = @gbd.calc.shared.say;
x = finding('none', say('statuspage_no_step'), '', '', false, '');
if strcmp(row, 'agb') && F.box < 1 || strcmp(row, 'oil') && ~F.oil
    return
end
s = F.job.parts(strcmp({F.job.parts.row}, row));
if strcmp(row, 'whole')                             % the assembly
    s = F.job.whole;
end
if isempty(F.job.mark) || isempty(s) && ~strcmp(row, 'whole')
    x = finding('todo', say('statuspage_catia_todo'), 'catia', '', false, '');
elseif ~F.job.current
    x = finding('again', gbd.status.changed(F.job.snap, F.snap), 'catia', '', false, '');
elseif isempty(s) || any(strcmp({s.state}, 'none'))
    x = finding('todo', say('statuspage_catia_written'), 'catia', '', false, '');
else
    x = built(s, 'catia', 'cad.parts', 'catia', F.job.mark);
end
x = withoutPart(F, row, x);
end

function x = built(s, act, page, kind, mark)
% What the comparison of the drawn parts or sheets s with their plan says.
say = @gbd.calc.shared.say;
bad = s(~strcmp({s.state}, 'pass'));
if isempty(bad)
    x = finding('done', say(['statuspage_' kind '_done'], numel(s)), '', page, true, mark);
elseif any(strcmp({bad.state}, {'finding'}))
    x = finding('finding', say(['statuspage_' kind '_differs'], nnz(strcmp({bad.state}, 'finding'))), act, '', true, mark);
else
    x = finding('uncertain', say(['statuspage_' kind '_open'], numel(bad)), act, '', true, mark);
end
end

% ---------------------------------------------------------------- the full check

function x = fromCheck(F, row, column, place, judged)
% What the full check says of a part in a step. judged: the conditions of the detailed check count too.
say = @gbd.calc.shared.say;
A = F.check;
if isempty(A) || ~isfield(A, 'checks')
    x = finding('todo', say('statuspage_check_todo'), 'fast', '', false, '');
    return
end
R = A.checks;
hit = arrayfun(@(c) isAt(place, c.tool, c.id, c.part_en, row, column), R.checks);
byPart = ismember({R.checks.tool}, {'production.heat', 'production.dfm'});
ran = unique({R.checks(byPart).tool});                      % the production tools that gave anything
R.checks = R.checks(~byPart | hit);
own = unique(strcat({R.checks.tool}, ':', {R.checks.id}));
k = gbd.audit.criteria(F.limits);
k = k(ismember({k.id}, R.ids));
keep = false(size(k));
for j = 1:numel(k)
    in = cellfun(@(e) isEntryAt(place, e, row, column, ran, own), k(j).from);
    k(j).from = k(j).from(in);
    keep(j) = any(in);
end
k = k(keep);
x = finding('none', say('statuspage_no_step'), '', '', false, '');
if isempty(k)
    return
end
E = gbd.audit.evaluate(k, R);
state = {E.state};
cause = {E.cause};
mark = sprintf('%s %s', F.snap.sized, A.tier);
page = 'design.audit';
bad = E(strcmp(state, 'fail'));
later = strcmp(state, 'not_evaluated') & strcmp(cause, 'later');
open = E(strcmp(state, 'not_evaluated') & ~later);
good = nnz(ismember(state, {'pass', 'cured'}));
if ~isempty(bad)
    names = {strjoin({bad(1:min(2, end)).name_tr}, ', '), strjoin({bad(1:min(2, end)).name_en}, ', ')};
    x = finding('finding', say('statuspage_check_bad', numel(bad), names), 'conditions', '', ~any(later), mark);
elseif any(later)
    x = finding('todo', say('statuspage_check_later', good, nnz(later)), 'final', '', false, '');
    if good == 0
        x.why = say('statuspage_check_all_later', nnz(later));
    end
elseif ~isempty(open)
    x = finding('uncertain', say('statuspage_check_open', numel(open), {open(1).name_tr, open(1).name_en}), '', page, true, mark);
    if ~A.complete
        x = finding('todo', say('statuspage_check_stopped'), A.tier, '', false, '');
    end
elseif good > 0
    x = finding('done', say('statuspage_check_done', good), '', page, true, mark);
elseif judged
    x = finding('uncertain', say('statuspage_check_nothing'), '', page, true, mark);
end
end

function tf = isEntryAt(place, e, row, column, ran, own)
% Whether a condition reads something of the part: '<tool>:<check>@<load>'. The checks of the
% production tools name their part themselves: such a condition belongs to the parts it has a check for
% (own), and to every part when its tool gave nothing (not in ran).
t = regexp(e, '^([^:]+):(\w+)', 'tokens', 'once');
if any(strcmp(t{1}, {'production.heat', 'production.dfm'}))
    p = place(strcmp({place.tool}, t{1}));
    tf = strcmp(p(1).column, column) && (~any(strcmp(t{1}, ran)) || any(strcmp(own, [t{1} ':' t{2}])));
else
    tf = isAt(place, t{1}, t{2}, '', row, column);
end
end

function tf = isAt(place, tool, id, part, row, column)
p = place(strcmp({place.tool}, tool));
if isempty(p)
    p = struct('row', 'whole', 'column', 'strength');   % a new calculation: shown with the whole gearbox
else
    own = strcmp({p.check}, id);
    if ~any(own)
        own = strcmp({p.check}, '*');
    end
    p = p(find(own, 1));
end
if strcmp(p.row, 'part')
    p.row = gbd.status.rowOf(part);
end
tf = strcmp(p.row, row) && strcmp(p.column, column);
end

function x = withoutPart(F, row, x)
% A gearbox without a planetary stage has neither planet bearings nor a carrier.
if any(strcmp(row, {'planets', 'carrier'})) && ~F.planets
    x = finding('none', gbd.calc.shared.say('statuspage_no_planets'), '', '', false, '');
end
end

function p = places()
% data/status/checks.csv: which condition belongs to which part and step.
persistent kept
if isempty(kept)
    file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'status', 'checks.csv');
    t = readtable(file, 'Delimiter', ';', 'TextType', 'char', 'Format', '%s%s%s%s', 'Encoding', 'UTF-8');
    kept = reshape(table2struct(t), 1, []);
end
p = kept;
end

function t = lowerFirst(t, lang)
% The name of a material input inside a sentence.
if strcmp(lang, 'tr')
    t(1) = strrep(strrep(t(1), 'I', 'ı'), 'İ', 'i');
end
t(1) = lower(t(1));
end
