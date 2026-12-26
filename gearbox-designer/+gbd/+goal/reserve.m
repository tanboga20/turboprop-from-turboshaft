function varargout = reserve(what, varargin)
%RESERVE How many times the torque of a design can grow until a criterion of its gears fails.
%   k = gbd.goal.reserve('bearing', F_gear, F_c, C, C0, n, in)
%   [k, first] = gbd.goal.reserve('design', res)
%
%   The first form is the reserve of roller planet bearings, for arrays: the factor k of the
%   gear load F_gear [N] at which the life over the duty in.mission falls to in.L10_req or
%   the static safety to in.s0_min, whichever comes first. The centrifugal load F_c [N] does
%   not grow with the torque. C and C0 [N] are the ratings and n [rpm] the speed of the
%   planet against the carrier, as in planet_bearing.
%   The second form takes a result res of gbd.run: k is the smallest reserve of its meshes
%   (rated and static safety factors against pitting and tooth root fracture) and of its
%   roller planet bearings, first the criterion that ends it, a struct with part (the key of
%   gbd.arch.parts), quantity ('S_H', 'S_F1', 'S_F2', their static ones with ',st',
%   'L_10,mis', 's_0' or 'L_nm', the life with tilt, clearance and oil:
%   gbd.arch.stage.rollerLife), and k. The root stress grows with the torque, the flank stress
%   with its square root. The shafts and main bearings are left out: another diameter or
%   bearing raises them without another set of gears. Plain planet bearings are left out
%   too. k is Inf, first [] without a mesh.

switch what
    case 'bearing'
        varargout{1} = bearing(varargin{:});
    case 'design'
        [varargout{1:2}] = design(varargin{:});
    otherwise
        error('gbd:goal:reserve', 'reserve: unknown word ''%s''.', what);
end
end

function [k, which] = bearing(F, F_c, C, C0, n, in)
% The factor at which the static safety, C0/hypot(k K_tr F, k_os^2 F_c), or the life ends.
s2 = (C0 / in.s0_min).^2 - (in.overspeed^2 * F_c).^2;
ks = sqrt(max(s2, 0)) ./ (in.K_over * F);
% life: with y = k^2 the sum t_j (y (tau_j F/C)^2 + (F_c/C)^2)^(5/3) = 1e6/(60 n L10_req);
% its left side rises and is convex in y, so Newton's method from above goes down to the root
t = in.mission(:, 1);
a = cell(1, numel(t));
top = 0;
for j = 1:numel(t)
    a{j} = (F * in.mission(j, 2) ./ C).^2;
    top = top + t(j) * a{j}.^(5/3);
end
c = (F_c ./ C).^2;
goal = 1e6 ./ (60 * n * gbd.arch.stage.leastL10(in));
y = (goal ./ top).^(3/5);                   % the root without the centrifugal load
[own, aim] = deal(c + zeros(size(y)), goal + zeros(size(y)));
a = cellfun(@(q) q + zeros(size(y)), a, 'UniformOutput', false);
open = find(y > 0);                         % those whose root is not found yet
for pass = 1:50
    if isempty(open)
        break
    end
    [f, slope] = deal(-aim(open), 0);
    for j = 1:numel(t)
        w = y(open) .* a{j}(open) + own(open);
        x = w.^(2/3);
        f = f + t(j) * x .* w;
        slope = slope + t(j) * 5/3 * x .* a{j}(open);
    end
    step = min(f ./ slope, y(open));        % never below 0
    y(open) = y(open) - step;
    open = open(abs(step) > 1e-14 * y(open));
end
kl = sqrt(y);
kl(sum(t) * c.^(5/3) >= goal) = 0;          % the centrifugal load alone ends it
k = min(ks, kl);
which = 1 + (kl < ks);                      % 1 the static safety, 2 the life
end

function k = tilted(s, most)
% The factor at which the life of the planet bearing of stage s with tilt, clearance and oil
% falls to the one asked for; [] when that is not before the factor most. The carrier winds up
% with the torque, so the tilt grows with it.
k = [];
if isfield(s.in, 'roller') && margin(log(most)) < 0
    low = log(most) - 1;
    while margin(low) < 0 && low > -10
        low = low - 1;
    end
    k = exp(low);
    if margin(low) > 0
        k = exp(fzero(@margin, [low, log(most)], optimset('TolX', 1e-9)));
    end
end

    function m = margin(y)
        r = s.ref;
        r.brg.F_gear = exp(y) * s.ref.brg.F_gear;
        m = log(gbd.arch.stage.rollerLife(r, s, s.in).brg.L_nm / s.in.L10_req);
    end
end

function [k, first] = design(res)
P = gbd.arch.parts(res);
rows = cell(0, 3);
for m = P.meshes
    [r, s] = deal(m.ref.r, m.ref.rs);
    rows = [rows; {m.key, 'S_H', (r.S_H / m.SH_min)^2; m.key, 'S_F1', r.S_F1 / m.SF_min
        m.key, 'S_F2', r.S_F2 / m.SF_min; m.key, 'S_H,st', (s.S_H / m.SH_min)^2
        m.key, 'S_F1,st', s.S_F1 / m.SF_min; m.key, 'S_F2,st', s.S_F2 / m.SF_min}]; %#ok<AGROW>
end
for s = P.planetary
    if strcmp(s.bearing, 'plain')
        continue
    end
    b = s.ref.brg;
    [x, which] = bearing(b.F_gear, b.F_c, b.C, b.C0, s.ref.n_p_rel, s.in);
    names = {'s_0', 'L_10,mis'};
    rows(end + 1, :) = {s.key, names{which}, x}; %#ok<AGROW>
    x = tilted(s, x);
    if ~isempty(x)
        rows(end + 1, :) = {s.key, 'L_nm', x}; %#ok<AGROW>
    end
end
[k, first] = deal(Inf, []);
if ~isempty(rows)
    [k, j] = min([rows{:, 3}]);
    first = struct('part', rows{j, 1}, 'quantity', rows{j, 2}, 'k', k);
end
end
