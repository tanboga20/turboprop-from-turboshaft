function pick = take(L, req)
%TAKE The bearing to take for a duty.
%   pick = gbd.calc.bearing.take(L, req) is the pick of
%   gbd.calc.bearing.select(L, req, T(T.d == req.d, :), F) over the catalogue T, without the judgement
%   of the other bearings. The sizing of a design asks for hundreds of them, and the life of a
%   roller with its tilt takes long: the bearings are judged in the order of the choice until the
%   first one holds, and those too large, too fast or loaded along the shaft are left out before.

if ~isfield(req, 'DNmax')
    req.DNmax = Inf;
end
F = gbd.calc.bearing.factors();
S = ofBore(char(req.type), req.d);
state = cell(1, numel(S));
for j = 1:numel(S)
    state{j} = speedOf(S(j), L, req);
end
L.enough = L.L10req;
c = firstOf(S(strcmp(state, 'standard')), 'pass', L, req, F, false);
if ~isempty(c)
    pick = pickOf(c, 1);
    return
end
if strcmp(req.type, 'cyl_roller') ...
        && gbd.calc.bearing.axial(req.type, struct('C0', Inf, 'd', req.d, 'D', NaN), L).ok
    A = gbd.calc.bearing.aero();
    A = table2struct(A(A.d == req.d, :));
    A = A(arrayfun(@(t) strcmp(speedOf(t, L, req), 'order'), A));
    M = L;
    M.enough = Inf;                         % the rank needs the basic life alone
    x = judged(A, M, req, F, true);
    key = zeros(numel(A), 3);
    for j = 1:numel(A)
        x(j).order = true;
        key(j, :) = rankOf(x(j), L, A(j));
    end
    [~, i] = sortrows(key);
    c = firstOf(A(i), 'order', L, req, F, true);
    if ~isempty(c)
        pick = pickOf(c, 2);
        return
    end
end
c = firstOf(S(strcmp(state, 'order')), 'order', L, req, F, false);
if ~isempty(c)
    pick = pickOf(c, 3);
else
    pick = pickOf([], 4);
end
end

function c = firstOf(S, what, L, req, F, aircraft)
% The first of the bearings S that meets every criterion; [] without one.
for j = 1:numel(S)
    c = judged(S(j), L, req, F, aircraft);
    if c.(what)
        return
    end
end
c = [];
end

function state = speedOf(t, L, req)
% The state of the speed of the bearing t (gbd.calc.bearing.speed), or '' for a bearing too large
% or not for the direction of the load.
state = '';
if (~isempty(req.Dmax) && t.D / req.Dmax > 1) || (~isempty(req.Bmax) && t.B / req.Bmax > 1) ...
        || ~gbd.calc.bearing.axial(req.type, t, L).ok
    return
end
state = gbd.calc.bearing.speed(req.type, t.d, L.n * L.kos, t.n_lim, req.DNmax).state;
end

function S = ofBore(type, d)
% The bearings of a type with the bore d, the lightest first. The catalogue does not change
% while the app is open.
persistent known
if isempty(known)
    known = containers.Map();
end
key = sprintf('%s|%.15g', type, d);
if ~isKey(known, key)
    T = gbd.calc.bearing.catalog();
    S = table2struct(T(T.type == string(type) & T.d == d, :));
    [~, i] = sort([S.mass]);
    known(key) = S(i);
end
S = known(key);
end
