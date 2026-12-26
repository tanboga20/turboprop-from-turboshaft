function A = assemblyPlan(P)
%ASSEMBLYPLAN The CATIA products of a part plan: every instance, its place and constraints.
%   A = gbd.cad.assemblyPlan(P): P the part plan of a whole design (gbd.cad.partPlan), as
%   made or as jsondecode gives it back from job.json. A is [] when a product cannot be
%   planned from P: it has no layout, or a part that others sit on was left out of it.
%
%   A.normal is the assembly, A.exploded its exploded view, A.motion the moving assembly with
%   the joints and speeds of gbd.cad.motionPlan. Fields of each:
%     id           'assembly', 'assembly_exploded' or 'assembly_motion'
%     file         name of the CATProduct and number of the product, ASCII, without extension
%     name_tr, name_en
%     instances    partId, partNo, file (of the CATPart), name '<file>.<k>' and M, 1x12: the
%                  X, Y and Z axes of the instance, then its position [mm]; color [r g b],
%                  0 to 255, near that of the 3-D view, and opacity, 255 for a solid one. The
%                  housing of the assembly lets the gears show through.
%     constraints  in the order they are set:
%       name       '<instance>-sabit', '-eksen' or '-konum'
%       type       'fix' (the instance stays where it is), 'coincidence' (two axes on one
%                  line) or 'offset' (distance of two planes normal to Z)
%       instance   the instance it places
%       a, b       what it holds on to, '<instance>/<reference>'; a of a 'fix' is the
%                  instance itself, b ''
%       value      offset: height of plane b less that of plane a [mm]; else NaN
%     clashes      whether CATIA has to look for parts that run into each other
%   In the assembly only the rear housing half is fixed. Every other instance is held by the
%   one it sits on (P.layout.seats): its own AXIS_Z lies on the axis of that instance that
%   passes through it (the k-th pin on AXIS_P<k> of the carrier, the k-th planet on the k-th
%   pin), and its plane REF_A keeps the distance of the plan. The turn about the axis stays
%   free; the instances are placed with their teeth in mesh.
%   A choice of parts without the propeller shaft has no A.motion.
%   The exploded view is a picture: every instance is fixed at its place in the assembly
%   plus its explode (gbd.cad.explode).
%   A plan with its oil system (gbd.cad.oil.addTo) has A.oil too, 'assembly_oil': the parts of
%   the oil system on this gearbox, each fixed at its place, as a jet or a tube at a slant has
%   no axis or face of its seat to lie on. The assembly takes this product as one more
%   instance, fixed as a whole. The exploded and the moving assembly leave the oil system out.
%   The pump and the tank stand beside the gearbox and are in none: A.beside has them as
%   instances.
%   Error gbd:cad:assembly when no axis of the seat passes through an instance.

A = [];
if ~isfield(P, 'layout') || ~isfield(P.layout, 'seats')
    return
end
parts = listOf(P.parts);
isOil = cellfun(@(p) isequal(p.group, 5), parts);
oil = parts(isOil);
if any(isOil)
    beside = cellfun(@(p) any(strcmp(p.id, cellstr(P.oil.beside))), oil);
    apart = oil(beside);
    oil = oil(~beside);
    parts = parts(~isOil);
    P.parts = P.parts(~isOil);
end
ids = cellfun(@(p) p.id, parts, 'UniformOutput', false);
seats = cell2struct(cell(2, 0), {'part', 'on'}, 1);
for s = listOf(P.layout.seats)
    seats(end + 1) = struct('part', char(s{1}.part), 'on', char(s{1}.on)); %#ok<AGROW>
end
on = {seats(ismember({seats.part}, ids)).on};
if ~all(ismember(on(~cellfun(@isempty, on)), ids)) || ~any(strcmp(ids, 'housing_rear'))
    return
end

at = struct('partId', {}, 'partNo', {}, 'file', {}, 'name', {}, 'M', {}, 'color', {}, 'opacity', {});
out = at;
first = zeros(1, numel(parts));
for k = 1:numel(parts)
    p = parts{k};
    first(k) = numel(at);
    inst = listOf(p.instances);
    for j = 1:numel(inst)
        q = inst{j};
        t = reshape(q.t, 1, 3);
        row = struct('partId', p.id, 'partNo', p.partNo, 'file', p.file, ...
            'name', sprintf('%s.%d', p.file, j), 'M', [reshape(q.R, 1, 9), t], 'color', colorOf(p), ...
            'opacity', 255);
        if strcmp(p.kind, 'housing')
            row.opacity = 70;
        end
        at(end + 1) = row; %#ok<AGROW>
        row.opacity = 255;
        row.M(10:12) = t + reshape(q.explode, 1, 3);
        out(end + 1) = row; %#ok<AGROW>
    end
end

