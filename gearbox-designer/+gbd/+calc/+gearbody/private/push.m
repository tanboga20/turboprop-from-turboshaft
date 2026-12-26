function F = push(m, e, order)
%PUSH The force of the teeth on the mode m, with a modal mass of 1 kg [N/sqrt(kg)].
%   The words are in gbd.calc.gearbody.response.

F = e.F;
if e.N > 1
    if mod(order, e.N) == 0
        F = F * e.N;
    else
        F = F * e.rest * e.N / (e.N - 1);
    end
end
p = m.push(1, :) + e.off * m.push(2, :);
F = F * hypot(abs(p(1)) * e.tan_a + abs(p(3)) * e.tan_b, p(2));      % around the gear a quarter wave apart
end
