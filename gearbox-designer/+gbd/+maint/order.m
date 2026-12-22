function S = order(P, T)
%ORDER How the gearbox is taken apart and put together again, step by step.
%   S = gbd.maint.order(P)
%   S = gbd.maint.order(P, T)
%
%   P the part plan (gbd.cad.partPlan), T its tightening torques (gbd.maint.torques).
%   S is a struct array, one row per step in the order of taking apart; putting together goes
%   the other way round. Fields:
%     id           'joint', 'lift_<part>' or 'strip_<part>'
%     title_tr, title_en
%     parts        ids of the parts that come off, in their order
%     apart_tr, apart_en         what is done to take them off
%     together_tr, together_en   what is done to put them back, with the numbers
%   The order follows from what each part sits on (P.layout.seats): the bolts of the joint
%   first, then the front half with all it carries, the shafts and the ring out of the halves,
%   and last each shaft on the bench. From a shaft the part that stands farthest out in the
%   exploded view comes off first.

if nargin < 2
    T = [];
end
say = @gbd.calc.shared.say;
S = struct('id', {}, 'title_tr', {}, 'title_en', {}, 'parts', {}, 'apart_tr', {}, 'apart_en', {}, ...
    'together_tr', {}, 'together_en', {});
if isempty(P)
    return
end
seats = P.layout.seats;
ids = {P.parts.id};
name = @(id) namesOf(P.parts(strcmp(ids, id)));
on = @(id) {seats(strcmp({seats.on}, id) & ismember({seats.part}, ids)).part};

joint = P.layout.hardware(startsWith({P.layout.hardware.size}, 'M'));
torque = NaN;
if ~isempty(T)
    torque = T(strcmp({T.id}, joint(1).id)).torque_Nm;
end
together = say('maintdoc_joint_together', joint(1).qty, joint(1).size, rounded(torque));
if isnan(torque)
    together = say('maintdoc_joint_together_open', joint(1).qty, joint(1).size);
end
S(1) = step('joint', say('maintdoc_joint_title'), {}, say('maintdoc_joint_apart', joint(1).qty, joint(1).size), together);

% the halves and the plate from the front to the rear, with what sits in each
housing = 'housing_rear';
chain = {};
while ~isempty(housing)
    chain = [{housing}, chain]; %#ok<AGROW>
    next = on(housing);
    housing = char(next(find(startsWith(next, 'housing_'), 1)));
end
bench = {};
for h = chain
    inside = setdiff(on(h{1}), chain, 'stable');
    if ~strcmp(h{1}, 'housing_rear')
        S(end + 1) = step(['lift_' h{1}], say('maintdoc_lift_title', name(h{1})), h, ...
            say('maintdoc_lift_apart'), say('maintdoc_lift_together')); %#ok<AGROW>
    end
    for p = inside
        ring = strcmp(P.parts(strcmp(ids, p{1})).kind, 'ring');
        key = 'maintdoc_out';
        if ring
            key = 'maintdoc_ring';
        else
            bench{end + 1} = p{1}; %#ok<AGROW>
        end
        S(end + 1) = step(['out_' p{1}], say([key '_title'], name(p{1})), p, ...
            say([key '_apart'], name(h{1})), say([key '_together'], name(h{1}))); %#ok<AGROW>
    end
end

% each shaft on the bench, and the carriers on them
k = 0;
while k < numel(bench)
    k = k + 1;
    p = P.parts(strcmp(ids, bench{k}));
    off = on(p.id);
    if isempty(off)
        continue
    end
    z = @(id) P.parts(strcmp(ids, id)).instances(1).explode(3);
    [~, j] = sort(cellfun(@(id) abs(z(id) - z(p.id)), off), 'descend');
    off = off(j);
    kinds = cellfun(@(id) P.parts(strcmp(ids, id)).kind, off, 'UniformOutput', false);
    pins = off(strcmp(kinds, 'pin'));
    apart = say('maintdoc_strip_apart', listed(cellfun(name, off, 'UniformOutput', false)));
    together = say('maintdoc_strip_together', listed(cellfun(name, fliplr(off), 'UniformOutput', false)));
    if any(strcmp(kinds, 'bearing'))
        apart = strcat(apart, {' '}, say('maintdoc_strip_bearing'));
        together = strcat(together, {' '}, heating(P, p));
    end
    if any(strcmp(kinds, 'gear') | strcmp(kinds, 'carrier'))
        apart = strcat(apart, {' '}, say('maintdoc_strip_gear'));
        together = strcat(together, {' '}, say('maintdoc_strip_gear_together'));
    end
    if ~isempty(pins)
        apart = say('maintdoc_pins_apart');
        together = say('maintdoc_pins_together');
        kids = cellfun(on, pins, 'UniformOutput', false);
        off = [pins, kids{:}];
    else
        bench = [bench, off(ismember(kinds, {'carrier', 'shaft'}))]; %#ok<AGROW>
    end
    S(end + 1) = step(['strip_' p.id], say('maintdoc_strip_title', namesOf(p)), off, apart, together); %#ok<AGROW>
end
end

% ---------------------------------------------------------------- helpers

function s = heating(P, p)
% How warm the rings of the bearings of a shaft must be to slide on; the hottest one.
R = gbd.cad.drw.rules();
T = gbd.cad.drw.proposals(gbd.cad.drw.seatBearings(p, P), R);
seat = {p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_shaft')).id};
most = -Inf;
for f = reshape(T.fits(ismember({T.fits.surfaceId}, seat)), 1, [])
    most = max(most, gbd.maint.ringHeat(f.d, f.class));
end
s = gbd.calc.shared.say('maintdoc_strip_heat', min(most, 120));
if ~isfinite(most)
    s = gbd.calc.shared.say('maintdoc_strip_heat_open');
elseif most > 120
    s = gbd.calc.shared.say('maintdoc_strip_heat_press');
end
end

function t = listed(names)
% Names in a row: 'a, b, c'.
t = cellfun(@(j) strjoin(cellfun(@(n) n{j}, names, 'UniformOutput', false), ', '), {1, 2}, 'UniformOutput', false);
end

function n = namesOf(p)
% The names of a part without the note that its bearing is not chosen.
n = {regexprep(p.name_tr, '\s*\([^()]*\)$', ''), regexprep(p.name_en, '\s*\([^()]*\)$', '')};
end

function s = step(id, title, parts, apart, together)
s = struct('id', id, 'title_tr', title{1}, 'title_en', title{2}, 'parts', {reshape(parts, 1, [])}, ...
    'apart_tr', apart{1}, 'apart_en', apart{2}, 'together_tr', together{1}, 'together_en', together{2});
end

function t = rounded(x)
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3), gbd.ui.fmt(x, 'en', 'Significant', 3)};
end
