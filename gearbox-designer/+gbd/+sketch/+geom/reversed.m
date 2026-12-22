function P = reversed(P)
%REVERSED A path run the other way round (its pieces: gbd.sketch.geom.pieces).
P = flipud(P(:, [3 4 1 2 5 6 7 8 9]));
k = P(:, 7) > 0;
P(k, 8) = P(k, 8) + P(k, 9);
P(k, 9) = -P(k, 9);
end
