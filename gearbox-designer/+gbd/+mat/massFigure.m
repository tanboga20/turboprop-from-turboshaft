function m = massFigure(part, id, S, base)
%MASSFIGURE How heavy a part gets with a material, estimated before the search.
%   m = gbd.mat.massFigure(part, id, S) for a component of the inputs of materials
%   (gbd.mat.inputs) and a grade with the values it needs (gbd.mat.missing). Only the
%   ratio between two grades of the same part has a meaning:
%     gear, pin, race   the density alone: the class of the teeth, the life of the rollers and the
%                       bending of the pin do not depend on the grade in this app
%     ring              the face width the class of the teeth asks for with the same teeth: the root
%                       stress falls with the width, the contact stress with its root
%     shaft             the mass of the propeller shaft with its flange and its three bearings,
%                       sized as the layout does (size_shaft): a weaker shaft gets thicker,
%                       and so do its bearings [kg]. inf when no shaft up to shaft_d_max is strong enough
%     carrier           density times the thickness its plates need (gbd.mat.plateFactor)
%     housing           a wall that bends as little as one of A357 and is as strong: density
%                       times the larger of (E0/E)^(1/3) and (Rp0/Rp)^(1/2) (gbd.mat.plate)
%   A steel has the density of the mass model (7.85e-6 kg/mm³; see gbd.mat.put).

G = gbd.mat.data('grades');
steel = @(x) G.family(G.id == string(x)) == "steel";
m = 7.85e-6;
if ~steel(id)
    m = gbd.mat.value(id, 'rho', 20);
end
switch part
    case 'ring'
        [H0, F0] = gbd.mat.gearClass('9310', 'MQ');
        [H, F] = gbd.mat.gearClass(id, 'MQ');
        m = m * max((H0 / H)^2, F0 / F);
    case 'carrier'
        m = m * gbd.mat.plateFactor(id);
    case 'housing'
        [E0, R0] = gbd.mat.plate('A357');
        [E, R] = gbd.mat.plate(id);
        m = m * max((E0 / E)^(1 / 3), sqrt(R0 / R));
    case 'shaft'
        m = shaft(id, S, base, m);
end
end

function m = shaft(id, S, base, rho)
% The mass of the propeller shaft with its bearings [kg].
if isempty(base)
    base = rgb_inputs();
end
names = fieldnames(S);
S = rmfield(S, names(startsWith(names, 'mat_')));
in = gbd.arch.baseInputs(S, gbd.mat.put(base, struct('shaft', id)));
[M_alt, M_lim] = gbd.arch.layout.propMoments(in);
sh = size_shaft(in.T_prop, M_alt, in.thrust, in.K_over * in.T_prop, M_lim, in.thrust, in.shaft_d0_prop, in);
m = inf;
if ~isempty(sh)
    m = gbd.arch.layout.propShaftMass(sh, in) * rho / in.rho_steel + 2 * rgb_mass('bearing', in, sh.d_o, 1) ...
        + rgb_mass('bearing', in, sh.d_o, 1.2);
end
end
