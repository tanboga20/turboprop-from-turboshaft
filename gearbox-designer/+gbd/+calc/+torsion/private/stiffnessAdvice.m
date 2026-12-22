function a = stiffnessAdvice(m, shafts, passes)
%STIFFNESSADVICE The one shaft whose stiffness, least changed, moves every mode clear.
%   a = stiffnessAdvice(m, shafts, passes) tries, for each link of the list shafts, 0.2 to 5
%   times its stiffness in the model m, in steps of 5 %; passes(f) says whether the natural
%   frequencies f [Hz] keep their distance. a has the fields link ([] when no single shaft
%   does it), k its new stiffness [N·m/rad], rounded to three digits away from the present
%   one, and factor, the new over the present stiffness.
%   Assumption of the app: beyond 5 times the stiffness (a shaft one and a half times as
%   thick) another layout is the better way.

steps = 1.05.^(1:33);
a = struct('link', [], 'k', NaN, 'factor', NaN);
best = Inf;
for q = reshape(shafts, 1, [])
    for way = [1 -1]
        for s = steps
            if s >= best
                break
            end
            k = away(m.k(q) * s^way, way);
            if passes(frequencies(m, q, k))
                best = s;
                a = struct('link', q, 'k', k, 'factor', k / m.k(q));
                break
            end
        end
    end
end
end

function f = frequencies(m, q, k)
% The natural frequencies with link q at the stiffness k.
m.k(q) = k;
m.K = m.A' * (m.k .* m.A);
f = gbd.calc.torsion.modes(m).f;
end

function x = away(x, way)
% x to three significant digits, up for a stiffer shaft and down for a softer one.
unit = 10^(floor(log10(x)) - 2);
if way > 0
    x = ceil(x / unit) * unit;
else
    x = floor(x / unit) * unit;
end
end
