function g = gearBody(x)
%GEARBODY A gear as the thermal network sees it: its teeth and the body under them.
%   g = gbd.therm.gearBody(x), x a struct with
%     z, b, r, ra, rf     teeth, face width, pitch, tip and root radius [mm]; a ring gear has
%                         its root outside its tip
%     beta, alpha_n       helix and pressure angle [deg]
%     widths              rows [r1 r2 w] [mm]: the body between the radii r1 < r2 has the
%                         width w along the axis (private/widthsOf reads them from a profile)
%     k                   thermal conductivity [W/(m·K)]
%     count               number of alike gears taken as one
%   g holds, for all of them together,
%     A_flank    both flanks of all teeth [mm²]: 2 z b (h/cos alpha_n)/cos beta, h the tooth
%                height
%     A_side     both side faces of the body [mm²]
%     A_bore     the seat at the far edge of the body [mm²]: the bore, or the outside of a ring
%     R_teeth    from the pitch circle to the middle of the body [K/W]: half of the ring of
%                teeth is metal (tooth and space alike), then the body
%     R_bore     from the middle of the body to that seat [K/W]
%     V_body     volume of the body [mm³]
%     r_mid      the radius that halves the body [mm]
%   Two nodes per gear, its teeth and its body: Changenet, Ville and Velex, Gear Technology,
%   January/February 2016.

n = x.count;
w = sortrows(x.widths, 1);
V = pi * (w(:, 2).^2 - w(:, 1).^2) .* w(:, 3);
edge = [w(1, 1), w(end, 2)];                % the far edge from the teeth, and the near one
if x.rf < edge(2) - 1e-6                    % a ring: its body lies outside the teeth
    edge = fliplr(edge);
end
half = [0; cumsum(V)] / sum(V);
k = find(half(2:end) >= 0.5, 1);
r_mid = sqrt(w(k, 1)^2 + (0.5 - half(k)) * sum(V) / (pi * w(k, 3)));
g = struct('A_flank', n * 2 * x.z * x.b * abs(x.ra - x.rf) / cosd(x.alpha_n) / cosd(x.beta), ...
    'A_side', n * 2 * pi * (w(end, 2)^2 - w(1, 1)^2), 'A_bore', n * 2 * pi * edge(1) * x.b, ...
    'R_teeth', (gbd.therm.wall('cylinder', x.k / 2, x.r, x.rf, x.b) + through(w, r_mid, edge(2), x.k)) / n, ...
    'R_bore', through(w, r_mid, edge(1), x.k) / n, 'V_body', n * sum(V), 'r_mid', r_mid);
end

function R = through(w, r1, r2, k)
% The resistance between two radii, sum of ln(r2/r1)/(2 pi k w).
[r1, r2] = deal(min(r1, r2), max(r1, r2));
R = 0;
for j = 1:size(w, 1)
    [a, b] = deal(max(r1, w(j, 1)), min(r2, w(j, 2)));
    if b > a
        R = R + gbd.therm.wall('cylinder', k, a, b, w(j, 3));
    end
end
end
