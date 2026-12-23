function [s, why] = variant(t, T, n, in, v, n_lo)
%VARIANT One stage at a given module, face width and face load factor.
%   s = gbd.arch.stage.variant(t, T, n, in, v)
%   s = gbd.arch.stage.variant(t, T, n, in, v, n_lo)
%   [s, why] = gbd.arch.stage.variant(...)
%
%   t is the tooth set of the stage: of a planetary one a struct with zs, zp, zr, N and gap
%   (gbd.arch.stage.planetarySets), of a parallel one a struct with z1, z2, tooth ('helical'
%   or 'spur') and, where a gear has two mates, contacts (gbd.arch.stage.parallelSize; [1 1]
%   without it). T [N·m] and n [rpm] are the torque and speed of its pinion or sun, in the
%   legacy-form inputs, v the variant (mn, psi, KHb: gbd.arch.stage.only) and n_lo the
%   lowest speed of the sun, n by default (gbd.arch.stage.planetarySize).
%   s is what the search keeps of a stage that takes this module and width (the output of
%   legacy size_stage1 or planet_stage, of gbd.arch.stage.plainPlanetarySize with plain
%   planet bearings), [] when the stage fails a criterion with them; why then says which
%   (gbd.arch.stage.parallelSize, planetarySize).

in = gbd.arch.stage.only(in, v);
if isfield(t, 'zs')
    if nargin < 6
        n_lo = n;
    end
    size1 = @() gbd.arch.stage.planetarySize(t, T, n, in, n_lo);
else
    contacts = [1 1];
    if isfield(t, 'contacts')
        contacts = t.contacts;
    end
    size1 = @() gbd.arch.stage.parallelSize(t.z1, t.z2, T, n, in, t.tooth, NaN, contacts);
end
if nargout > 1
    [s, why] = size1();
else
    s = size1();
end
end
