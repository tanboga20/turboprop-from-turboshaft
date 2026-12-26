function r = march(N, t, T0, update, tol)
%MARCH The temperatures of a thermal network over time.
%   r = gbd.therm.march(N, t, T0)
%   r = gbd.therm.march(N, t, T0, update)
%   r = gbd.therm.march(N, t, T0, update, tol)
%     t        the times [s], ascending, the first the start
%     T0       the temperature of every node at the start [°C], one for all or one for each
%     update   [] or a function N = update(N, t, T) that is asked before each step for the
%              network of that step, from the network of the step before, the time the step
%              ends at and the temperatures it starts from. The nodes keep their order. A field
%              most of N is the temperature no node gets above in the step, as a thermostat has it
%     tol      with it the steps choose their own length and only end at the times of t: each is
%              done once whole and once in two halves, as long as these two differ by less than
%              tol [K]. Twice the halves less the whole is the result, which is right to the
%              second order (Hairer, Wanner: Solving Ordinary Differential Equations II, IV.9)
%   r has the fields id, t (a column), T [°C] (a row per time, a column per node), N, the
%   network of the last step, and with tol steps, a cell with the network of the step to each time.
%   Each step is one of the backward Euler method, C (T_new - T_old)/dt = K T_new + Q, which
%   is stable for any length of step; a node without a heat capacity follows at once.
%   Error gbd:therm:time for times that do not ascend or a start of another size.

if nargin < 4
    update = [];
end
t = t(:);
n = numel(N.id);
if numel(t) < 1 || any(diff(t) <= 0) || ~any(numel(T0) == [1, n])
    error('gbd:therm:time', 'The times must ascend, with a starting temperature for all nodes or for each.');
end
T = zeros(numel(t), n);
T(1, :) = T0(:).';
steps = {};
if nargin < 5
    for k = 2:numel(t)
        [x, N] = step(N, t(k - 1), t(k), T(k - 1, :).', update);
        T(k, :) = x.';
    end
else
    [t, T, steps] = chosen(N, t, T(1, :).', update, tol);
    N = steps{end};
end
r = struct('id', {N.id}, 't', t, 'T', T, 'N', N, 'steps', {steps});
end

function [at, T, steps] = chosen(N, t, x, update, tol)
% The steps with their own length, the first of each stretch a second long at most. Before it the
% nodes without a heat capacity find their place: update takes what they do from the step before.
LEAST = 1e-3;                               % [s]
at = zeros(1000, 1);
T = zeros(1000, numel(x));
at(1) = t(1);
T(1, :) = x.';
steps = {N};
k = 1;
for stretch = 2:numel(t)
    h = min(1, t(stretch) - t(stretch - 1));
    for i = 1:5
        [new, N] = step(N, at(k), at(k) + LEAST, x, update);
        still = N.C == 0;
        x(still) = new(still);
    end
    while at(k) < t(stretch)
        left = t(stretch) - at(k);
        if h > 0.6 * left                   % the last two of about the same length
            h = left / (1 + (h < left));
        end
        to = at(k) + h;
        if h == left
            to = t(stretch);
        end
        whole = step(N, at(k), to, x, update);
        [half, M] = step(N, at(k), at(k) + h / 2, x, update);
        [half, M] = step(M, at(k) + h / 2, to, half, update);
        off = max(abs(half - whole));
        if off <= tol || h <= LEAST
            [at(k + 1), N] = deal(to, M);
            x = 2 * half - whole;
            if isfield(N, 'most')
                x = min(x, N.most);
            end
            T(k + 1, :) = x.';
            steps{k + 1, 1} = N;
            k = k + 1;
        end
        h = max(LEAST, h * min(4, max(0.2, 0.9 * sqrt(tol / off))));
    end
end
[at, T] = deal(at(1:k), T(1:k, :));
end

function [x, N] = step(N, from, to, x, update)
% One step of the backward Euler method.
if ~isempty(update)
    N = update(N, to, x);
end
free = isnan(N.T);
K = systemOf(N);
c = N.C(free) / (to - from);
A = -K(free, free);
A(1:numel(c) + 1:end) = A(1:numel(c) + 1:end) + c.';
new = N.T;
new(free) = A \ (c .* x(free) + N.Q(free) + K(free, ~free) * N.T(~free));
x = new;
if isfield(N, 'most')
    x = min(x, N.most);
end
end
