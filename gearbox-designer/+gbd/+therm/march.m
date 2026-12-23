function r = march(N, t, T0, update)
%MARCH The temperatures of a thermal network over time.
%   r = gbd.therm.march(N, t, T0)
%   r = gbd.therm.march(N, t, T0, update)
%     t        the times [s], ascending, the first the start
%     T0       the temperature of every node at the start [°C], one for all or one for each
%     update   [] or a function N = update(N, t, T) that is asked before each step for the
%              network of that step, from the network of the step before, the time the step
%              ends at and the temperatures it starts from. The nodes keep their order
%   r has the fields id, t (a column), T [°C] (a row per time, a column per node) and N, the
%   network of the last step.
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
for k = 2:numel(t)
    if ~isempty(update)
        N = update(N, t(k), T(k - 1, :).');
    end
    free = isnan(N.T);
    K = systemOf(N);
    x = N.T;
    c = N.C(free) / (t(k) - t(k - 1));
    A = spdiags(c, 0, nnz(free), nnz(free)) - K(free, free);
    x(free) = A \ (c .* T(k - 1, free).' + N.Q(free) + K(free, ~free) * N.T(~free));
    T(k, :) = x.';
end
r = struct('id', {N.id}, 't', t, 'T', T, 'N', N);
end
