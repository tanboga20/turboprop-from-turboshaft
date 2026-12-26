function res = withRunning(res, progress)
%WITHRUNNING A design whose oil and bearings follow from its temperatures.
%   res = gbd.size.withRunning(res) calculates the temperatures of the design and puts into
%   res.R.sized
%     oil       the smallest change of oil and finish that keeps the teeth from scuffing
%               (gbd.size.scuffing), [] when nothing is changed
%     scuffing  what was tried for it, with the cost in oil and in cooler
%     brg_oil   the bearings that get more oil than their heat asks for, a struct by the key of the
%               bearing: a bearing too hot for the standard steel (gbd.calc.bearing.steelLimit) in
%               the worst case gets the first of 1.5 and 2 times the oil that keeps it below.
%               One for which neither is enough keeps its oil and gets another steel
%     running   the clearance class of each bearing, the fit of its inner ring, its steel and its
%               temperature at each step of the mission (gbd.size.running), with that oil.
%               Repeated with the new clearances and fits, as a tighter ring takes clearance
%               away, until no bearing asks for more, at most ROUNDS times
%     liner_T   the temperatures at the seats of the housing, which its liners are chosen for
%               (gbd.size.linerHeat): a row for each bearing, two where its seat is so near to a step of
%               this table that it depends on the liners; [] in a design that is not hot
%   The pages of oil, temperature, gear contact, bearings and planets, the part plan and the
%   parts list read them from there (gbd.size.oilOf, gbd.size.runningOf).
%   progress is that of gbd.size.settle: progress('size_heat', n, NaN) is called before the n-th
%   calculation of the temperatures. A result without a
%   design comes back as it is, and so does one whose temperatures cannot be calculated:
%   res.R.sized.running is then []. The trace gets the step layout.heat (gbd.size.heatEntry), behind
%   the last step of the layout. The last results are kept.

if ~isfield(res, 'R') || isempty(gbd.arch.parts(res).arch)
    return
end
if nargin < 2 || isempty(progress)
    progress = @(varargin) [];
end
own = gbd.calc.shared.oneDesign(res);
own.params = gbd.calc.shared.Reads.of(res.params);      % another input that this does not read changes nothing here
now = {res.arch, res.R.best, res.R.in, own.params, typed(res, 'planet_play_um'), gbd.calc.shared.detailOf(res)};
res = put(res, gbd.calc.shared.remember('with_running', now, @() found(own, progress)));
if isfield(res, 'trace') && ~isempty(res.trace)
    res.trace(strcmp({res.trace.id}, 'layout.heat')) = [];
    e = gbd.size.heatEntry(res.R.sized);
    if ~isempty(e)
        k = find(startsWith({res.trace.id}, 'layout.'), 1, 'last');
        T = [reshape(res.trace(1:k), 1, []), e, reshape(res.trace(k + 1:end), 1, [])];
        if iscolumn(res.trace)
            T = T(:);
        end
        res.trace = T;
    end
end
end

function s = found(res, progress)
% The fields of R.sized of a design, with ROUNDS calculations of the temperatures at most, and MORE where
% the liners go to and fro between two temperatures.
[ROUNDS, MORE] = deal(5, 2);
s = struct('oil', [], 'scuffing', [], 'brg_oil', [], 'running', [], 'liner_T', []);
own = put(res, s);
[n, stopped] = deal(0, false);
try
    tell();
    s.scuffing = gbd.size.scuffing(own);    % the oil first: it does not ask for the classes
    s.oil = s.scuffing.oil;
    if ~isempty(s.oil)
        own = put(own, struct('oil', s.oil));
    end
    tell();
    s.running = gbd.size.running(own);
    [own, s, before] = withBearingOil(own, s, @tell);
    moved = ~isempty(s.running) && (~isequal(cellfun(@(S) S(1), {s.running.S}), cellfun(@(S) S(2), {s.running.S})) ...
        || ~isequal({s.running.seat}, {s.running.seat_from}));
    for round = 2:ROUNDS
        heat = gbd.size.linerHeat(s.running);
        if ~moved && isequal(heat, s.liner_T)
            break
        end
        linersFor(heat);                    % a tighter liner takes clearance from its bearings when cold
    end
    % Where a seat is near a step of gbd.size.linerHeat, the rounds go to and fro: with the liners of one
    % step the housing gets warm enough for the next, with those of the next it does not (T56: 140.3 and
    % 139.9 °C). Then the liners are chosen for both.
    for round = 1:MORE
        heat = gbd.size.linerHeat(s.running);
        if holdsRows(s.liner_T, heat) && (round == 1 || ~moved)
            break
        end
        linersFor(unique([s.liner_T; heat], 'rows'));
    end
    s.running = cooled(s, before);
catch e
    if stopped || ~startsWith(e.identifier, 'gbd:')   % no oil flow, no material: no temperatures
        rethrow(e)
    end
end

    function linersFor(heat)
        % the temperatures again, with the liners chosen for the rows heat of gbd.size.linerHeat
        s.liner_T = heat;
        own = put(own, struct('liner_T', heat));
        tell();
        next = gbd.size.running(own, s.running);
        moved = ~isequal({next.S, next.class, next.seat}, {s.running.S, s.running.class, s.running.seat});
        s.running = next;
    end

    function tell()
        [n, stopped] = deal(n + 1, true);
        progress('size_heat', n, NaN);          % an error here is the user's Stop
        stopped = false;
    end
end

function tf = holdsRows(liner_T, heat)
% Whether liners chosen for the rows liner_T are chosen for the rows heat too; [] is a housing that is
% nowhere hotter than the rule.
tf = isempty(heat) || (~isempty(liner_T) && all(ismember(heat, liner_T, 'rows')));
end

function [own, s, before] = withBearingOil(own, s, tell)
% More oil for the bearings that are too hot for the standard steel, where that is enough; before is
% s.running without it.
limit = gbd.calc.bearing.steelLimit('normal');
before = s.running;
if isempty(before)
    return
end
keys = {before.key};
T = cellfun(@(x) x(2), {before.hot});
oil = struct();
for flow = [1.5 2]
    hot = keys(T > limit);
    if isempty(hot)
        break
    end
    more = oil;
    for key = hot
        more.(key{1}) = flow;
    end
    tell();
    T = hottest(put(own, struct('brg_oil', more)), keys);
    for key = intersect(hot, keys(T <= limit))
        oil.(key{1}) = flow;
    end
end
if isempty(fieldnames(oil))
    return
end
s.brg_oil = oil;
own = put(own, struct('brg_oil', oil));
tell();
s.running = gbd.size.running(own);
end

function R = cooled(s, before)
% The bearings with what the oil of each of them changed.
R = s.running;
for k = 1:numel(R)
    if isfield(s.brg_oil, R(k).key)
        R(k).more_oil = [s.brg_oil.(R(k).key), before(strcmp({before.key}, R(k).key)).hot(2)];
    end
end
end

function res = put(res, s)
if ~isfield(res.R, 'sized') || isempty(res.R.sized)
    res.R.sized = struct();
end
for f = reshape(fieldnames(s), 1, [])
    res.R.sized.(f{1}) = s.(f{1});
end
end
