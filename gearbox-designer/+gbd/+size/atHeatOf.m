function q = atHeatOf(q, res)
%ATHEATOF A design with an estimate of its running temperatures, from those of another design.
%   q = gbd.size.atHeatOf(q, res): q is a design of a search (gbd.size.candidate), res a result whose
%   temperatures are known (gbd.size.settle). q.R.sized then has the fields running and brg_oil, for
%   the planet bearings above all (gbd.size.planetLives). The whole calculation of them takes up to ten
%   seconds for a design (gbd.size.withRunning), this one a second or two at most:
%   1. The bearings of a design of the same arrangement are as warm as those of res. A planet bearing
%      of another size is ground to the clearance its own raceway needs then (gbd.size.planetPlay).
%      This decides where the planet bearings last FAR times the time asked for, or do not last
%      although those of res get all the oil there is.
%   2. Else the temperatures are calculated for q itself, a single time (gbd.size.running), and a
%      second time for a planet bearing too hot for the standard steel: as in gbd.size.withRunning it
%      gets more oil, but only where that is enough. The planet bearings that get more oil in res have
%      it from the start.
%   What it leaves out is the scuffing of the teeth, the liners and the oil between one and two times.
%   q comes back as it is when res has no temperatures.

FAR = 1.3;                                  % the lives of step 1 were up to 1.26 times those at the own temperatures
MORE = 2;                                   % times the oil, the most a bearing gets
if ~isfield(res.R, 'sized') || ~isfield(res.R.sized, 'running') || isempty(res.R.sized.running)
    return
end
[held, oil] = deal([], struct());
if strcmp(q.arch, res.arch)
    q.R.sized.running = ground(q, res);
    held = q.R.sized.running;
    if isfield(res.R.sized, 'brg_oil') && ~isempty(res.R.sized.brg_oil)
        oil = res.R.sized.brg_oil;
    end
    q.R.sized.brg_oil = oil;
end
P = gbd.size.planetLives(q);
if isempty(P)
    return
end
keys = {P.key};
L = vertcat(P.life);
least = min(L(:, 1) ./ L(:, 2));
cooled = isfield(oil, keys);
if ~isempty(held) && (least >= FAR || (least < 0.97 && all(cellfun(@(k) oil.(k) >= MORE, keys(cooled))) && all(cooled)))
    return
end
for k = keys(cooled)
    oil.(k{1}) = MORE;
end
q.R.sized.brg_oil = oil;
run = gbd.size.running(q, held);
if isempty(run)
    return
end
q.R.sized.running = run;
limit = gbd.calc.bearing.steelLimit('normal');
hot = keys(cellfun(@(k) run(strcmp({run.key}, k)).hot(2) > limit, keys));
if isempty(hot)
    return
end
other = oil;
for k = hot
    if isfield(oil, k{1})
        other = rmfield(other, k{1});
    else
        other.(k{1}) = MORE;
    end
end
x = q;
x.R.sized.brg_oil = other;
again = gbd.size.running(x, run);
for k = hot
    j = strcmp({run.key}, k{1});
    if isfield(oil, k{1})                   % more oil was not enough: it gets none
        oil = rmfield(oil, k{1});
        run(j) = again(j);
    elseif again(j).hot(2) <= limit
        oil.(k{1}) = MORE;
        run(j) = again(j);
    end
end
q.R.sized.running = run;
q.R.sized.brg_oil = oil;
end

function run = ground(q, res)
% The temperatures of res for q, each planet bearing with the clearance for its own size.
run = res.R.sized.running;
from = gbd.arch.parts(res).planetary;
to = gbd.arch.parts(q).planetary;
for k = 1:numel(run)
    a = strcmp({from.key}, run(k).key);
    b = strcmp({to.key}, run(k).key);
    if any(a) && any(b) && ~run(k).typed
        dT = gbd.size.planetPlay(from(a).ref.brg.D_or, run(k).needed);
        run(k).S(2) = gbd.size.planetPlay(to(b).ref.brg.D_or, dT, run(k).S(1));
    end
end
end
