function [r, sized] = candidate(arch, S, in, L, st)
%CANDIDATE A design of a search with its shafts sized for every condition, without a run.
%   [r, sized] = gbd.size.candidate(arch, S, in, L, st): arch is the architecture ('M0' to 'M4'),
%   S the parameter values, in its legacy-form inputs, L a design as the handle build of the
%   architecture gives it (gbd.arch.catalog) and st its stages (gbd.goal.asResult; [] by default,
%   those of the ordinary search). r is the design in the form of a run result
%   (gbd.goal.asResult), its shafts sized as gbd.run sizes those of the design it shows
%   (gbd.size.shafts, which describes sized): r.R.best.mass.total is the mass it then has.
%
%   The search builds a design with the least shafts for their strength. The deflection, the tilt in
%   the bearings, a catalogue bearing for the bore, the core of a spline and the torsion are judged
%   on the design this function gives: judged before, a design is refused for a shaft that the app
%   makes thicker. Sizing never makes a design lighter than the shafts of the search do, unless a
%   torsion mode asks for a softer shaft. With S.own_sizes = false (gbd.run, 'OwnSizes')
%   L stays as it is.

if nargin < 5
    st = [];
end
sized = struct('shafts', struct());
if ~isfield(S, 'own_sizes') || S.own_sizes
    [L, sized] = gbd.size.shafts(arch, S, in, L, again(arch, S, L));
    if ~isempty(fieldnames(sized.shafts))
        in.sized = sized.shafts;
    end
end
r = gbd.goal.asResult(S, arch, in, L, st);
end

function build = again(arch, S, L)
% The handle that builds the same teeth again from other legacy-form inputs.
cat = gbd.arch.catalog();
f = cat(strcmp({cat.code}, arch)).build;
made = struct();
if strcmp(arch, 'M2')
    t = struct('t1', L.t1, 't2', L.t2);
else
    t = L.t;
end
if isfield(L, 's')
    s = {L.s};
else
    s = {L.s1, L.s2};
end
if isfield(L, 'modules2')
    made.modules = L.modules2;
end
build = @(x) f(x, t, s, S.offset_min_mm, made);
end
