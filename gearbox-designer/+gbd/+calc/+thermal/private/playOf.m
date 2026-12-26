function p = playOf(M, A, in)
%PLAYOF What gbd.size.running reads of the calculation A (analyse) of the temperature page.
%   p = playOf(M, A, in) has an element per bearing: its number, type, bore and outside diameter, the
%   clearance used up at the worst corner, the moment of it {tr, en}, its smallest and largest one [µm],
%   and per operating point the torque and the speed as shares, the middle temperatures of inner ring,
%   rollers and outer ring [°C] and the largest clearance it can have there [µm]. hold is what is
%   left of the interference of its inner ring with the worst and with the middle coefficients [µm],
%   negative when the ring is loose, NaN without an inner ring. hot is the highest temperature of
%   its rings and rollers with the middle and with the worst coefficients [°C], house the same of the
%   housing round it, NaN without one.
%   start is the moment of a cold start in which its liner loads the housing most: the temperatures of
%   the housing and of the outer ring [°C], those with the middle coefficients and then those with the
%   worst ones. The ring warms up before the housing and presses on it from inside. NaN without a liner.
%   loose is how loose the outer ring of a roller bearing sits in its bore per operating point, on the
%   diameter and with the middle coefficients: [the loosest, the tightest] pair the tolerances allow [µm], 0
%   where the ring is still held, NaN for a bearing of another kind. least and most are the smallest and the
%   largest clearance left inside it there.

p = struct('k', {}, 'type', {}, 'd', {}, 'D', {}, 'hot', {}, 'house', {}, 'start', {}, 'hold', {}, 'needed', {}, 'when', {}, ...
    'S0', {}, 'f_T', {}, 'f_n', {}, 'T', {}, 'least', {}, 'most', {}, 'loose', {});
share = struct('takeoff', in.top_pct / 100, 'continuous', 1, 'cruise', in.cruise_pct / 100, 'idle', in.idleT_pct / 100);
state = {A.steady.state};
f_T = cellfun(@(s) share.(s), state).';
f_n = 1 - (1 - in.idlen_pct / 100) * strcmp(state, 'idle').';
T = cat(2, A.steady.mid).';
for q = A.item(strcmp({A.item.kind}, 'play'))
    b = M.bearings(q.k);
    [hold, house] = deal([NaN NaN]);
    start = nan(1, 4);
    ring = A.item(strcmp({A.item.kind}, 'inner_fit') & [A.item.k] == q.k);
    if ~isempty(ring)
        hold = [ring.bad.value, ring.mid.value];
        house = A.top(b.nh, :);
        start = [pressed(q, b, A.cold{1}), pressed(q, b, A.cold{2})];
    end
    loose = nan(numel(f_n), 2);
    if strcmp(b.type, 'roller')                 % the four-point bearing stands in a gap on purpose
        loose = max(0, -q.at(T, f_n).outer.I);
    end
    p(end + 1) = struct('k', q.k, 'type', char(b.type), 'd', b.d_mm, 'D', b.D_mm, 'hot', hotOf(M, A, q.k), 'house', house, ...
        'start', start, 'hold', hold, 'needed', q.needed, 'when', {q.when}, 'S0', q.S0, 'f_T', f_T, ...
        'f_n', f_n, 'T', T(:, [b.ni, b.nw, b.no]), 'least', q.least, 'most', q.most, 'loose', loose); %#ok<AGROW>
end
end

function T = pressed(q, b, T)
% The temperatures of the housing and of the outer ring of the bearing b in that row of T, those of a cold
% start, in which its liner loads the housing most.
boss = q.at(T, ones(size(T, 1), 1)).boss;           % the speed changes nothing at the outer ring
if isempty(boss)
    T = [NaN NaN];
    return
end
[~, i] = max(max(reshape(boss.eq_outer, size(T, 1), []), [], 2));
T = T(i, [b.nh, b.no]);
end
