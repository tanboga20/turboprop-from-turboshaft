function R = running(res, held)
%RUNNING What the temperatures of a design ask of its bearings: clearance class and heat.
%   R = gbd.size.running(res) for a gbd.run result with a design is a struct array, one element
%   per rolling bearing of the shafts and per roller planet bearing:
%     key      its key in gbd.arch.parts(res).bearings, of a planet bearing in .planetary
%     part     the ids of its parts in the part plan, a cellstr
%     at       its names in the table of bearings of the temperature page, a cellstr
%     class    the first class from the one of the inputs on (CN, C3, C4, for a roller bearing
%              also C5) whose smallest clearance is larger than what the worst corner takes
%              away. Where none is, a roller bearing gets a special clearance on order
%              (gbd.therm.special): from the first multiple of 5 µm that holds, as wide as C5, the
%              app's own rule. A four-point bearing keeps the last class: more clearance would
%              change its contact angle, which the app does not calculate. '' for a planet bearing,
%              whose clearance is ground. Bearings drawn as one part are one order: they get the largest class any
%              of them needs
%     name     what it is called, {tr, en}
%     from     the class of the inputs, '' for a planet bearing
%     seat     tolerance class of its seat on the shaft: that of the makers' tables, or the next tighter one
%              whose interference the worst corner does not use up, or at least the middle
%              coefficients do not (gbd.size.seatOf). Bearings
%              drawn as one part get the tightest class any of them needs. '' for a planet bearing
%     seat_from  that of the makers' tables
%     hold     what the worst corner leaves of the interference of the inner ring [µm], with the
%              seat of the tables and with the one it gets, both at the temperatures it ends with;
%              negative where the ring is loose. NaN for a planet bearing
%     mid      what the middle coefficients leave of it with the seat it gets [µm]
%     needed   the clearance the worst corner of cold start, take-off and the other operating
%              points takes away [µm]
%     when     the moment of that corner in words, {tr, en}
%     S        its smallest clearance [µm], that of the inputs and the one it gets: of the class,
%              or of a planet bearing the one it is ground to, the smallest whole number of µm
%              from that of the inputs on (gbd.size.planetPlay)
%     typed    whether the user gave the clearance of a planet bearing: it then stays as it is
%     hot      its highest temperature with the middle and with the worst coefficients [°C]
%     house    the same of the housing round it, NaN for a planet bearing. The liners of the housing
%              are chosen for it (gbd.size.linerHeat)
%     start    housing and outer ring in the moment of a cold start in which its liner loads the housing
%              most, with the middle and then with the worst coefficients [°C], NaN without a liner
%     seat_gap   a row for each of its places: how far the shaft can move across it at the largest power, on the
%              diameter [µm]: the clearance left inside it and how loose its outer ring sits, with the tightest
%              and with the loosest pair the tolerances allow. NaN for a ball or planet bearing
%     size     its bore and outside diameter [mm]
%     steel    the steel of its rings and rollers for the worst of them, 'normal', 'S1' or 'M50'
%              (gbd.size.steelOf). Bearings drawn as one part are of one steel
%     more_oil   the oil it gets over what its heat asks for [-] (gbd.size.oilOf) and its highest
%              temperature without that [°C]; [1 NaN] here, gbd.size.withRunning fills it
%     T        the temperature at each step of the mission [°C], a row: the hottest of rings
%              and rollers with the middle coefficients, straight lines between the operating
%              points calculated
%     gap      the largest clearance it can have in the mission [µm], at the step with most of it:
%              the largest one of its class, less what the loosest fit and the temperatures take
%   R = gbd.size.running(res, held) starts from held, an earlier answer: the temperatures are
%   those with its clearances and seats, and no bearing gets less than it has there. The coefficients of
%   the worst cold start are first those of the most critical bearing, so with a larger class
%   for that one another bearing comes next. gbd.size.withRunning repeats until none changes.
%   All from gbd.calc.thermal.plays with the inputs of the design, whose cruise is here the
%   step of the mission with the least torque. A bearing without a row in the table of
%   clearances keeps its class. [] for an empty result or a run
%   without a design. gbd.size.withRunning puts R into a result, where the pages find it.

