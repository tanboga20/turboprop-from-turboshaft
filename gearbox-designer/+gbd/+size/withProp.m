function k = withProp(L, in, d)
%WITHPROP Which of the sections of the propeller shaft the hub of the last carrier has room for.
%   k = gbd.size.withProp(L, in, d): L is a design in its sizing inputs in, d the sections [d_o d_i]
%   [mm] of gbd.size.propSections. k is the first row of d with which the hub that goes round the
%   shaft stays between the holes of the planet pins (gbd.cad.plan.hubsHold), 0 when no row does, and
%   1 when it does not with the shaft the strength asks for either, so that d changes nothing.

for k = 1:size(d, 1)
    if holds(L, in, d(k, :))
        return
    end
end
k = 1;
if ~isempty(d)
    if isfield(in, 'sized') && isfield(in.sized, 'prop')
        in.sized = rmfield(in.sized, 'prop');
    end
    p = gbd.arch.layout.propShaft(in);
    k = double(isempty(p) || ~holds(L, in, [p.sh.d_o, p.sh.d_i]));
end
end

function yes = holds(L, in, d)
[L.prop.sh.d_o, L.prop.sh.d_i] = deal(d(1), d(2));
yes = gbd.cad.plan.hubsHold(L, in);
end
