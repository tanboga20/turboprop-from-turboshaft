function s = seatOf(d, now, hold, accuracy)
%SEATOF The seat of an inner ring that stays tight on its shaft when the bearing is hot.
%   s = gbd.size.seatOf(d, now, hold, accuracy) for a bore d [mm] on a seat of the tolerance
%   class now, from which the worst corner leaves the interference hold [µm], negative where
%   the ring gets loose. accuracy is the accuracy class of the bearing. s has the fields
%     class   the first class from now on in LADDER that leaves an interference, or now when
%             none does
%     hold    what it leaves [µm]
%     most    its largest interference at 20 °C [µm]
%     limit   the largest one allowed [µm]
%   A step in the class adds to hold what it adds to the least interference at 20 °C.
%   LADDER: the classes of the makers' tables for rotating inner rings (data/bearing_seats.csv).
%   MOST: JTEKT, Bearing knowledge, 9-3 (opened 2026-12-23): the interference stays below 1/1000
%   of the shaft diameter, so that the ring is not stretched too much.

LADDER = {'js5', 'k5', 'm5', 'm6', 'n6', 'p6', 'r6'};
MOST = 1e-3;
I = gbd.calc.fits.interference(d, 'bore', now, accuracy);
s = struct('class', now, 'hold', hold, 'most', I(2), 'limit', 1000 * MOST * d);
if isnan(hold) || hold > 0
    return
end
for c = LADDER(find([strcmp(LADDER, now), true], 1) + 1:end)
    next = gbd.calc.fits.interference(d, 'bore', c{1}, accuracy);
    if next(2) > s.limit
        return
    end
    if hold + next(1) - I(1) > 0
        [s.class, s.hold, s.most] = deal(c{1}, hold + next(1) - I(1), next(2));
        return
    end
end
end