R = [];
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
plays = heat(res, 'play');
[~, B] = gbd.calc.shared.designPlan(res);
mission = res.R.in.mission;
asked = gbd.arch.brgRun(res.params);
fits = gbd.calc.fits.designSets(plain(res));    % behind the planets, a set per bearing of A.bearings
all = {'CN', 'C3', 'C4', 'C5'};
classes = all(max([1, find(strcmp(all, asked.class))]):end);

R = struct('key', {}, 'part', {}, 'at', {}, 'name', {}, 'class', {}, 'from', {}, 'seat', {}, 'seat_from', {}, 'hold', {}, 'mid', {}, ...
    'needed', {}, 'when', {}, 'S', {}, 'hot', {}, 'house', {}, 'start', {}, 'size', {}, 'steel', {}, 'more_oil', {}, 'T', {}, 'gap', {}, ...
    'typed', {}, 'd', {}, 'seat_gap', {}, 'low', {}, 'up', {});   % what the class adds to the smallest and largest clearance
[loss, part, at] = bearingsOf(B);
for p = plays
    if strcmp(p.type, 'film')
        continue
    end
    k = p.k;
    T = atSteps(max(p.T, [], 2));
    gap = max(atSteps(p.most));
    x = struct('key', loss{k}, 'part', {part(k)}, 'at', {at(k)}, 'name', {{'', ''}}, 'class', '', 'from', '', ...
        'seat', '', 'seat_from', '', 'hold', [NaN NaN], 'mid', NaN, ...
        'needed', p.needed, 'when', {p.when}, 'S', p.S0(1) * [1 1], 'hot', p.hot, 'house', p.house, 'start', p.start, 'size', [p.d, p.D], 'steel', 'normal', ...
        'more_oil', [1 NaN], 'T', T, 'gap', gap, 'typed', false, 'd', NaN, 'seat_gap', gapOf(p), 'low', 0, 'up', 0);
    own_steel = asked.steel;
    if strcmp(p.type, 'planet')
        own_steel = asked.planet_steel;
    end
    if strcmp(own_steel, 'vimvar')
        x.steel = 'M50';                    % the steel chosen for the life is this one
    end
    had = [];
    if ~isempty(held)
        had = held(strcmp({held.key}, x.key));
        if had.needed > x.needed
            [x.needed, x.when] = deal(had.needed, had.when);
        end
        x.steel = had.steel;
    end
    x.steel = gbd.size.steelOf(x.hot(2), x.steel);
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
                if ~isempty(gbd.therm.special(had.class))   % made to order: behind the classes
                    its{end + 1} = had.class; %#ok<AGROW>
                    S(end + 1, :) = gbd.therm.special(had.class); %#ok<AGROW>
                end
                now = find(strcmp(its, had.class));
            end
            if strcmp(kind, 'roller') && S(end, 1) <= x.needed
                low = 5 * (floor(x.needed / 5) + 1);
                S(end + 1, :) = [low, low + round(diff(S(end, :)))]; %#ok<AGROW>
                its{end + 1} = gbd.therm.special(S(end, :)); %#ok<AGROW>
            end
            n = max(now, find([S(1:end - 1, 1).' > x.needed, true], 1));
            x.class = its{n};
            x.S = S([1, n], 1).';
            x.up = S(n, 2) - S(now, 2);
            x.low = S(n, 1) - S(now, 1);
            x.gap = gap + x.up;
            x.seat_gap = x.seat_gap + [x.low, x.up];
        end
    end
    same = find(strcmp({R.key}, x.key), 1);     % two gears of one kind have the same bearings
    if isempty(same)
        R(end + 1) = x; %#ok<AGROW>
    else
        a = R(same);
        R(same) = worse(a, x);
        if ~isempty(x.seat)                     % the tighter seat of the two, and the looser ring
            I = [least(a), least(x)];
            R(same).hold = [min(a.hold(1), x.hold(1)), min([a.hold(2), x.hold(2)] + max(I) - I)];
            R(same).mid = min([a.mid, x.mid] + max(I) - I);
            if I(2) > I(1)
                R(same).seat = x.seat;
            end
        end
    end
end
for k = 1:numel(R)                          % one part is one order
    for n = find(arrayfun(@(x) ~isempty(intersect(x.part, R(k).part)), R))
        if ~isempty(R(n).class) && R(n).S(2) > R(k).S(2)   % one bore, so one table of classes
            R(k).class = R(n).class;
            R(k).S(2) = max(R(k).S(2), R(n).S(2));
            R(k).gap = R(k).gap - R(k).up + R(n).up;
            R(k).seat_gap = R(k).seat_gap + [R(n).low - R(k).low, R(n).up - R(k).up];
            [R(k).low, R(k).up] = deal(R(n).low, R(n).up);
        end
        R(k).steel = better(R(k).steel, R(n).steel);
        if ~isempty(R(k).seat) && ~isempty(R(n).seat) && least(R(n)) > least(R(k))
            R(k).hold(2) = R(k).hold(2) + least(R(n)) - least(R(k));
            R(k).mid = R(k).mid + least(R(n)) - least(R(k));
            R(k).seat = R(n).seat;
        end
    end
end
R = rmfield(R, {'low', 'up', 'd'});

    function x = seated(x, p, had)
        % The seat of the inner ring of the bearing x on its shaft.
        i = find(strcmp({A.bearings.key}, x.key), 1);
        if isempty(i) || ~isfield(fits(i).values, 'shaft_class')
            return
        end
        [x.seat_from, x.seat] = deal(fits(i).values.shaft_class);
        x.hold = p.hold(1) * [1 1];
        x.d = p.d;
        if ~isempty(had)
            x.seat = had.seat;
        end
        if ~strcmp(x.seat, x.seat_from)     % what the seat of the tables leaves at the temperatures now
            old = x;
            old.seat = x.seat_from;
            x.hold(1) = min(had.hold(1), p.hold(1) + least(old) - least(x));
        end
        s = gbd.size.seatOf(p.d, x.seat, p.hold, asked.accuracy);
        [x.seat, x.hold(2), x.mid] = deal(s.class, s.hold(1), s.hold(2));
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

function g = gapOf(p)
% How far the shaft can move across the roller bearing p at the largest power: the tightest and the loosest pair [µm].
k = find(p.f_T == max(p.f_T), 1);
g = [p.least(k), p.most(k)] + p.loose(k, [2 1]);       % loose has the loosest pair first
g = max(g, 0);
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
a.hot = max(a.hot, b.hot);
a.house = max(a.house, b.house);
shift = @(x) [max(a.low, b.low), max(a.up, b.up)] - [x.low, x.up];
a.seat_gap = [a.seat_gap + shift(a); b.seat_gap + shift(b)];
for i = [1 3]                               % the start in which the ring is farther ahead of the housing
    if b.start(i + 1) - b.start(i) > a.start(i + 1) - a.start(i)
        a.start(i:i + 1) = b.start(i:i + 1);
    end
end
a.steel = better(a.steel, b.steel);
[a.gap, a.low, a.up] = deal(max(a.gap, b.gap), max(a.low, b.low), max(a.up, b.up));
if b.needed > a.needed
    [a.needed, a.when, a.class, a.S] = deal(b.needed, b.when, b.class, b.S);
end
end

function s = better(a, b)
% The steel of the two that stands more heat.
s = a;
if gbd.calc.bearing.steelLimit(b) > gbd.calc.bearing.steelLimit(a)
    s = b;
end
end

function res = plain(res)
% The result without an earlier answer.
if isfield(res.R, 'sized') && isfield(res.R.sized, 'running')
    res.R.sized.running = [];
end
end