C = struct('name', {}, 'type', {}, 'instance', {}, 'a', {}, 'b', {}, 'value', {});
for i = 1:numel(at)
    q = at(i);
    if strcmp(q.partId, 'housing_rear')
        C = [fixed({q.name}), C]; %#ok<AGROW>
        continue
    end
    k = find(strcmp(ids, seats(strcmp({seats.part}, q.partId)).on), 1);
    [seat, axis] = seatOf(q, k);
    C(end + 1) = struct('name', [q.name '-eksen'], 'type', 'coincidence', 'instance', q.name, ...
        'a', [q.name '/AXIS_Z'], 'b', [seat.name '/' axis], 'value', NaN); %#ok<AGROW>
    z = [planeOf(parts{strcmp(ids, q.partId)}), planeOf(parts{k})];
    if ~any(isnan(z))
        C(end + 1) = struct('name', [q.name '-konum'], 'type', 'offset', 'instance', q.name, ...
            'a', [q.name '/REF_A'], 'b', [seat.name '/REF_A'], ...
            'value', seat.M(12) + z(2) - q.M(12) - z(1)); %#ok<AGROW>
    end
end

base = gbd.cad.asciiName(sprintf('%s-montaj', P.project));
motion = product('assembly', base, at, C, true);
A = struct();
if ~isempty(oil)
    x = oilOf(oil);
    A.beside = oilOf(apart);
    A.oil = product('assembly_oil', gbd.cad.asciiName(sprintf('%s-yaglama', P.project)), x, fixed({x.name}), false);
    at(end + 1) = struct('partId', 'assembly_oil', 'partNo', A.oil.file, 'file', A.oil.file, 'name', [A.oil.file '.1'], ...
        'M', [reshape(eye(3), 1, 9), 0 0 0], 'color', [90 130 100], 'opacity', 255);
    C = [C, fixed({at(end).name})];
end
A.normal = product('assembly', base, at, C, true);
A.exploded = product('assembly_exploded', [base '-patlatilmis'], out, fixed({out.name}), false);
if any(strcmp(ids, 'prop_shaft'))          % its turn is the measure of all the others
    A.motion = gbd.cad.motionPlan(P, motion);
end

    function [seat, axis] = seatOf(q, k)
        % The instance of part k and the name of its axis that passes through the instance q.
        best = 1e-6;                       % mm
        seat = [];
        for n = first(k) + (1:numel(listOf(parts{k}.instances)))
            for r = listOf(parts{k}.refs)
                if strcmp(r{1}.type, 'line')
                    c = [0 0];             % the axis of the part, where the line names no other
                    if isfield(r{1}, 'center') && ~isempty(r{1}.center)
                        c = reshape(r{1}.center, 1, []);
                    end
                    M = at(n).M;
                    d = norm(M(10:11) + c * [M(1:2); M(4:5)] - q.M(10:11));
                    if d < best
                        [best, seat, axis] = deal(d, at(n), r{1}.name);
                    end
                end
            end
        end
        if isempty(seat)
            error('gbd:cad:assembly', 'No axis of the part %s passes through the instance %s.', parts{k}.id, q.name);
        end
    end
end

function at = oilOf(parts)
% The instances of the oil system at their places.
at = struct('partId', {}, 'partNo', {}, 'file', {}, 'name', {}, 'M', {}, 'color', {}, 'opacity', {});
for k = 1:numel(parts)
    p = parts{k};
    inst = listOf(p.instances);
    for j = 1:numel(inst)
        q = inst{j};
        at(end + 1) = struct('partId', p.id, 'partNo', p.partNo, 'file', p.file, 'name', sprintf('%s.%d', p.file, j), ...
            'M', [reshape(q.R, 1, 9), reshape(q.t, 1, 3)], 'color', colorOf(p), 'opacity', 255); %#ok<AGROW>
    end
end
end

function c = fixed(names)
% A 'fix' for each of these instances.
c = struct('name', strcat(names, '-sabit'), 'type', 'fix', 'instance', names, 'a', names, 'b', '', 'value', NaN);
end

function c = colorOf(p)
% The colour of a part, after the id without the digit of its stage, else after its kind.
C = {'pinion', [224 143 56]; 'gear', [153 168 194]; 'idler_gear', [102 158 224]; ...
    'idler_pinion', [230 179 77]; 'sun', [230 179 77]; 'planet', [102 158 224]; 'ring', [150 190 150]; ...
    'carrier', [128 140 158]; 'planet_pin', [90 95 105]; 'shaft', [140 148 161]; ...
    'bearing', [190 120 110]; 'housing', [205 210 215]; 'liner', [120 130 140]; 'spacer', [140 148 161]; ...
    'retainer', [176 142 96]; ...
    'nozzle', [200 60 50]; 'tube', [70 150 90]; ...
    'block', [90 130 100]; 'sleeve', [70 120 160]; 'plug', [60 60 60]; 'equipment', [200 200 90]};
k = strcmp(C(:, 1), regexprep(p.id, '\d$', ''));
if ~any(k)
    k = strcmp(C(:, 1), p.kind);
end
c = C{k, 2};
end

function z = planeOf(p)
% The height of REF_A in the frame of the part, NaN without it.
z = NaN;
for r = listOf(p.refs)
    if strcmp(r{1}.name, 'REF_A')
        z = r{1}.z;
    end
end
end

function x = product(id, file, instances, constraints, clashes)
name = gbd.calc.shared.say(['cadassembly_name_' id]);
x = struct('id', id, 'file', file, 'name_tr', name{1}, 'name_en', name{2}, 'instances', instances, ...
    'constraints', constraints, 'clashes', clashes);
end
