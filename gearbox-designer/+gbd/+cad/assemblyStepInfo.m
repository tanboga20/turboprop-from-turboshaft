function I = assemblyStepInfo(S, P, res, calcs)
%ASSEMBLYSTEPINFO What to do in each step of putting a gearbox together.
%   I = gbd.cad.assemblyStepInfo(S, P, res, calcs)
%     S       gbd.cad.assemblySequence of the plan P
%     P       the numbered part plan
%     res     the gbd.run result of the design, [] without one: the loads of the bearings,
%             which their fits follow from
%     calcs   what the user has calculated: a struct with the fields bolt, shafthub and
%             gearpair, each with in and out of that calculator, or left out
%   I is a struct array, one element per step; every text in Turkish and English (_tr, _en):
%     title    what goes on, and onto what
%     how      cell of sentences, one per way of joining (data/assembly_methods.csv)
%     methods  cell of the ids of these ways
%     facts    struct array: label, value (a text with its unit) and tool, the page that
%              calculates a value the step still lacks, '' for one that is there
%     checks   the same: what to look at before the next step
%     tools, source
%
%   How a part is held follows from what the plan says of it: its kind, that of the part it
%   sits on, and whether it sits on a splined length (gbd.cad.drw.seatBearings). A number is
%   taken from a calculator only when it was run for this very joint: a key or a press fit of
%   the same diameter, a spline whose teeth end at it, a bolt of the thread of the housing
%   joint, a gear pair of the same two numbers of teeth. All others are named as not
%   calculated, with the page that does it.

M = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', ...
    'assembly_methods.csv'), {});
if nargin < 4 || isempty(calcs)
    calcs = struct();
end
if nargin < 3
    res = [];
end
rules = gbd.cad.drw.rules();
ids = {P.parts.id};
A = gbd.cad.assemblyPlan(P);
of = containers.Map({A.normal.instances.name}, {A.normal.instances.partId});
seated = containers.Map('KeyType', 'char', 'ValueType', 'any');

none = struct('label_tr', {}, 'label_en', {}, 'value_tr', {}, 'value_en', {}, 'tool', {});
I = struct('title_tr', {}, 'title_en', {}, 'how_tr', {}, 'how_en', {}, 'methods', {}, 'facts', {}, ...
    'checks', {}, 'tools_tr', {}, 'tools_en', {}, 'source_tr', {}, 'source_en', {});
for s = S
    [facts, checks] = deal(none);
    ways = {};
    seat = [];
    if ~isempty(s.carrier)
        seat = partOf(of(s.carrier));
    end
    names = nameOf(s.parts);
    if strcmp(s.kind, 'start')
        ways = {'start'};
        title = say('title_start', names);
        if s.group > 1
            title = say('title_apart', names);
        end
    elseif strcmp(s.kind, 'join')
        ways = {'join'};
        title = say('title_join', names, nameOf({seat.id}));
        if strcmp(s.parts{1}, 'agb_base')  % the accessory gearbox, a whole box, on the reducer
            for h = hardware('agb_mount')
                facts(end + 1) = piece(h); %#ok<AGROW>
            end
        else
            bolts();
        end
        checks(end + 1) = fact('check_turn', say('turn_by_hand'));
    else
        title = say('title_add', names, nameOf({seat.id}));
        for id = s.parts
            joinPart(partOf(id{1}), s);
        end
        meshes(s);
    end
    ways = unique(ways, 'stable');
    row = arrayfun(@(w) find(M.id == w{1}, 1), ways);
    text = @(c) cellstr(M.(c)(row)).';
    I(end + 1) = struct('title_tr', title{1}, 'title_en', title{2}, 'how_tr', {text('how_tr')}, 'how_en', ...
        {text('how_en')}, 'methods', {ways}, 'facts', facts, 'checks', checks, ...
        'tools_tr', joined(text('tools_tr')), 'tools_en', joined(text('tools_en')), ...
        'source_tr', joined(text('source_tr')), 'source_en', joined(text('source_en'))); %#ok<AGROW>
