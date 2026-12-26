function T = linerHeat(x)
%LINERHEAT The temperatures the liners of the housing are chosen for, where a design is a hot one.
%   T = gbd.size.linerHeat(running) for the answer of gbd.size.running has a row for each bearing in the
%   housing:
%     1, 2   bore and outside diameter of the bearing [mm], by which its liner finds the row
%     3, 4   the highest temperature of the housing at its seat, with the middle and with the worst
%            coefficients [°C], liner_T_hot of data/cad/geometry.csv at least
%     5, 6   housing and outer ring in the moment of a cold start in which the liner loads the housing
%            most, with the middle coefficients [°C]
%     7, 8   the same with the worst ones
%   The temperatures go in steps of STEP, up for a seat and a ring and down for a housing in a cold
%   start, so that a small change of the design leaves its drawings as they are. T is [] for a design
%   that is nowhere hotter than liner_T_hot: its liners are chosen for that.
%   T = gbd.size.linerHeat(res) is the one a result holds (res.R.sized.liner_T of
%   gbd.size.withRunning), [] without one.
%   gbd.cad.plan.linerMetal hands it to gbd.cad.plan.linerSize.

STEP = 5;
T = [];
if isstruct(x) && isfield(x, 'R')
    if isfield(x.R, 'sized') && isfield(x.R.sized, 'liner_T')
        T = x.R.sized.liner_T;
    end
    return
end
if isempty(x)
    return
end
house = vertcat(x.house);
its = ~any(isnan(house), 2);
[start, size_] = deal(vertcat(x.start), vertcat(x.size));
least = gbd.cad.rule('liner_T_hot');
up = @(y) STEP * ceil(y / STEP - 1e-9);
T = [size_, max(up(house), least), -up(-start(:, 1)), up(start(:, 2)), -up(-start(:, 3)), up(start(:, 4))];
T = unique(T(its, :), 'rows');
if isempty(T) || max(T(:, 4)) <= least
    T = [];
end
end
