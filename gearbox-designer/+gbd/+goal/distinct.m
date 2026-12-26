function [D, at] = distinct(D, d, limit)
%DISTINCT Adds a design to a list when it differs from those in it.
%   [D, at] = gbd.goal.distinct(D, d)
%   [D, at] = gbd.goal.distinct(D, d, limit)
%
%   D is a struct array of designs as gbd.goal.search gives them ([] for none) and d one
%   more. Two designs are the same when they have the same architecture, planet counts and
%   modules, stage ratios within 5 % of each other, and their measure of the goal and their
%   mass differ by no more than 1 %. d is then not added: its roles join those of the design
%   it equals. The lightest design (is_reference) equals only itself, as its mass is the one
%   every page names. A design heavier than limit [kg] does not stand for d either: d is the
%   best one within that mass, and the heavier one is not. at is the index of d, or of that
%   design.

if nargin < 3
    limit = Inf;
end
for at = 1:numel(D)
    if D(at).is_reference == d.is_reference && D(at).mass <= limit && same(D(at), d)
        D(at).roles = unique([D(at).roles, d.roles], 'stable');
        return
    end
end
if isempty(D)
    D = d;
else
    D(end + 1) = d;
end
at = numel(D);
end

function tf = same(a, b)
tf = strcmp(a.arch, b.arch);
if ~tf
    return
end
[Na, ia, ma] = facts(a);
[Nb, ib, mb] = facts(b);
near = @(x, y, tol) isequaln(x, y) || abs(x - y) <= tol * max(abs(x), abs(y));
tf = isequal(Na, Nb) && isequal(ma, mb) && all(abs(ia - ib) <= 0.05 * ib) && near(a.value, b.value, 0.01) ...
    && near(a.mass, b.mass, 0.01);
end

function [N, i, m] = facts(d)
% The planet counts, stage ratios and modules of a design.
P = gbd.arch.parts(struct('ok', true, 'arch', d.arch, 'R', struct('best', d.L, 'in', d.in)));
N = [P.planetary.N];
m = [P.meshes.mn];
i = [P.meshes.z2] ./ [P.meshes.z1];
end