end

    function p = partOf(id)
        p = P.parts(strcmp(ids, id));
    end

    function n = nameOf(list)
        % The names of these parts in both languages. That a bearing is only representative is
        % told on the page Part models, here it would hide what the step is about.
        n = cell(1, 2);
        langs = {'tr', 'en'};
        for i = 1:2
            c = cellfun(@(q) partOf(q).(['name_' langs{i}]), list, 'UniformOutput', false);
            n{i} = strjoin(erase(c, [' (' gbd.ui.str('cad_representative', langs{i}) ')']), ', ');
        end
    end

    function p = withSeats(id)
        % The part with what sits on its bearing seats and whether its bore is on a spline.
        if ~isKey(seated, id)
            p = partOf(id);
            if isempty(res)
                seated(id) = gbd.cad.drw.seatBearings(p, P);
            else
                seated(id) = gbd.cad.drw.seatBearings(p, P, res);
            end
        end
        p = seated(id);
    end

    function joinPart(p, s)
        on = partOf(P.layout.seats(strcmp({P.layout.seats.part}, p.id)).on);
        if strcmp(p.kind, 'housing')
            % its bolts go through all the flanges and come when the gearbox is closed
            ways{end + 1} = 'plate';
            kind = 'joint_dowel';
            if p.group == 6                % the cover closes the accessory gearbox
                ways{end} = 'join';
                kind = 'agb_joint_';
            end
            for h = hardware(kind)
                facts(end + 1) = piece(h); %#ok<AGROW>
            end
        elseif strcmp(p.kind, 'ring')
            ringIn(p);
        elseif strcmp(p.kind, 'pin') || strcmp(on.kind, 'pin')
            ways{end + 1} = 'planets';
            if strcmp(p.kind, 'gear')
                checks(end + 1) = fact('check_play', say('play', gbd.cad.rule('planet_side_clearance')));
                phasing(p);
            elseif strcmp(p.kind, 'pin')
                d = p.surfaces(strcmp({p.surfaces.type}, 'pin_seat'));
                if ~isempty(d)
                    press(d(1).d);
                end
            end
        elseif strcmp(p.kind, 'bearing')
            ways{end + 1} = 'bearing';
            fitsOf(p, on, s);
            checks(end + 1) = fact('check_bearing', say('bearing_turns'));
        elseif strcmp(p.kind, 'equipment')
            ways{end + 1} = 'place';       % a seal, or an accessory with the studs of its pad
            for h = hardware(['agb_stud_' extractAfter(p.id, 'agb_unit_')])
                facts(end + 1) = piece(h); %#ok<AGROW>
            end
        elseif strcmp(on.kind, 'housing') && any(strcmp(p.kind, {'shaft', 'gear', 'carrier'}))
            ways{end + 1} = 'shaft';
        else
            onShaft(p);
        end
    end

    function onShaft(p)
        % A gear, a carrier or another hub on a shaft.
        q = withSeats(p.id);
        bore = q.surfaces(strcmp({q.surfaces.type}, 'gear_bore') | strcmp({q.surfaces.type}, 'seat') & strcmp(p.kind, 'carrier'));
        if isempty(bore)
            ways{end + 1} = 'place';
            if any(strcmp({q.surfaces.type}, 'spline_seat'))
                ways{end} = 'spline';                    % a coupling, splined itself
            end
            return
        end
        d = bore(1).d;
        facts(end + 1) = fact('bore', say('mm', d));
        c = calcOf('shafthub');
        if strcmp(bore(1).on, 'spline')
            ways{end + 1} = 'spline';
            if ~isempty(c) && strcmp(c.in.joint, 'spline') && abs(c.in.m_mm * (c.in.z + 1) - d) <= c.in.m_mm
                facts(end + 1) = fact('spline_size', say('spline_is', c.in.m_mm, c.in.z));
            else
                facts(end + 1) = missing('spline_size', 'calc.shafthub');
            end
        elseif ~isempty(c) && strcmp(c.in.joint, 'key') && abs(c.in.dk_mm - d) < 1e-3
            ways{end + 1} = 'key';
            facts(end + 1) = fact('key_length', say('mm', c.in.lk_mm));
        elseif ~isempty(c) && strcmp(c.in.joint, 'press') && abs(c.in.DF_mm - d) < 1e-3
            ways{end + 1} = 'press';
            press(d);
        else
            ways{end + 1} = 'hub';
            facts(end + 1) = missing('joint', 'calc.shafthub');
        end
    end

    function press(d)
        c = calcOf('shafthub');
        T = NaN;
        if ~isempty(c) && strcmp(c.in.joint, 'press') && abs(c.in.DF_mm - d) < 1e-3
            T = valueOf(c.out, 'T_joint');
        end
        if isnan(T)
            facts(end + 1) = missing('press_heat', 'calc.shafthub');
        else
            facts(end + 1) = fact('press_heat', say('celsius', ceil(T)));
        end
    end

    function bolts()
        % What holds the flanges together, and the torque of its bolts.
        for h = hardware('joint_')
            facts(end + 1) = piece(h); %#ok<AGROW>
            thread = h.thread;
            if strcmp(h.id, 'joint_bolt') && ~isempty(thread)
                c = calcOf('bolt');
                T = NaN;
                if ~isempty(c) && strcmp(c.in.thread, thread)
                    T = valueOf(c.out, 'M_A');
                end
                if isnan(T)
                    facts(end + 1) = missing('torque', 'calc.bolt'); %#ok<AGROW>
                else
                    facts(end + 1) = fact('torque', say('newton_metre', round(T, 2, 'significant'))); %#ok<AGROW>
                end
            end
        end
    end

    function h = hardware(prefix)
        % The bought pieces of the plan whose id begins so (P.layout.hardware), a row.
        h = [];
        if isfield(P.layout, 'hardware') && ~isempty(P.layout.hardware)
            h = reshape(P.layout.hardware, 1, []);
            h = h(startsWith({h.id}, prefix));
        end
    end

    function ringIn(p)
        % A ring gear: loose in its place, or held by pins and a snap ring where the plan has
        % them. Those of the second ring along the axis have a 2 behind their id.
        rings = P.parts(strcmp({P.parts.kind}, 'ring'));
        z = arrayfun(@(q) q.instances(1).t(3), rings);
        [~, order] = sort(z);
        rank = find(strcmp({rings(order).id}, p.id));
        h = hardware('ring_');
        if ~isempty(h)
            h = h(endsWith({h.id}, '2') == (rank > 1));
        end
        ways{end + 1} = 'ring';
        if ~isempty(h)
            ways{end} = 'ring_held';
        end
        for one = h
            facts(end + 1) = piece(one); %#ok<AGROW>
        end
    end

    function fitsOf(p, on, s)
        % The fits of the seats this bearing goes on: on the shaft and in the housings.
        t = A.normal.instances(strcmp({A.normal.instances.name}, s.instances{1})).M(10:12);
        facts(end + 1) = fact('bearing_size', say('bearing_is', p.bearing.d, p.bearing.D, p.bearing.B));
        housings = P.parts(strcmp({P.parts.kind}, 'housing'));
        for q = [{on.id}, {housings.id}]
            b = withSeats(q{1});
            T = gbd.cad.drw.proposals(b, rules);
            at = b.instances(1).t;
            for f = reshape(T.fits, 1, [])
                u = b.surfaces(strcmp({b.surfaces.id}, f.surfaceId));
                z = at(3) + [u.z0, u.z1];
                same = strcmp(u.type, 'bearing_seat_shaft') || norm(at(1:2) + u.center - t(1:2)) < 1e-3;
                if any(strcmp(u.type, {'bearing_seat_shaft', 'bearing_seat_housing'})) && same ...
                        && min(z(2), t(3) + p.bearing.B) - max(z(1), t(3)) > p.bearing.B / 2
                    facts(end + 1) = fact(['fit_' extractAfter(u.type, 'bearing_seat_')], say('fit_is', u.d, f.class)); %#ok<AGROW>
                end
            end
        end
    end

    function phasing(planet)
        % Planets that stand at equal angles fit only when (z_s + z_r)/N is a whole number.
        mates = P.parts(~cellfun(@isempty, {P.parts.gear}));
        mates = mates(arrayfun(@(q) q.group == planet.group && ~strcmp(q.id, planet.id), mates));
        ring = mates(arrayfun(@(q) q.gear.internal, mates));
        sun = mates(arrayfun(@(q) ~q.gear.internal && contains(q.gear.mate, 'planet'), mates));
        if isscalar(ring) && isscalar(sun)
            n = (sun.gear.z + ring.gear.z) / planet.qty;
            key = 'phase_ok';
            if abs(n - round(n)) > 1e-9
                key = 'phase_bad';
            end
            checks(end + 1) = fact('check_phase', say(key, sun.gear.z, ring.gear.z, planet.qty, n));
        end
    end

    function meshes(s)
        % The teeth that come together in this step: their backlash and how they touch.
        there = unique(cellfun(@(n) of(n), [s.prev, s.instances], 'UniformOutput', false));
        for id = s.parts
            p = partOf(id{1});
            if isempty(p.gear) || isempty(p.gear.mate)
                continue
            end
            for m = P.parts(ismember(ids, there) & ~strcmp(ids, p.id))
                if isempty(m.gear) || ~(strcmp(p.gear.mate, m.id) || strcmp(m.gear.mate, p.id)) ...
                        || any(strcmp(s.parts, m.id)) && find(strcmp(s.parts, m.id)) < find(strcmp(s.parts, p.id))
                    continue
                end
                pair = {[p.name_tr ' – ' m.name_tr], [p.name_en ' – ' m.name_en]};
                c = calcOf('gearpair');
                j = NaN;
                if ~isempty(c) && isequal(sort([c.in.z1, c.in.z2]), sort([p.gear.z, m.gear.z]))
                    j = valueOf(c.out, 'jn');
                end
                label = say('check_backlash', pair);
                if isnan(j)
                    one = missing('check_backlash', 'calc.gearpair');
                    [one.label_tr, one.label_en] = label{:};
                    checks(end + 1) = one; %#ok<AGROW>
                else
                    checks(end + 1) = labelled(label, say('mm', round(j, 3))); %#ok<AGROW>
                end
                checks(end + 1) = labelled(say('check_contact', pair), say('contact')); %#ok<AGROW>
            end
        end
    end

    function c = calcOf(name)
        % The inputs and results of a calculator, [] when it was not run.
        c = [];
        if isfield(calcs, name) && isstruct(calcs.(name)) && all(isfield(calcs.(name), {'in', 'out'})) ...
                && isstruct(calcs.(name).in) && isstruct(calcs.(name).out)
            c = calcs.(name);
        end
    end
end

% ================================================================ local functions

function f = fact(key, value)
f = labelled(say(key), value);
end

function f = piece(h)
% A row of the bought pieces: how many, of which size and standard.
size_ = {gbd.cad.hardwareSize(h.size, 'tr'), gbd.cad.hardwareSize(h.size, 'en')};
if isfield(h, 'standard') && ~isempty(h.standard)
    size_ = strcat(size_, [', ' h.standard]);
end
f = labelled({h.name_tr, h.name_en}, say('pieces', h.qty, size_));
end

function f = labelled(label, value)
f = struct('label_tr', label{1}, 'label_en', label{2}, 'value_tr', value{1}, 'value_en', value{2}, 'tool', '');
end

function f = missing(key, tool)
f = fact(key, say('not_calculated'));
f.tool = tool;
end

function x = valueOf(out, id)
x = NaN;
if isfield(out, 'rows') && ~isempty(out.rows)
    r = out.rows(strcmp({out.rows.id}, id));
    if isscalar(r) && isnumeric(r.value) && isscalar(r.value)
        x = r.value;
    end
end
end

function s = joined(c)
s = strjoin(unique(c, 'stable'), '; ');
s = strrep(s, '; ', ' · ');
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['cadstage_' key], varargin{:});
end
