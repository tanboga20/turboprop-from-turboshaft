function [parts, on] = spacers(parts, on)
%SPACERS Rings on the shafts for the bearings that have no shoulder of their own.
%   [parts, on] = gbd.cad.plan.spacers(parts, on): parts of a part plan with their places, on the
%   rows {part, the part it sits on} of gbd.cad.plan.finish.
%
%   A shaft has its one or two shoulders where the other parts can still be put on
%   (gbd.cad.part.shaft). A bearing further along the shaft then has nothing to stand against, the
%   finding shaft_no_shoulder. A ring in each gap between it and the nearest shoulder, or the teeth
%   or the flange of the shaft, passes its thrust on: ring, gear, ring, bearing are clamped as one
%   stack. Where both ways end at a shoulder the way with less ring is taken. A bearing without
%   such a way, or with a gap below 0.5 mm in it, keeps the finding.
%     bore       that of the seat, d_o of the shaft, both edges broken by shoulder_fillet where the
%                ring is thick and long enough
%     outside    that of a shoulder at the smallest bearing on the shaft (gbd.cad.plan.ringD)
%     length     the gap
%     middle     spacer_wall thick, where that saves metal: only the ends have the height of a
%                shoulder, over a length as long as they are high above the bore. 3 mm carry the
%                thrust: 100 kN on a bore of 160 mm are 65 MPa
%   The rings are parts 'spacer_<shaft>_<letter>' of the kind 'shaft' at the end of the list, so the
%   other parts keep their numbers; shaft is the id without '_shaft'. The mass model of the search does not have them
%   (mass_model_kg 0). The nut or plate that clamps the stack is not in the model.

LEAST = 0.5;                                % a thinner ring is a shim [mm]
added = parts([]);
for k = 1:numel(parts)
    p = parts(k);
    if isempty(p.findings) || ~any(strcmp({p.findings.code}, 'shaft_no_shoulder'))
        continue
    end
    d_o = p.surfaces(find(strcmp({p.surfaces.type}, 'bearing_seat_shaft'), 1)).d;
    [gaps, ok] = gapsOf(p, d_o, LEAST);
    if ok
        parts(k).findings = p.findings(~strcmp({p.findings.code}, 'shaft_no_shoulder'));
    end
    if isempty(gaps)
        continue
    end
    D = gbd.cad.plan.ringD(d_o, diametersOn(p, parts, on));
    for r = 1:size(gaps, 1)
        added(end + 1) = orderfields(ring(p, d_o, D, gaps(r, :), r, size(gaps, 1)), parts); %#ok<AGROW>
        on(end + 1, :) = {added(end).id, p.id}; %#ok<AGROW>
    end
end
parts = [parts, added];
end

function [gaps, ok] = gapsOf(p, d_o, LEAST)
% The lengths [z0 z1] on the shaft p to fill, in the order of z, and whether every bearing then has
% something to stand against.
TOUCH = 1e-6;
S = p.surfaces;
stops = raised(p, d_o / 2);
J = joined(lengths(S(strcmp({S.type}, 'bearing_seat_shaft'))), TOUCH);
seats = lengths(S(ismember({S.type}, {'seat', 'spline_seat'})));
all_ = sortrows([J, zeros(size(J, 1), 1); seats, zeros(size(seats, 1), 1); stops, ones(size(stops, 1), 1)]);
gaps = zeros(0, 2);
ok = true;
for j = 1:size(J, 1)
    if any(abs(stops(:, 1) - J(j, 2)) < TOUCH) || any(abs(stops(:, 2) - J(j, 1)) < TOUCH)
        continue                            % it has its shoulder
    end
    [best, least] = deal(zeros(0, 2), Inf);
    for side = [1, -1]
        [way, found] = fill(all_, J(j, :), side, TOUCH);
        long = diff(way, 1, 2);
        if found && all(long >= LEAST) && sum(long) < least
            [best, least] = deal(way, sum(long));
        end
    end
    ok = ok && isfinite(least);
    gaps = [gaps; best]; %#ok<AGROW>
end
if ~isempty(gaps)
    gaps = uniquetol(gaps, 1e-9, 'ByRows', true);
end
end

function I = lengths(S)
% The rows [z0 z1] of the surfaces S.
I = [reshape([S.z0], [], 1), reshape([S.z1], [], 1)];
end

