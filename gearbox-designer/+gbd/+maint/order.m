function S = order(P, T)
%ORDER How the gearbox is taken apart and put together again, step by step.
%   S = gbd.maint.order(P)
%   S = gbd.maint.order(P, T)
%
%   P the part plan (gbd.cad.partPlan), T its tightening torques (gbd.maint.torques).
%   S is a struct array, one row per step in the order of taking apart; putting together goes
%   the other way round. Fields:
%     id           'joint'; 'lift_<part>' for a housing part; 'off_<shaft>_<front or rear>' for what
%                  comes off a shaft that is still in the housing, more than once where another
%                  part has to leave in between; 'out_<part>' for a shaft, a ring
%                  or a liner; 'strip_<part>' for a shaft or a carrier on the bench
%     title_tr, title_en
%     parts        ids of the parts that come off, in their order; one that stands at several
%                  places is in the step where the last of them leaves
%     apart_tr, apart_en         what is done to take them off
%     together_tr, together_en   what is done to put them back, with the numbers
%   The order is that of the assembly (gbd.cad.assemblySequence), backwards: the bolts of the
%   joint first, then the housing parts from the front, with what sits before them, and out of each
%   what it holds, at the end it came in from. What was put onto a shaft before it went into the
%   housing comes off last, on the bench, as do the pins of a carrier. The oil system is left out.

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
partOf = @(id) P.parts(strcmp(ids, id));
name = @(id) namesOf(partOf(id));
kind = @(id) partOf(id).kind;
seatOf = @(id) char(seats(find(strcmp({seats.part}, id), 1)).on);
in = @(id) startsWith(seatOf(id), 'housing_') || isempty(seatOf(id));
ENDS = {'rear', 'front'};

joint = P.layout.hardware(strcmp({P.layout.hardware.id}, 'joint_bolt'));
torque = NaN;
if ~isempty(T)
    torque = T(strcmp({T.id}, joint.id)).torque_Nm;
end
together = say('maintdoc_joint_together', joint.qty, joint.size, rounded(torque));
if isnan(torque)
    together = say('maintdoc_joint_together_open', joint.qty, joint.size);
end
S(1) = step('joint', say('maintdoc_joint_title'), {}, say('maintdoc_joint_apart', joint.qty, joint.size), ...
    strcat(together, {' '}, say('maintdoc_joint_turn')));

A = gbd.cad.assemblySequence(P);
if isempty(A)
    return
end
onBench = arrayfun(@(a) strcmp(a.kind, 'start') && ~startsWith(a.parts{1}, 'housing_'), A);
benches = [A(onBench).group];              % the groups built on a shaft
waiting = struct('shaft', {}, 'side', {}, 'parts', {});     % what comes off next, of one shaft at one end
bench = {};
for a = fliplr(A)
    own = a.parts(cellfun(@(id) ~isequal(partOf(id).group, 5), a.parts));
    if strcmp(a.kind, 'start') || isempty(own) || (any(benches == a.group) && strcmp(a.kind, 'add'))
        continue
    end
    main = own(cellfun(in, own));
    if isempty(main)                       % it sits on a shaft or a carrier
        if any(strcmp(cellfun(kind, own, 'UniformOutput', false), 'pin'))
            continue                       % with their planets, which come out on the bench
        end
        root = own{1};
        while ~in(root)
            root = seatOf(root);
        end
        if ~isempty(waiting) && ~(strcmp(waiting.shaft, root) && waiting.side == a.side)
            takeOff();
        end
        if isempty(waiting)
            waiting = struct('shaft', root, 'side', a.side, 'parts', {{}});
        end
        waiting.parts = [waiting.parts, own];
        continue
    end
    takeOff();
    [~, j] = sort(~cellfun(@(id) strcmp(kind(id), 'retainer'), main));       % a ring before its liner
    for id = main(j)
        takeOut(id{1}, a, setdiff(own, main, 'stable'));
    end
end
takeOff();
k = 0;
while k < numel(bench)                     % and the carriers on a shaft
    k = k + 1;
    strip(bench{k});
end

% a part that stands at several places counts where the last of them comes off
seen = {};
for k = numel(S):-1:2
    p = unique(S(k).parts, 'stable');
    S(k).parts = p(~ismember(p, seen));
    seen = [seen, p]; %#ok<AGROW>
