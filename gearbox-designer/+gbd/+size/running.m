function [R, out] = running(res, held)
%RUNNING What the temperatures of a design ask of its bearings: clearance class and heat.
%   [R, out] = gbd.size.running(res) for a gbd.run result with a design is a struct array, one element
%   per rolling bearing of the shafts and per roller planet bearing:
%     key      its key in gbd.arch.parts(res).bearings, of a planet bearing in .planetary
%     part     the ids of its parts in the part plan, a cellstr
%     at       its names in the table of bearings of the temperature page, a cellstr
%     class    the first class from the one of the inputs on (CN, C3, C4, for a roller bearing
%              also C5) whose smallest clearance is larger than what the worst corner takes
%              away, the last one when none is; '' for a planet bearing, whose clearance is
%              ground. Bearings drawn as one part are one order: they get the largest class any
%              of them needs
%     name     what it is called, {tr, en}
%     from     the class of the inputs, '' for a planet bearing
%     seat     tolerance class of its seat on the shaft: that of the makers' tables, or the next tighter one
%              whose interference the worst corner does not use up (gbd.size.seatOf). Bearings
%              drawn as one part get the tightest class any of them needs. '' for a planet bearing
%     seat_from  that of the makers' tables
%     hold     what the worst corner leaves of the interference of the inner ring [µm], with the
%              seat of the tables and with the one it gets; negative where the ring is loose. NaN for
%              a planet bearing
%     needed   the clearance the worst corner of cold start, take-off and the other operating
%              points takes away [µm]
%     when     the moment of that corner in words, {tr, en}
%     S        its smallest clearance [µm], that of the inputs and the one it gets: of the class,
%              or of a planet bearing the one it is ground to, the smallest whole number of µm
%              from that of the inputs on (gbd.size.planetPlay)
%     typed    whether the user gave the clearance of a planet bearing: it then stays as it is
%     T        the temperature at each step of the mission [°C], a row: the hottest of rings
%              and rollers with the middle coefficients, straight lines between the operating
%              points calculated
%     gap      the largest clearance it can have in the mission [µm], at the step with most of it:
%              the largest one of its class, less what the loosest fit and the temperatures take
%   [R, out] = gbd.size.running(res, held) starts from held, an earlier answer: the temperatures are
%   those with its clearances and seats, and no bearing gets less than it has there. The page follows a cold
%   start with the worst coefficients of the bearing nearest to jamming only, so with a larger
%   class for that one another bearing comes next. gbd.size.withRunning repeats until none changes.
%   All from gbd.calc.thermal.compute with the inputs of the design, whose cruise is here the
%   step of the mission with the least torque. A bearing without a row in the table of
%   clearances keeps its class. out is that calculation. [] for an empty result or a run
%   without a design. gbd.size.withRunning puts R into a result, where the pages find it.

R = [];
out = [];
A = gbd.arch.parts(res);
if isempty(A.arch)
    return
end
own = typed(res, 'planet_play_um');
res = plain(res);
if nargin < 2
    held = [];
end
res.R.sized.running = held;
out = heat(res);
B = gbd.therm.bodies(res, gbd.calc.shared.designPlan(res));
mission = res.R.in.mission;
asked = gbd.arch.brgRun(res.params);
fits = gbd.calc.fits.designSets(plain(res));    % behind the planets, a set per bearing of A.bearings
all = {'CN', 'C3', 'C4', 'C5'};
classes = all(max([1, find(strcmp(all, asked.class))]):end);

R = struct('key', {}, 'part', {}, 'at', {}, 'name', {}, 'class', {}, 'from', {}, 'seat', {}, 'seat_from', {}, 'hold', {}, ...
    'needed', {}, 'when', {}, 'S', {}, 'T', {}, 'gap', {}, ...
    'typed', {}, 'd', {}, 'up', {});                              % what the class adds to the largest clearance
[loss, part, at] = deal({B.bearing.loss}, {B.bearing.part}, {B.bearing.id});
if ~isempty(B.planet)
    [loss, part, at] = deal([loss, {B.planet.loss}], [part, {B.planet.rollers}], [at, {B.planet.rollers}]);
