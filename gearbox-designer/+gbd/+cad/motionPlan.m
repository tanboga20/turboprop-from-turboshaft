function X = motionPlan(P, N)
%MOTIONPLAN The moving assembly of a part plan: what turns, about which axis and how fast.
%   X = gbd.cad.motionPlan(P, N): P the part plan, N its assembly, the field normal of
%   gbd.cad.assemblyPlan, which calls this function and keeps X as its field motion.
%
%   X has the fields of a product of gbd.cad.assemblyPlan (id 'assembly_motion', the
%   instances of the assembly, no constraints: CATIA sets those of the joints itself) and
%     ground    the instance everything turns in, the rear housing half
%     ties      name, instance, onto: instances that move as one with another one
%     joints    the instances that turn on their own (CATIA: a revolute joint with an angle
%               command):
%       name, instance
%       onto      the instance it turns in or on: the housing (another part of it than the
%                 ground where that has no axis there), for a planet the carrier
%       axis      the axis of that instance, '<instance>/<reference>'
%       offset    height of the plane REF_A of the instance less that of onto [mm]
%       turns     turns of the joint in one turn of the propeller, as a fraction [n d], n/d;
%                 above zero in the direction of the propeller. A planet's are those it makes
%                 relative to its carrier
%       speed     turns of the instance itself in one turn of the propeller, in the housing
%     turn_s    seconds of one turn of the propeller in the simulation, rule('motion_turn_s')
%     frame_s   seconds between two pictures of a film: the fastest teeth move on by
%               rule('video_tooth_step') of their pitch, seen from the housing or, for a
%               planet, from its carrier
%     check_s   times at which the script reads the places of all instances back [s], within
%               the 10 s at which CATIA stops the time of a new mechanism
%   The rear housing half carries the front one, the rings and the bearings of the shafts. A
%   shaft carries what sits on it (P.layout.seats), a carrier its pins and their rollers. Every
%   shaft and every planet turns.
%
%   The speeds come from the tooth counts alone. Two gears in mesh roll on each other as seen
%   from the part that carries their axes, which turns at wc (0 in the housing):
%     z1 (w1 - wc) + z2 (w2 - wc) = 0      two external gears
%     zp (wp - wc) - zr (wr - wc) = 0      a planet in its ring
%   One equation for each pair of plan mates, and the propeller at 1. Of an accessory gearbox
%   (gbd.cad.agb.addTo) the housing, the seals and the accessories stand; its drive shaft turns
%   with the shaft of the reducer that P.layout.agb.coupled names.
%   Error gbd:cad:motion when they leave a speed open or contradict one another.

parts = listOf(P.parts);
ids = cellfun(@(p) p.id, parts, 'UniformOutput', false);
inst = N.instances;
names = {inst.name};
of = @(name) parts{strcmp(ids, inst(strcmp(names, name)).partId)};
ground = inst(strcmp({inst.partId}, 'housing_rear')).name;
on = N.constraints(strcmp({N.constraints.type}, 'coincidence'));

% ---- what moves as one: head(k) is the instance that turns for the instance k
seat = repmat({''}, 1, numel(inst));
[found, k] = ismember(names, {on.instance});
seat(found) = extractBefore({on(k(found)).b}, '/');
head = repmat({''}, 1, numel(inst));
for i = 1:numel(inst)
    head{i} = headOf(names{i});
end
bodies = unique(head(~strcmp(head, ground)), 'stable');
n = numel(bodies);
unit = @(name) double(strcmp(bodies, head{strcmp(names, name)}));

% ---- the speeds
eqs = unit(inst(strcmp({inst.partId}, 'prop_shaft')).name);
right = 1;
for i = 1:numel(inst)
    p = of(names{i});
    if isempty(p.gear) || ~isfield(p.gear, 'mate') || isempty(p.gear.mate)
        continue
    end
    for j = find(strcmp({inst.partId}, p.gear.mate))
        q = of(names{j});
        wc = zeros(1, n);
        for one = {names{i}, names{j}}
            if isPlanet(of(one{1}))
                wc = unit(seat{strcmp(names, one{1})});      % the pin turns with the carrier
            end
        end
        way = 1 - 2 * (p.gear.internal || q.gear.internal);
        eqs(end + 1, :) = p.gear.z * (unit(names{i}) - wc) + way * q.gear.z * (unit(names{j}) - wc); %#ok<AGROW>
        right(end + 1, 1) = 0; %#ok<AGROW>
    end
