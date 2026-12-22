function hit = boxHit(P, Q)
%BOXHIT Which boxes overlap: hit(i, j) for the rows [x0 y0 x1 y1] i of P and j of Q.
%   Boxes that only touch, or overlap by less than 0.05 mm, do not.
E = 0.05;
hit = P(:, 1) < Q(:, 3).' - E & P(:, 3) > Q(:, 1).' + E & P(:, 2) < Q(:, 4).' - E & P(:, 4) > Q(:, 2).' + E;
end