end
for p = out.play
    if strcmp(p.type, 'film')
        continue
    end
    k = p.k;
    T = atSteps(max(p.T, [], 2));
    gap = max(atSteps(p.most));
    x = struct('key', loss{k}, 'part', {part(k)}, 'at', {at(k)}, 'name', {{'', ''}}, 'class', '', 'from', '', ...
        'seat', '', 'seat_from', '', 'hold', [NaN NaN], ...
        'needed', p.needed, 'when', {p.when}, 'S', p.S0(1) * [1 1], 'T', T, 'gap', gap, 'typed', false, 'd', NaN, 'up', 0);
    had = [];
    if ~isempty(held)
        had = held(strcmp({held.key}, x.key));
        if had.needed > x.needed
            [x.needed, x.when] = deal(had.needed, had.when);
        end
    end
    if strcmp(p.type, 'planet')
        x.name = nameOf(A.planetary, x.key);
        x.S(1) = asked.play_um;             % the page may have more: from held, or from the search
        x.typed = own;
        if ~own
            D_or = A.planetary(strcmp({A.planetary.key}, x.key)).ref.brg.D_or;
            x.S(2) = gbd.size.planetPlay(D_or, gbd.size.planetPlay(D_or, x.needed), x.S(2));
        end
    else
        x.name = nameOf(A.bearings, x.key);
        x = seated(x, p, had);
        kind = 'roller';
        if strcmp(p.type, 'ball')
            kind = 'four_point';
        end
        [x.class, x.from] = deal(classes{1});
        S = cell2mat(cellfun(@(c) gbd.therm.clearance(kind, p.d, c), classes(:), 'UniformOutput', false));
        made = ~isnan(S(:, 1));             % the classes this kind of bearing is made in
        S = S(made, :);
        its = classes(made);
        if made(1)
            now = 1;
            if ~isempty(had)
                now = find(strcmp(its, had.class));
            end
            n = max(now, find([S(1:end - 1, 1).' > x.needed, true], 1));
            x.class = its{n};
            x.S = S([1, n], 1).';
            x.up = S(n, 2) - S(now, 2);
            x.gap = gap + x.up;
        end
    end
    same = find(strcmp({R.key}, x.key), 1);     % two gears of one kind have the same bearings
    if isempty(same)
        R(end + 1) = x; %#ok<AGROW>
    else
        R(same) = worse(R(same), x);
    end
end
for k = 1:numel(R)                          % one part is one order
    for n = find(arrayfun(@(x) ~isempty(intersect(x.part, R(k).part)), R))
        if find(strcmp(all, R(n).class)) > find(strcmp(all, R(k).class))
            R(k).class = R(n).class;
            R(k).S(2) = max(R(k).S(2), R(n).S(2));
            R(k).gap = R(k).gap - R(k).up + R(n).up;
            R(k).up = R(n).up;
        end
        if ~isempty(R(k).seat) && ~isempty(R(n).seat) && least(R(n)) > least(R(k))
            R(k).hold(2) = R(k).hold(2) + least(R(n)) - least(R(k));
            R(k).seat = R(n).seat;
        end
    end
end
R = rmfield(R, {'up', 'd'});

    function x = seated(x, p, had)
        % The seat of the inner ring of the bearing x on its shaft.
        i = find(strcmp({A.bearings.key}, x.key), 1);
        if isempty(i) || ~isfield(fits(i).values, 'shaft_class')
            return
        end
        [x.seat_from, x.seat] = deal(fits(i).values.shaft_class);
        x.hold = p.hold * [1 1];
        x.d = p.d;
        if ~isempty(had)
            x.seat = had.seat;
            x.hold(1) = had.hold(1);
        end
        s = gbd.size.seatOf(p.d, x.seat, p.hold, asked.accuracy);
        [x.seat, x.hold(2)] = deal(s.class, s.hold);
    end

    function I = least(x)
        I = gbd.calc.fits.interference(x.d, 'bore', x.seat, asked.accuracy);
        I = I(1);
    end

    function y = atSteps(y)
        full = p.f_n == 1;
        [f, i] = unique(p.f_T(full));
        y = y(full);
        if isscalar(f)
            y = repmat(y(i), 1, size(mission, 1));
        else
            y = interp1(f, y(i), mission(:, 2).' * max(p.f_T), 'linear', 'extrap');
        end
    end
end

function t = nameOf(list, key)
t = {key, key};
k = find(strcmp({list.key}, key), 1);
if ~isempty(k)
    t = {list(k).label_tr, list(k).label_en};
end
end

function a = worse(a, b)
% Two places with the same bearing: one order for both.
a.part = unique([a.part, b.part], 'stable');
a.at = [a.at, b.at];
a.T = max(a.T, b.T);
[a.gap, a.up] = deal(max(a.gap, b.gap), max(a.up, b.up));
if b.needed > a.needed
    [a.needed, a.when, a.class, a.S] = deal(b.needed, b.when, b.class, b.S);
end
end

function res = plain(res)
% The result without an earlier answer.
if isfield(res.R, 'sized') && isfield(res.R.sized, 'running')
    res.R.sized.running = [];
end
end
