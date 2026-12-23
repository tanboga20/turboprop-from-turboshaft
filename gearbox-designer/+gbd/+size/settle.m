function res = settle(res)
%SETTLE A design whose shafts, bearings and oil agree with its temperatures.
%   res = gbd.size.settle(res) for a gbd.run result: first gbd.size.withRunning, which gives each
%   bearing its clearance class and its temperature at each step of the mission. Both shorten the
%   life of a bearing. Where no bearing of the catalogue for the bore lasts any more
%   (gbd.calc.bearing.choose), the shaft needs at least the next bore at which one does. The design is
%   then run again with these least diameters (gbd.run, 'LeastBore') and its temperatures are
%   calculated again, ROUNDS times at most. The step 'layout.sizes' of its trace names the cause and
%   the life before. A planet bearing is part of its gear: where one does not last, the teeth are
%   chosen again for its temperatures and its clearance (gbd.size.hotPlanets). res.R.sized.planets
%   then has per stage that failed its name {tr, en}, the teeth before and after (from and to: z of
%   sun, planet and ring, m and b [mm]) and life, before, after and asked for [h].
%   A place no bore cures keeps its bearing, and the check of the design says so. res comes back
%   with its inputs, their sources and its goal as they were. A result without a design comes back
%   as it is. An accessory gearbox in res (res.agb) is left out where a shaft changed: it has to be
%   calculated for the new design. The check of a design (gbd.audit.run) never changes a shaft: it takes the design as
%   it is shown.

ROUNDS = 3;
res = gbd.size.withRunning(res);
if ~isfield(res, 'R') || isempty(gbd.arch.parts(res).arch)
    return
end
least = struct('arch', res.arch);
first = [];                                 % the planet bearings before the first change
for round = 1:ROUNDS
    planets = planetLives(res);
    if isempty(first)
        first = planets;
    end
    next = planetNeeds(res, leastBores(res, least), planets);
    if isequal(next, least)
        break
    end
    least = next;
    choice = {};
    if ~isempty(res.choice)
        choice = {'Choice', res.choice};
    end
    r = gbd.run(res.params, choice{:}, 'LeastBore', least, 'Known', res.candidates);
    if ~r.ok || ~strcmp(r.arch, res.arch)
        break
    end
    for f = intersect({'sources', 'revision', 'goal', 'stale', 'mode'}, fieldnames(res))'
        r.(f{1}) = res.(f{1});
    end
    res = gbd.size.withRunning(r);
end
if isfield(least, 'planets') && ~isempty(first)
    res.R.sized.planets = whatChanged(first, planetLives(res));
end
end

function P = planetLives(res)
% Per planetary stage with roller bearings its name {tr, en}, its teeth [zs zp zr m b] and life, that of
% its planet bearing while running and the one asked for [h].
P = struct('name', {}, 'teeth', {}, 'life', {});
for s = gbd.calc.planetary.designSets(res)
    in = gbd.calc.defaults(gbd.calc.planetary.spec());
    for f = fieldnames(s.values)'
        in.(f{1}) = s.values.(f{1});
    end
    c = gbd.calc.planetary.compute(in).checks;
    c = c(strcmp({c.id}, 'Lnm'));
    if ~isempty(c) && ~isnan(c.value)
        P(end + 1) = struct('name', {strtok({s.label_tr, s.label_en}, ':')}, ...
            'teeth', [in.zs, in.zp, in.zr, in.m_mm, in.b_mm], 'life', [c.value, c.limit]); %#ok<AGROW>
    end
end
end

function least = planetNeeds(res, least, planets)
% least with the clearance and the temperatures of the planet bearings, where one does not last.
L = vertcat(planets.life);
if isempty(L) || all(L(:, 1) >= L(:, 2)) || ~isfield(res.R.sized, 'running') || isempty(res.R.sized.running)
    return
end
r = res.R.sized.running;
r = r(cellfun(@isempty, {r.class}));
A = gbd.arch.parts(res).planetary;
tight = 0;
for x = r(~[r.typed])
    tight = max(tight, gbd.size.planetPlay(A(strcmp({A.key}, x.key)).ref.brg.D_or, x.needed));
end
least.planets = struct('tight_K', ceil(10 * tight) / 10, 'T_C', ceil(max(vertcat(r.T), [], 1)));
end

function C = whatChanged(a, b)
% The stages a whose bearing did not last, with what they are now in b.
C = struct('name', {}, 'from', {}, 'to', {}, 'life', {});
for k = 1:min(numel(a), numel(b))
    if a(k).life(1) < a(k).life(2)
        C(end + 1) = struct('name', {a(k).name}, 'from', a(k).teeth, 'to', b(k).teeth, ...
            'life', [a(k).life(1), b(k).life(1), a(k).life(2)]); %#ok<AGROW>
    end
end
end

function least = leastBores(res, least)
% least with the bore [mm] each shaft needs whose bearings do not last while running, the longest
% life [h] at its own bore and the life asked for.
if ~isfield(res.R.sized, 'running') || isempty(res.R.sized.running)
    return
end
P = gbd.arch.parts(res);
B = gbd.calc.bearing.designSets(res);
in = res.R.in;
lim = gbd.size.limits();
for s = P.shafts
    for b = B(startsWith({P.bearings.key}, [s.key '_']))
        v = b.values;
        v.d_mm = s.d_o;
        [pick, cands] = gbd.calc.bearing.choose(v);
        if ~strcmp(pick.result, 'none')
            continue
        end
        life = max([cands.life, NaN]);
        for d = s.d_o + in.shaft_step:in.shaft_step:min(s.d_o + lim.more, in.shaft_d_max)
            v.d_mm = d;
            if ~strcmp(gbd.calc.bearing.choose(v).result, 'none')
                if ~isfield(least, s.key) || least.(s.key)(1) < d
                    least.(s.key) = [d, life, v.L10req_h];
                end
                break
            end
        end
    end
end
end
