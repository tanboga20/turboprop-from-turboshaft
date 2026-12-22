function [T, left] = tasks(res, ctx)
%TASKS The maintenance jobs of a design, with their parts, intervals and reasons.
%   T = gbd.maint.tasks(res)
%   T = gbd.maint.tasks(res, ctx)
%   [T, left] = gbd.maint.tasks(...)
%
%   res   a gbd.run result
%   ctx   a struct, each field optional: brg, the bearings chosen (gbd.cad.bearingSelections);
%         life (gbd.maint.life; from res and brg without it or when []); reliability_pct and own
%         (gbd.maint.interval); boxes, the gearboxes covered: {'rgb'}, the propeller gearbox,
%         or {'rgb', 'agb'} for a design that has an accessory gearbox too
%   T is a struct array, the jobs on the aircraft first, then those of the workshop. A job
%   whose parts the design does not have is left out. Fields:
%     id, box, level         those of data/maintenance/tasks.csv
%     title, what, why, found   its texts, each _tr and _en
%     parts                  the parts it is done on: key, label_tr, label_en, count, note_tr,
%                            note_en (a bearing: its life and its chance to reach the
%                            interval); 1x0 for a job on the whole box
%     interval               gbd.maint.interval
%     tools                  id, name_tr, name_en of each
%     minutes                the estimated time [min], NaN where none is estimated: the jobs
%                            that depend on the number of bolts and bearings
%     people                 how many are needed
%     source_tr, source_en, source_url
%   left lists the jobs of a gearbox that is not covered: id, title_tr, title_en, reason_tr,
%   reason_en. Without a design both are 0x0.

if nargin < 2
    ctx = struct();
end
T = struct('id', {}, 'box', {}, 'level', {}, 'title_tr', {}, 'title_en', {}, 'what_tr', {}, 'what_en', {}, ...
    'why_tr', {}, 'why_en', {}, 'found_tr', {}, 'found_en', {}, 'parts', {}, 'interval', {}, 'tools', {}, ...
    'minutes', {}, 'people', {}, 'source_tr', {}, 'source_en', {}, 'source_url', {});
left = struct('id', {}, 'title_tr', {}, 'title_en', {}, 'reason_tr', {}, 'reason_en', {});
P = gbd.arch.parts(res);
if isempty(P.arch)
    return
end
if ~isfield(ctx, 'brg')
    ctx.brg = [];
end
if ~isfield(ctx, 'life') || isempty(ctx.life)
    ctx.life = gbd.maint.life(res, ctx.brg);
end
if ~isfield(ctx, 'boxes')
    ctx.boxes = {'rgb'};
end

D = gbd.maint.data('tasks');
for k = 1:height(D)
    d = D(k, :);
    if ~ismember(d.box, ctx.boxes)
        reason = gbd.calc.shared.say(['maint_left_' char(d.box)]);
        left(end + 1) = struct('id', char(d.id), 'title_tr', char(d.title_tr), 'title_en', char(d.title_en), ...
            'reason_tr', reason{1}, 'reason_en', reason{2}); %#ok<AGROW>
        continue
    end
    i = gbd.maint.interval(d, ctx);
    parts = partsOf(char(d.per), P, ctx.life, i);
    if isempty(parts) && d.per ~= "box"
        continue
    end
    t = struct('id', char(d.id), 'box', char(d.box), 'level', char(d.level));
    for f = ["title", "what", "why", "found"] + ["_tr"; "_en"]
        t.(f(1)) = char(d.(f(1)));
        t.(f(2)) = char(d.(f(2)));
    end
    [t.parts, t.interval, t.tools, t.minutes, t.people] = deal(parts, i, toolsOf(d.tools), minutesOf(d.time), d.people);
    for f = ["source_tr", "source_en", "source_url"]
        t.(f) = char(d.(f));
    end
    T(end + 1) = t; %#ok<AGROW>
end
T = T([find(strcmp({T.level}, 'line')), find(strcmp({T.level}, 'shop'))]);
end

function parts = partsOf(per, P, life, i)
% The parts of the design a job is done on.
parts = part();
switch per
    case {'bearing', 'planet_roller', 'planet_plain'}
        planets = endsWith({life.items.key}, '_planets');
        plain = strcmp({life.items.kind}, 'plain');
        of = struct('bearing', ~planets, 'planet_roller', planets & ~plain, 'planet_plain', plain);
        for b = life.items(of.(per))
            parts(end + 1) = part(b.key, b, b.count, noteOf(b, i.value)); %#ok<AGROW>
        end
    case {'gear', 'sun_set'}
        G = gearsOf(P);
        [~, k] = unique({G.key}, 'stable');
        G = G(k);
        if strcmp(per, 'sun_set')
            G = G(endsWith({G.key}, {'_sun', '_planet'}));
        end
        for g = G
            parts(end + 1) = part(g.key, g, g.count, {'', ''}); %#ok<AGROW>
        end
    case {'shaft', 'prop_shaft', 'input_shaft'}
        S = P.shafts;
        if strcmp(per, 'prop_shaft')
            S = S(strcmp({S.key}, 'prop'));
        elseif strcmp(per, 'input_shaft')
            S = S(1);
        end
        for s = S
            parts(end + 1) = part(s.key, s, 1 + strcmp(s.key, 'idler'), {'', ''}); %#ok<AGROW>
        end
    case 'carrier'
        for s = P.planetary
            t = gbd.calc.shared.say('maint_part_carrier', erase(s.key, 'stage'));
            parts(end + 1) = part([s.key '_carrier'], struct('label_tr', t{1}, 'label_en', t{2}), 1, {'', ''}); %#ok<AGROW>
        end
end
end

function p = part(key, label, count, note)
% One part of a job; without arguments the empty list.
if nargin == 0
    p = struct('key', {}, 'label_tr', {}, 'label_en', {}, 'count', {}, 'note_tr', {}, 'note_en', {});
    p = reshape(p, 1, 0);
    return
end
p = struct('key', key, 'label_tr', label.label_tr, 'label_en', label.label_en, 'count', count, ...
    'note_tr', note{1}, 'note_en', note{2});
end

function note = noteOf(b, t)
% The life of a bearing and its chance to reach the time t of the job.
note = {b.note_tr, b.note_en};
if isfinite(b.L10_h)
    if isfinite(t)
        one = gbd.maint.life('set', b.L10_h, b.kind);
        pct = floor(1000 * gbd.maint.life('reliability', one, t) + 1e-6) / 10;
        note = strcat(note, {' '}, gbd.calc.shared.say('maint_note_chance', pct));
    end
end
end

function tools = toolsOf(ids)
% The tools of a job from their ids.
D = gbd.maint.data('tools');
[~, k] = ismember(strtrim(split(ids, ",")), D.id);
D = D(k, :);
tools = reshape(struct('id', cellstr(D.id), 'name_tr', cellstr(D.name_tr), 'name_en', cellstr(D.name_en)), 1, []);
end

function x = minutesOf(text)
% The estimated time from its parts: 'prep, connector*2'.
x = NaN;
if text == ""
    return
end
D = gbd.maint.data('times');
x = 0;
for s = strtrim(split(text, ",")).'
    w = split(s, "*");
    n = 1;
    if numel(w) > 1
        n = str2double(w(2));
    end
    d = D(D.id == strtrim(w(1)), :);
    x = x + n * (d.remove_min + d.install_min);
end
end
