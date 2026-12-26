function f = propRoom(code, S, in, built)
%PROPROOM Whether the carrier of a design has room for the propeller shaft its bearings need.
%   f = gbd.arch.select.propRoom(code, S, in, built) is a handle, [k, d] = f(L), for the designs L of
%   the architecture code in the run on the parameter values S with the sizing inputs in; built(in, L)
%   builds the teeth of L again with the shafts for the inputs in. d has the sections [d_o d_i] [mm] of
%   the propeller shaft that every design needs (gbd.size.propSections), found with the first design
%   asked for and then kept, and k is the row of d that the hub of the last carrier has room for
%   (gbd.size.withProp): 0 for a design whose propeller shaft would stay too thin for its bearings.
%   Such a design is lighter only because it does not hold. k is 1 where d has no row.

[known, d] = deal(false, zeros(0, 2));
f = @room;

    function [k, d_] = room(L)
        if ~known
            d = gbd.size.propSections(code, S, in, L, @(x) built(x, L));
            known = true;
        end
        [k, d_] = deal(gbd.size.withProp(L, in, d), d);
    end
end
