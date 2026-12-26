function t = timeGrid(t1, f)
%TIMEGRID Times that show the vibration after a start at 0 and an end at t1.
%   t = timeGrid(t1, f) is a row of times [s] from 0 to 25 periods of the frequency f [Hz]
%   after t1 [s]: 200 a period in the first 25 periods after 0 and after t1, where the
%   largest values lie, 200 at least up to t1 and 1000 over a longer rest.

T = 1 / f;
near = 0:T / 200:25 * T;
t = unique([linspace(0, t1, 201), near(near < t1), t1 + near]);
if t1 > 25 * T
    t = unique([t, linspace(25 * T, t1, 1000)]);
end
end
