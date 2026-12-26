function P = propose(in, quick)
%PROPOSE The blade the app calculates for an engine and an aircraft.
%   P = gbd.blade.propose(in) with
%     .points struct array, one per flight point: .id, .V [m/s], .h [m], .P [W] shaft power of
%             one propeller, .rpm, .w its weight in the choice (time share; 0: only checked),
%             .need thrust needed of one propeller [N] or NaN
%     .design id of the point the blade is designed for; '' lets the weights choose: every
%             point with weight and speed is tried, and the best mean efficiency wins
%     .takeoff id of the point that needs the most thrust at low speed
%     .D [m], .blades, .family 'naca16' or 'clarky', .material id of materials.csv,
%     .cl     lift coefficient of the sections at the design point; NaN: chosen here, a row
%             of values: chosen among them
%   P: .B the blade, .R the results of gbd.blade.atPower in the points, .eta their
%   efficiencies, .mean the weighted one, .design the point designed for, .cl, .clBy why cl is
%   what it is: 'given', 'narrow' (0.70, the narrowest blade tried), 'takeoff' (a narrower
%   blade loses too much thrust at take-off) or 'widest' (0.30, the widest blade tried),
%   .tried the values tried with the take-off thrust of each [cl N], .body from
%   gbd.blade.body at the first point.
%   P = gbd.blade.propose(in, true) leaves .body out.
%
%   Choice of cl: a high value gives a narrow, light blade with little drag in cruise, but at
%   take-off the same blade works at a larger angle and stalls. So blades for 0.70, 0.65 to
%   0.30 are tried, and the narrowest one is taken whose thrust at take-off is within 5 % of
%   the best of them: a rule of this app, and an assumption.

p = in.points;
for k = 1:numel(p)
    air(k) = gbd.blade.air(p(k).h);                 %#ok<AGROW>
end
ids = string({p.id});
if isempty(in.design)
    tries = find([p.w] > 0 & [p.V] > 0);
else
    tries = find(ids == string(in.design), 1);
end
P = [];
for t = tries
    Q = one(t);
    if isempty(P) || Q.mean > P.mean
        P = Q;
    end
end
if nargin < 2 || ~quick
    M = gbd.blade.data().materials;
    P.body = gbd.blade.body(P.B, M(M.id == string(in.material), :), p(1).rpm, P.R(1));
end

    function Q = one(t)
        s = find(ids == string(in.takeoff), 1);
        by = 'given';
        c = in.cl;
        tried = zeros(0, 2);
        if ~isscalar(c) || isnan(c)
            list = c;
            if isscalar(c), list = 0.70:-0.05:0.30; end
            made = cell(size(list));
            T = zeros(size(list));
            for i = 1:numel(list)
                made{i} = blade(t, list(i));
                S = at(made{i}, s);
                if S.found, T(i) = S.T; end
            end
            i = find(T >= 0.95 * max(T), 1);
            c = list(i);
            B = made{i};
            tried = [list(:), T(:)];
            by = 'takeoff';
            if i == 1, by = 'narrow'; elseif i == numel(list), by = 'widest'; end
        else
            B = blade(t, c);
        end
        for i = 1:numel(p)
            R(i) = at(B, i);                        %#ok<AGROW>
        end
        w = [p.w];
        e = [R.eta];
        on = w > 0 & [p.V] > 0;
        Q = struct('B', B, 'R', R, 'eta', e, 'mean', sum(w(on) .* e(on)) / max(sum(w(on)), eps), ...
            'design', char(ids(t)), 'cl', c, 'clBy', by, 'tried', {tried}, 'body', []);
        if ~any(on), Q.mean = e(t); end
    end

    function B = blade(t, c)
        B = gbd.blade.design(struct('P', p(t).P, 'rpm', p(t).rpm, 'D', in.D, 'blades', in.blades, ...
            'V', p(t).V, 'rho', air(t).rho, 'a', air(t).a, 'mu', air(t).mu, 'cl', c, ...
            'family', in.family));
    end

    function R = at(B, i)
        R = gbd.blade.atPower(B, struct('V', p(i).V, 'rpm', p(i).rpm, 'P', p(i).P, ...
            'rho', air(i).rho, 'a', air(i).a, 'mu', air(i).mu));
    end
end
