function r = rho(in, kind)
%RHO The density the mass model takes for a kind of part [kg/mm³].
%   r = gbd.mat.rho(in, kind): in the inputs of a run (gbd.arch.baseInputs), kind of
%   gbd.cad.newPart ('carrier', 'shaft', 'housing', ...). A steel has in.rho_steel and the housing
%   in.rho_al; a shaft or a carrier of another metal its own (in.shaft_rho, in.carrier_rho,
%   gbd.mat.put).

r = in.rho_steel;
if strcmp(kind, 'housing')
    r = in.rho_al;
elseif isfield(in, [kind '_rho'])
    r = in.([kind '_rho']);
end
end
