classdef CadOilBoltTest < matlab.unittest.TestCase
    %CADOILBOLTTEST The metal round the oil drillings leaves the bolts of the housing joint alone.
    %   Washer, head and nut need their seat on the flange. Where the rib of a drilling would reach one, it is
    %   cut back, and the drilling keeps at least 2 mm of metal beside the cut. A bolt is turned with a socket
    %   at one end, while a spanner holds its other end: so one end of each bolt has room for the socket. The
    %   sizes come from the parts list of the plan and from data/cad/fasteners.csv, not from the layout of the oil.

    properties (TestParameter)
        place = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M2p', 'M4p', 'M4rp', 'pt6a_1971', 'M1s', 'M4s', 'pt6a_1971s', ...
            'kept_t56_a1', 'kept_ct7_9', 'kept_ct7_9_plain', 'kept_m601e', 'kept_m601e_seat', 'kept_m601e_thin', ...
            'kept_twd10b', 'kept_study_t700'}
    end

    methods (Test)
        function testNoMetalAtTheBolts(tc, place)
            [Y, P] = oilCase(tc, place);
            Q = gbd.cad.oil.addTo(P, Y, struct());
            housing = Q.parts(strcmp({Q.parts.kind}, 'housing'));
            [seats, sockets] = roomOf(Q, housing);
            bolts = size(seats, 1) / 2;
            tc.assertGreaterThan(bolts, 11);
            n = 0;
            shut = zeros(2 * bolts, 1);
            for p = housing
                cuts = p.features(startsWith({p.features.name}, 'BoltSeat_'));
                for r = p.features(startsWith({p.features.name}, 'OilRib_'))
                    X = pointsOf(r.args.from, r.args.to, r.args.d / 2);
                    n = n + 1;
                    shut = max(shut, depthIn(sockets, X));
                    reached = depthIn(seats, X) > 0.05;
                    for c = cuts                           % what is left of the rib
                        X = X(depthIn(barOf(c), X, true) == 0, :);
                    end
                    tc.verifyLessThan(max(depthIn(seats, X)), 0.05, sprintf('%s of %s at a washer, head or nut', r.name, p.id));
                    tc.verifyLessThan(max([0; depthIn(openEnded(seats, reached), X)]), 0.05, ...
                        sprintf('%s of %s hangs over a bolt', r.name, p.id));
                end
            end
            tc.verifyGreaterThan(n, 0);
            shut = reshape(shut, bolts, 2) > 0.05;         % a row for each bolt, its two ends
            tc.verifyEqual(find(all(shut, 2)).', zeros(1, 0), 'bolts without room for a socket at either end');
        end

        function testACutAtABoltKeepsTheOilIn(tc, place)
            % it takes metal of the ribs only, and 2 mm of it stay beside every hole
            [Y, P] = oilCase(tc, place);
            Q = gbd.cad.oil.addTo(P, Y, struct());
            for p = Q.parts(strcmp({Q.parts.kind}, 'housing'))
                H = Q.oil.holes(strcmp({Q.oil.holes.part}, p.id));
                bare = p;
                bare.features = p.features(~startsWith({p.features.name}, {'OilRib_', 'OilHole_', 'BoltSeat_'}));
                for c = p.features(startsWith({p.features.name}, 'BoltSeat_'))
                    a = c.args;
                    X = pointsOf(a.from + 0.05 * sign(a.to - a.from), a.to, a.d / 2);
                    tc.verifyFalse(any(partHolds(bare, X, 0)), sprintf('%s cuts into %s', c.name, p.id));
                    for h = H
                        X = pointsOf(h.from, h.to, h.d_mm / 2);
                        gap = Inf;
                        in = X(:, 3) > min(a.from(3), a.to(3)) & X(:, 3) < max(a.from(3), a.to(3));
                        if any(in)
                            gap = min(hypot(X(in, 1) - a.from(1), X(in, 2) - a.from(2))) - a.d / 2;
                        end
                        tc.verifyGreaterThan(gap, 2 - 0.02, sprintf('hole %d of %s beside %s', h.no, p.id, c.name));
                    end
                end
            end
        end
    end
end

function [seats, sockets] = roomOf(P, housing)
% Rows [x y z0 z1 R], first for the ends of all bolts at lower z, then for those at higher z: the washers
% with the heads and nuts on them, and the sockets that go over them.
root = fileparts(fileparts(mfilename('fullpath')));
T = readtable(fullfile(root, 'data', 'cad', 'fasteners.csv'), 'Delimiter', ';', 'TextType', 'string');
b = P.layout.hardware(find(strcmp({P.layout.hardware.id}, 'joint_bolt'), 1));
B = T(T.size == string(strtok(b.size)), :);
flange = arrayfun(@(p) p.features(strcmp({p.features.name}, 'Flange')).args, housing);
z = [min([flange.z0]), max([flange.z1])];
c = housing(1).features(strcmp({housing(1).features.name}, 'FlangeHoles')).args.circles(:, 1:2);
n = size(c, 1);
over = @(head, nut, R) [c, repmat([z(1) - head, z(1), R], n, 1); c, repmat([z(2), z(2) + nut, R], n, 1)];
seats = over(B.washer_h + B.k, B.washer_h + B.m, B.washer_d2 / 2);
sockets = over(B.washer_h + B.k + 25, B.washer_h + B.m + 25, 0.75 * B.s);
end

function row = barOf(c)
% The row [x y z0 z1 R] of a cut along z.
row = [c.args.from(1:2), sort([c.args.from(3), c.args.to(3)]), c.args.d / 2];
end

function mm = depthIn(rooms, X, each)
% How deep [mm] the points X reach into each of the upright cylinders; with each, how deep each
% point reaches into the one cylinder, its ends included.
if nargin > 2 && each
    in = X(:, 3) > rooms(3) - 0.05 & X(:, 3) < rooms(4) + 0.05;
    mm = in .* max(0, rooms(5) - hypot(X(:, 1) - rooms(1), X(:, 2) - rooms(2)));
    return
end
mm = zeros(size(rooms, 1), 1);
for i = 1:size(rooms, 1)
    s = rooms(i, :);
    in = X(:, 3) > s(3) + 0.05 & X(:, 3) < s(4) - 0.05;
    mm(i) = max([0; s(5) - hypot(X(in, 1) - s(1), X(in, 2) - s(2))]);
end
end

function rows = openEnded(seats, some)
% These seats with their way along the bolt, away from the flange.
rear = (1:size(seats, 1)).' <= size(seats, 1) / 2;
seats(rear, 3) = -Inf;
seats(~rear, 4) = Inf;
rows = seats(some, :);
end

function X = pointsOf(from, to, R)
% Points in a round bar with flat ends, about 1 mm apart along it.
L = norm(to - from);
u = (to - from) / L;
N = null(u);
[t, r, a] = ndgrid(linspace(0, L, max(3, ceil(L))), R * [0 0.25 0.5 0.75 0.9 1], (0:5:355) * pi / 180);
X = from + t(:) * u + (r(:) .* cos(a(:))) * N(:, 1).' + (r(:) .* sin(a(:))) * N(:, 2).';
end
