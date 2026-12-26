function d = propSections(arch, S, in, L, build)
%PROPSECTIONS The propeller shaft that every design of a coaxial arrangement needs, [d_o d_i] [mm].
%   d = gbd.size.propSections(arch, S, in, L, build): arch is the code of the architecture, S the
%   inputs of the run, in its sizing inputs, L any design of it and build(in) builds the teeth of L
%   again from sizing inputs.
%
%   No gear loads the propeller shaft of M1, M2 and M4: its loads, the places of its bearings and so
%   every condition on it (gbd.size.shafts) are the same in each design. A search would otherwise
%   take each design with the shaft its strength asks for, and learn only from the final sizing how
%   much heavier the bearings make it, and that the hub of a small carrier has no room for it.
%   d has the lightest section at which every condition on this shaft holds, and below it the
%   thinnest one. Where a carrier has no room for the hub on the lightest, it may have for the
%   thinnest (gbd.size.withProp). zeros(0, 2) for M0 and M3, whose propeller shaft carries a gear,
%   with S.own_sizes false and when no diameter is enough: then a design has the shaft its strength
%   asks for, and the full check says what does not hold.

d = zeros(0, 2);
if any(strcmp(arch, {'M1', 'M2', 'M4'})) && ~(isfield(S, 'own_sizes') && ~S.own_sizes)
    d = gbd.size.shafts(arch, S, in, L, build, 'prop');
end
end