function [way, found] = fill(all_, from, side, TOUCH)
% The gaps from the bearing block from to the next stop on its side, and whether one comes.
found = false;
way = zeros(0, 2);
if side > 0
    at = from(2);
    next = all_(all_(:, 1) > at - TOUCH, :);
else
    at = from(1);
    next = flipud(sortrows(all_(all_(:, 2) < at + TOUCH, :), 2));
end
for x = next.'
    [near, far] = deal(x(1), x(2));
    if side < 0
        [near, far] = deal(x(2), x(1));
    end
    if side * (near - at) > TOUCH
        way(end + 1, :) = sort([at, near]); %#ok<AGROW>
    end
    if x(3)
        found = true;
        return
    end
    at = far;
end
end

function I = raised(p, r_o)
% The lengths [z0 z1] of the shaft p that are thicker than its seats: collars, flange, teeth.
I = zeros(0, 2);
for s = reshape(p.profile, 1, [])
    if min(s.p(:, 1)) > r_o + 1e-6
        I(end + 1, :) = sort(s.p(:, 2)).'; %#ok<AGROW>
    end
end
I = joined([I; lengths(p.surfaces(strcmp({p.surfaces.type}, 'gear_teeth')))], 1e-6);
end

function J = joined(I, TOUCH)
% The intervals of I, those that touch or overlap as one.
J = zeros(0, 2);
for x = sortrows(I).'
    if ~isempty(J) && x(1) <= J(end, 2) + TOUCH
        J(end, 2) = max(J(end, 2), x(2));
    else
        J(end + 1, :) = x.'; %#ok<AGROW>
    end
end
end

function D = diametersOn(p, parts, on)
% The outer diameters of the bearings on the shaft p.
rows = on(strcmp(on(:, 2), p.id), 1);
of = regexprep({parts.id}, '^(brg_[a-z]+)_.*$', '$1');
b = parts(startsWith({parts.id}, 'brg_') & (ismember(of, rows) | ismember({parts.id}, rows)));
D = arrayfun(@(x) x.bearing.D, b);
end

function q = ring(p, d, D, gap, k, n)
% The ring number k of the n rings of the shaft p in the gap [z0 z1] of it.
long = diff(gap);
c = gbd.cad.rule('shoulder_fillet');
if (D - d) / 2 <= 2 * c || long <= 3 * c
    c = 0;
end
name = gbd.calc.shared.say('cadplan_spacer', {p.name_tr, p.name_en});
if n > 1
    name = gbd.calc.shared.say('cadplan_spacer_of', {p.name_tr, p.name_en}, k);
end
rows = {'d_o', D, 'mm', 'rule:shoulder_ratio'; 'd_i', d, 'mm', 'layout'; 'length', long, 'mm', 'layout'};
if c > 0
    rows(end + 1, :) = {'chamfer', c, 'mm', 'rule:shoulder_fillet'};
end
steps = [0, long, D / 2];
[high, wall] = deal((D - d) / 2, gbd.cad.rule('spacer_wall'));
if high > wall + 1 && long > 2 * high + 5
    steps = [0, high, D / 2; high, long - high, d / 2 + wall; long - high, long, D / 2];
    rows = [rows; {'d_middle', d + 2 * wall, 'mm', 'rule:spacer_wall'; 'length_end', high, 'mm', 'rule:shoulder_ratio'}];
end
id = sprintf('spacer_%s_%s', regexprep(p.id, '_shaft$', ''), char('a' + k - 1));
q = gbd.cad.part.agbTurned(id, struct('kind', 'shaft', 'name', {name}, 'steps', steps, ...
    'bores', [0, long, d / 2], 'gear', [], 'chamfer', [0.3 0.3], 'bore_chamfer', c, 'neck', [], 'params', {rows}, ...
    'surfaces', {cell(0, 5)}));
q.group = 3;
q.mass_model_kg = 0;
[q.refs.center] = deal([0 0]);
t = zeros(numel(p.instances), 3);
for i = 1:numel(p.instances)
    t(i, :) = p.instances(i).t + (p.instances(i).R * [0; 0; gap(1)]).';
end
q = gbd.cad.plan.place(q, t);
end