end
if isfield(P.layout, 'agb') && ~isempty(P.layout.agb.coupled)
    pair = P.layout.agb.coupled;           % they turn as one: w1 - w2 = 0
    a = inst(strcmp({inst.partId}, pair{1}));
    b = inst(strcmp({inst.partId}, pair{2}));
    b = b(vecnorm(vertcat(b.M) * [zeros(9, 2); eye(2); 0 0] - a.M(10:11), 2, 2) < 1e-6);
    eqs(end + 1, :) = unit(a.name) - unit(b(1).name);
    right(end + 1, 1) = 0;
end
if rank(eqs) < n || norm(eqs * (eqs \ right) - right) > 1e-9
    error('gbd:cad:motion', 'The tooth counts of the plan do not give one speed for every shaft and planet.');
end
w = eqs \ right;

X = N;
name = gbd.calc.shared.say('cadassembly_name_assembly_motion');
[X.id, X.name_tr, X.name_en] = deal('assembly_motion', name{:});
X.file = gbd.cad.asciiName(sprintf('%s-hareket', P.project));
X.constraints = N.constraints([]);
X.ground = ground;
X.ties = struct('name', {}, 'instance', {}, 'onto', {});
X.joints = struct('name', {}, 'instance', {}, 'onto', {}, 'axis', {}, 'offset', {}, 'turns', {}, 'speed', {});
for i = 1:numel(inst)
    a = names{i};
    if strcmp(a, ground)
        continue
    elseif ~strcmp(head{i}, a)
        X.ties(end + 1) = struct('name', [a '-bagli'], 'instance', a, 'onto', head{i});
        continue
    end
    axis = on(strcmp({on.instance}, a)).b;
    onto = extractBefore(axis, '/');
    speed = unit(a) * w;
    base = 0;
    if isPlanet(of(a))
        base = unit(onto) * w;
        c = of(onto);
        if ~strcmp(c.kind, 'carrier')      % the axis of the hole the pin stands in
            axis = on(strcmp({on.instance}, onto)).b;
            onto = extractBefore(axis, '/');
        end
    else
        onto = ground;
        axis = axisIn(onto, inst(i));
        if isempty(axis)                   % an axis of the housing that carries the instance
            onto = seat{i};
            axis = axisIn(onto, inst(i));
        end
        if isempty(axis)
            error('gbd:cad:motion', 'No housing has an axis for the instance %s.', a);
        end
    end
    [num, den] = rat(speed - base, 1e-12 * max(1, abs(speed - base)));
    X.joints(end + 1) = struct('name', [a '-doner'], 'instance', a, 'onto', onto, 'axis', axis, ...
        'offset', heightOf(a) - heightOf(onto), 'turns', [num den], 'speed', speed);
end
X.turn_s = gbd.cad.rule('motion_turn_s');
fastest = 0;                               % teeth that pass a point in one turn of the propeller
for i = 1:numel(inst)
    p = of(names{i});
    k = strcmp({X.joints.instance}, head{i});
    if ~isempty(p.gear) && any(k)
        fastest = max(fastest, p.gear.z * abs(X.joints(k).turns(1) / X.joints(k).turns(2)));
    end
end
X.frame_s = gbd.cad.rule('video_tooth_step') / fastest * X.turn_s;
X.check_s = [0, 1.7, 8.3];

    function h = headOf(name)
        p = of(name);
        if strcmp(name, ground) || any(strcmp(p.kind, {'housing', 'ring', 'liner', 'retainer', 'equipment'})) || startsWith(p.id, 'brg_')
            h = ground;
        elseif isPlanet(p) || strcmp(of(seat{strcmp(names, name)}).kind, 'housing')
            h = name;
        else
            h = headOf(seat{strcmp(names, name)});
        end
    end

    function axis = axisIn(housing, q)
        % The axis of the housing the instance q stands on, '' when it has none there.
        axis = '';
        M = inst(strcmp(names, housing)).M;
        for r = listOf(of(housing).refs)
            if strcmp(r{1}.type, 'line') && norm(M(10:11) + reshape(r{1}.center, 1, []) - q.M(10:11)) < 1e-6
                axis = [housing '/' r{1}.name];
                return
            end
        end
    end

    function z = heightOf(name)
        p = of(name);
        r = listOf(p.refs);
        r = r{cellfun(@(r) strcmp(r.name, 'REF_A'), r)};
        z = inst(strcmp(names, name)).M(12) + r.z;
    end
end

function tf = isPlanet(p)
% A gear that turns on a pin.
tf = ~isempty(regexp(p.id, '^planet\d?$', 'once'));
end
