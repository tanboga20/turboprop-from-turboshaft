function rigid = carried(H, at, pair)
%CARRIED The masses that ride on the seats of a housing, for its vibrations.
%   rigid = gbd.calc.housingfea.carried(H, at, pair):
%   The masses of the table as gbd.calc.housingfea.housingFea takes them: on a shaft a mass moves
%   across the axis with the straight line through its two outer roller seats, along it with
%   its four-point bearing (or not at all); a mass on a ring seat moves with that seat.

rigid = struct('m', {}, 'g', {});
S = numel(at);
column = zeros(1, numel(H.seats));
column(at) = 1:S;
for e = H.masses
    own = find(strcmp({H.seats.part}, e.part));
    ring = own(strcmp({H.seats(own).role}, 'ring'));
    m = e.m / 1000;                                          % t
    if ~isempty(ring)
        for d = 1:3
            add(m, 6 * (column(ring(1)) - 1) + d, 1);
        end
        continue
    end
    two = pair(own(find(pair(own, 1), 1)), :);
    mid = [H.seats(two).z0] + [H.seats(two).B] / 2;
    s = (e.z - mid(1)) / diff(mid);
    for d = 1:2
        i = 6 * (column(two) - 1) + d;
        add(m, i, [1 - s, s]);
        add(e.Id * 1000, i, [-1 1] / diff(mid));             % kg m² = 1000 t mm²
    end
    qj = own(strcmp({H.seats(own).role}, 'qj'));
    if ~isempty(qj)
        add(m, 6 * (column(qj(1)) - 1) + 3, 1);
    end
end

    function add(m, i, g)
        if m > 0
            v = zeros(6 * S, 1);
            v(i) = g;
            rigid(end + 1) = struct('m', m, 'g', v);
        end
    end
end
