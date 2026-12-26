function [ok, cut] = seatsFree(V, a, b, r)
%SEATSFREE Whether a drilling leaves the bolts of the housing their seats.
%   ok = seatsFree(V, a, b, r): the drilling has the radius r and the axis from a to b [x y z], and V.metal of
%   metal round it. V.washers are the washers with the heads and nuts on them (private/bodies).
%
%   Its metal ends before a seat, or it is cut back there, as the seat of a bolt on a casting is faced
%   anyway: then the cut, seat_play wider than the washer, leaves seat_land of metal beside the hole. The
%   cut is made along the bolt (seatCuts in addTo), so the hole keeps clear of it at every height.
%
%   [ok, cut] = ...: how deep the deepest cut goes into the metal [mm], 0 without one.

[ok, cut] = deal(true, 0);
S = V.washers;
if isempty(S)
    return
end
free = bodyGap(a, b, r, S, V.metal);
near = find(free < V.metal - 1e-9);
if isempty(near)
    return
end
S = S(near, :);
rear = near <= size(V.washers, 1) / 2;                       % the rows of the rear face come first
S(rear, 3) = -Inf;
S(~rear, 4) = Inf;
S(:, 5) = S(:, 5) + gbd.cad.oil.size('seat_play');
ok = all(bodyGap(a, b, r, S) >= gbd.cad.oil.size('seat_land') - 1e-9);
cut = max(V.metal - free(near));
end
