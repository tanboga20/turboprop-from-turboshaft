function p = warmPlanets(res, planets)
%WARMPLANETS What planet bearings that do not last while a design runs ask of a search.
%   p = gbd.size.warmPlanets(res) for a design with its running temperatures (gbd.size.withRunning) is
%   [] when all its planet bearings last or it has none, else the struct S.least_bore.planets that
%   gbd.size.hotPlanets reads: tight_K, how much warmer pin and rollers get than the planet [K], and
%   T_C, the temperature at each step of the mission [°C], of the worst planet bearing.
%   p = gbd.size.warmPlanets(res, planets) takes the lives of gbd.size.planetLives(res) as they are.

p = [];
if nargin < 2
    planets = gbd.size.planetLives(res);
end
L = vertcat(planets.life);
if isempty(L) || all(L(:, 1) >= L(:, 2)) || ~isfield(res.R, 'sized') || ~isfield(res.R.sized, 'running') ...
        || isempty(res.R.sized.running)
    return
end
r = res.R.sized.running;
r = r(cellfun(@isempty, {r.class}));
A = gbd.arch.parts(res).planetary;
tight = 0;
for x = r(~[r.typed])
    tight = max(tight, gbd.size.planetPlay(A(strcmp({A.key}, x.key)).ref.brg.D_or, x.needed));
end
p = struct('tight_K', ceil(10 * tight) / 10, 'T_C', ceil(max(vertcat(r.T), [], 1)));
end
