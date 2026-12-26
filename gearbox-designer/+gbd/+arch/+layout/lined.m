function s = lined(d, D, B_qj, B, r, room)
%LINED The steel liners round the main bearings of a shaft, as they are drawn.
%   s = gbd.arch.layout.lined(d, D, B_qj, B, r, room): d the shaft, D the outer diameter of its
%   bearings, B_qj and B the widths of the four-point bearing and of a roller [mm], numbers or
%   arrays; r gbd.arch.layout.drawnRules; room, optional, what a gear beside the liner of the
%   single roller leaves it from the axis outwards [mm]. s has the fields
%     D_o        the outer diameter of the liner about the pair (gbd.cad.plan.linerSize)
%     one, two   what the shoulder of the liner takes along the axis beside a single roller and
%                between the two bearings of the pair
%     pair, L_pair       volume and length of the liner of the four-point bearing and its roller
%     D_one      the outer diameter of the liner of the single roller, D without a liner
%     open, closed, plain   its volume with a shoulder the shaft goes through, with a closed
%                end, and without a shoulder
%     L_one      its length with a shoulder
%     ring       the ring on the shaft between the two bearings of the pair (gbd.cad.part.spacer)
%   The bore round the four-point bearing is 2 qj_gap wider than its ring (gbd.cad.plan.ringGap), and the
%   liner of the pair so much larger outside.
%   Volumes in mm^3. The shapes are those of gbd.cad.plan.linerSeat and gbd.cad.part.liner; the
%   holes for the pins of the outer rings (some grams) are left out.

[c, drill, land, g] = deal(r.running_clearance, r.liner_drill, r.liner_land, r.liner_groove);
[s.one, s.two] = deal(drill + 2 * land + c, drill + 2 * land + 2 * c);
t = walls(d, D, r.qj_gap, r);
s.D_o = D + 2 * r.qj_gap + 2 * t;
[R, Ri] = deal(s.D_o / 2, D / 2);
ri = d / 2 + r.shoulder_ratio * (D - d) / 2 + c;
rim = D / 2 - r.outer_land * (D - d) / 2;
jets = ri + drill + land <= rim;                           % room for the oil jets of the shoulder
groove = @(R, w) pi * (R.^2 - (R - g).^2) .* w;
between = pi * (R.^2 - ri.^2) * s.two - 2 * c * pi * (rim.^2 - ri.^2) - groove(R, min(drill + 2 * c, s.two - 3));
bare = pi * (R.^2 - Ri.^2);
s.L_pair = B_qj + B + s.two;
free = pi * (R.^2 - (Ri + r.qj_gap).^2);                   % beside the ring that stands free
s.pair = free .* B_qj + bare .* B + jets .* between + ~jets .* bare * s.two;
t = walls(d, D, [], r);                                    % the liner of the single roller
R = Ri + t;
if nargin > 5
    left = min(floor(2 * (room - Ri)) / 2, r.liner_t);      % an endless room leaves the wall as it is
    t = (left >= r.liner_t) .* t + (left < r.liner_t & left >= r.liner_t_min) .* max(left, 0);
    R = Ri + t;
end
s.D_one = 2 * R;
there = t > 0;
bare = pi * (R.^2 - Ri.^2);
w = min(drill + 2 * c, drill + 2 * land - 3);
s.plain = bare .* B;
s.open = s.plain + there .* jets .* (pi * (R.^2 - ri.^2) * s.one - c * pi * (rim.^2 - ri.^2) - groove(R, w));
s.closed = s.plain + there .* jets .* (pi * R.^2 * s.one - c * pi * rim.^2 - groove(R, w));
s.L_one = B + there .* jets .* s.one;
s.ring = pi / 4 * ((d + r.shoulder_ratio * (D - d)).^2 - d.^2) * s.two;
end

function t = walls(d, D, gap, r)
% The wall of the liner for each roller with the bore d and the outer diameter D, as gbd.cad.plan.linerSeat
% takes it: cold, the ring of the roller presses on the liner too. gap, [] for a roller alone: that round the
% four-point bearing beside it. A search asks for the same few.
persistent known of at                         % of one alloy of the housing; at: the row of known by the shaft
if isempty(known) || ~isequal(of, r.alloy)
    [known, of, at] = deal(zeros(0, 4), r.alloy, zeros(2, 5e4));
end
[pair, more] = deal(~isempty(gap), max([gap, 0]));
[d, D] = deal(d + 0 * D, D + 0 * d);
t = NaN(size(D));
good = isfinite(D);
all_ = [reshape(d(good), [], 1), reshape(D(good), [], 1)];
place = round(100 * all_(:, 1)) + 1;
if all(place >= 1 & place <= size(at, 2))      % nearly always every shaft is known
    k = at(pair + 1, place);
    if all(k > 0) && all(abs(known(k, 1:2) - all_) < 1e-9, 'all')
        t(good) = known(k, 4);
        return
    end
end
for x = unique(all_, 'rows').'
    k = find(all(abs(known(:, 1:3) - [x.', pair]) < 1e-9, 2), 1);
    if isempty(k)
        rings = [x.', 0; repmat([x.', more], pair, 1)];
        size_ = gbd.cad.plan.linerSize(x(2) + 2 * more, r.housing_wall, [], r.alloy, rings);
        known(end + 1, :) = [x.', pair, size_.t]; %#ok<AGROW>
        k = size(known, 1);
    end
    place = round(100 * x(1)) + 1;
    if place >= 1 && place <= size(at, 2)
        at(pair + 1, place) = k;
    end
    t(d == x(1) & D == x(2)) = known(k, 4);
end
end
