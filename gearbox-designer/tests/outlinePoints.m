function xy = outlinePoints(seg)
%OUTLINEPOINTS Points round a closed path of lines and arcs, on an arc one every 0.25 degrees.
%   Shared helper of the tests (not a test itself).

xy = zeros(0, 2);
for e = reshape(seg, 1, [])
    xy(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - e.c;
        t = atan2d(v(:, 2), v(:, 1));
        sense = 2 * e.ccw - 1;
        turn = mod(sense * diff(t), 360);
        turn = turn + 360 * (turn < 1e-9);
        t = t(1) + sense * (0.25:0.25:turn - 0.01).';
        xy = [xy; e.c + hypot(v(1, 1), v(1, 2)) * [cosd(t), sind(t)]]; %#ok<AGROW>
    end
end
end
