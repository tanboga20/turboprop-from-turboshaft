function rows = loadCases(in, n_c, share)
%LOADCASES How often the load of a planet's pin or of a coupling comes and goes over the life.
%   rows = gbd.calc.housingfea.loadCases(in, n_c, share): in the inputs of the run, n_c [rpm] the
%   speed of the part, share the swing of the load within one turn, over its mean value. Each row
%   is [n amplitude mean kind], the loads over the largest one at the rated torque.
%     kind 1   the flights: from nothing to the rated load and back. A flight lasts one hour
%              (assumption of the app: with the mission of the design, two minutes at full torque)
%     kind 2   the turns: in each part of the mission the load swings once a turn
%   The largest load is the mean one times 1 + share.

h = in.L10_req;
m = in.mission;
mean_ = m(:, 2) / (1 + share);
rows = [h, 0.5 * max(m(:, 2)), 0.5 * max(m(:, 2)), 1; ...
    60 * n_c * h * m(:, 1), share * mean_, mean_, 2 * ones(size(mean_))];
end