end

    function takeOff()
        % What comes off a shaft that is still in the housing.
        if isempty(waiting)
            return
        end
        where = ENDS{1 + (waiting.side > 0)};
        [apart, back] = offAndOn(waiting.parts, where, partOf(waiting.shaft));
        S(end + 1) = step(['off_' waiting.shaft '_' where], say('maintdoc_off_title', name(waiting.shaft)), ...
            waiting.parts, apart, back);
        apartToo = @(id) strcmp(kind(id), 'carrier') || any(cellfun(@(p) strcmp(p{1}, id), {A(onBench).parts}));
        bench = [bench, waiting.parts(cellfun(apartToo, waiting.parts))];
        waiting(1) = [];
    end

    function takeOut(id, a, with)
        % A housing part, or what sits in one: a shaft, a ring, a liner or what holds it.
        where = ENDS{1 + (a.side > 0)};
        [to, from] = deal(say(['maintdoc_to_' where]), say(['maintdoc_from_' where]));
        [key, title, house] = deal('maintdoc_out', say('maintdoc_out_title', name(id)), name(seatOf(id)));
        switch kind(id)
            case 'housing'
                S(end + 1) = step(['lift_' id], say('maintdoc_lift_title', name(id)), {id}, ...
                    say('maintdoc_lift_apart'), say('maintdoc_lift_together'));
                return
            case 'ring'
                key = 'maintdoc_ring';
            case 'retainer'
                S(end + 1) = step(['out_' id], title, {id}, say('maintdoc_hold_apart'), say('maintdoc_hold_together'));
                return
            case 'liner'
                apart = say('maintdoc_liner_apart', to);
                back = say('maintdoc_liner_together', from);
                if ~isempty(with)
                    n = listed(cellfun(name, with, 'UniformOutput', false));
                    apart = strcat(apart, {' '}, say('maintdoc_liner_apart_with', n));
                    back = strcat(say('maintdoc_liner_together_with', n), {' '}, back);
                end
                S(end + 1) = step(['out_' id], title, [with, {id}], apart, back);
                return
            otherwise
                bench{end + 1} = id;
        end
        S(end + 1) = step(['out_' id], title, [with, {id}], say([key '_apart'], to, house), ...
            say([key '_together'], from, house));
    end

    function strip(id)
        % A shaft or a carrier on the bench: what was put on before it went into the housing.
        if strcmp(kind(id), 'carrier')
            pins = A(cellfun(@(p) any(cellfun(@(q) strcmp(kind(q), 'pin') && strcmp(seatOf(q), id), p)), {A.parts}));
            if ~isempty(pins)
                off = unique([pins.parts], 'stable');
                S(end + 1) = step(['strip_' id], say('maintdoc_strip_title', name(id)), off, ...
                    say('maintdoc_pins_apart'), say('maintdoc_pins_together'));
            end
            return
        end
        g = [A(onBench & cellfun(@(p) strcmp(p{1}, id), {A.parts})).group];
        off = {};
        for q = fliplr(A(ismember([A.group], g) & strcmp({A.kind}, 'add')))
            off = [off, q.parts(cellfun(@(p) ~isequal(partOf(p).group, 5), q.parts))]; %#ok<AGROW>
            where = ENDS{1 + (q.side > 0)};
        end
        if ~isempty(off)
            [apart, back] = offAndOn(off, where, partOf(id));
            S(end + 1) = step(['strip_' id], say('maintdoc_strip_title', name(id)), off, apart, back);
        end
    end

    function [apart, back] = offAndOn(off, where, shaft)
        % The sentences on taking parts off a shaft at one end and putting them on again.
        n = cellfun(name, off, 'UniformOutput', false);
        apart = say(['maintdoc_strip_from_' where], listed(n));
        back = say(['maintdoc_strip_onto_' where], listed(fliplr(n)));
        kinds = cellfun(kind, off, 'UniformOutput', false);
        if any(strcmp(kinds, 'bearing'))
            apart = strcat(apart, {' '}, say('maintdoc_strip_bearing'));
            back = strcat(back, {' '}, heating(P, shaft));
        end
        if any(ismember(kinds, {'gear', 'carrier'}))
            apart = strcat(apart, {' '}, say('maintdoc_strip_gear'));
            back = strcat(back, {' '}, say('maintdoc_strip_gear_together'));
        end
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
