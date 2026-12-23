function res = withRunning(res)
%WITHRUNNING A design whose oil and bearings follow from its temperatures.
%   res = gbd.size.withRunning(res) calculates the temperatures of the design and puts into
%   res.R.sized
%     oil       the smallest change of oil and finish that keeps the teeth from scuffing
%               (gbd.size.scuffing), [] when nothing is changed
%     scuffing  what was tried for it, with the cost in oil and in cooler
%     running   the clearance class of each bearing, the fit of its inner ring and its
%               temperature at each step of the mission (gbd.size.running), with that oil.
%               Repeated with the new clearances and fits, as a tighter ring takes clearance
%               away, until no bearing asks for more, at most ROUNDS times
%   The pages of oil, temperature, gear contact, bearings and planets, the part plan and the
%   parts list read them from there (gbd.size.oilOf, gbd.size.runningOf). A result without a
%   design comes back as it is, and so does one whose temperatures cannot be calculated:
%   res.R.sized.running is then []. The trace gets the step layout.heat (gbd.size.heatEntry), behind
%   the last step of the layout. The last result is kept.

ROUNDS = 5;
persistent key kept
if ~isfield(res, 'R') || isempty(gbd.arch.parts(res).arch)
    return
end
now = {res.arch, res.R.best, res.R.in, res.params, typed(res, 'planet_play_um')};
if isempty(key) || ~isequaln(key, now)
    s = struct('oil', [], 'scuffing', [], 'running', []);
    own = put(res, s);
    try
        [s.running, out] = gbd.size.running(own);
        s.scuffing = gbd.size.scuffing(own, out);
        s.oil = s.scuffing.oil;
        if ~isempty(s.oil)
            own = put(own, struct('oil', s.oil));
            s.running = gbd.size.running(own);
        end
        moved = ~isempty(s.running) && (~isequal(cellfun(@(S) S(1), {s.running.S}), cellfun(@(S) S(2), {s.running.S})) ...
            || ~isequal({s.running.seat}, {s.running.seat_from}));
        for round = 2:ROUNDS
            if ~moved
                break
            end
            next = gbd.size.running(own, s.running);
            moved = ~isequal({next.S, next.class, next.seat}, {s.running.S, s.running.class, s.running.seat});
            s.running = next;
        end
    catch e
        if ~startsWith(e.identifier, 'gbd:')     % no oil flow, no material: no temperatures
            rethrow(e)
        end
    end
    [key, kept] = deal(now, s);
end
res = put(res, kept);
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

function res = put(res, s)
if ~isfield(res.R, 'sized') || isempty(res.R.sized)
    res.R.sized = struct();
end
for f = reshape(fieldnames(s), 1, [])
    res.R.sized.(f{1}) = s.(f{1});
end
end
