function in = shown(in, k, t, T, n, n_lo)
%SHOWN The inputs with which the trace describes stage k of a chosen design.
%   in = gbd.arch.stage.shown(in, k, t, T, n)
%   in = gbd.arch.stage.shown(in, k, t, T, n, n_lo)
%
%   in are the inputs of the run. Those of the ordinary search are returned as they are. For
%   a chosen design (in.stage, gbd.arch.stage.only) the result holds the face width ratio
%   and the face load factor of stage k, the module list of the search again and one field
%   more, chosen, a struct with least, the smallest module of the list that passes with this
%   width and factor [mm]. The builders of the stage entries (gbd.arch.entries.parallelStage,
%   planetaryStage) then say that the module and the width come from the choice, and which
%   module would be the smallest. t, T, n and n_lo are the tooth set, torque and speed of
%   the stage as gbd.arch.stage.variant takes them.

if ~isfield(in, 'stage')
    return
end
v = in.stage(k);
one = gbd.arch.stage.only(in, k);
least = v.mn;
for m = in.modules(in.modules < v.mn)
    v.mn = m;
    if nargin < 6
        s = gbd.arch.stage.variant(t, T, n, in, v);
    else
        s = gbd.arch.stage.variant(t, T, n, in, v, n_lo);
    end
    if ~isempty(s)
        least = m;
        break
    end
end
one.modules = one.list;
one.chosen = struct('least', least);
in = one;
end
