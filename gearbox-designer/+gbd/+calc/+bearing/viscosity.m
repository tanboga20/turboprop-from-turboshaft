function nu = viscosity(in)
%VISCOSITY The viscosity of the oil in a bearing at its operating temperature [mm²/s].
%   nu = gbd.calc.bearing.viscosity(in) for inputs of gbd.calc.bearing.spec: nuop_cSt where it is
%   given, else the Walther relation of nu40_cSt and nu100_cSt (ASTM D341) at Top_C. A load
%   spectrum may bring a temperature of its own for each step, its column T_C [°C]: nu is then
%   a column with a value per step. NaN where the two viscosities are no pair of an oil.

if isfield(in, 'nuop_cSt') && ~isempty(in.nuop_cSt)
    nu = in.nuop_cSt;
    return
end
T = in.Top_C;
if istable(in.load_spectrum) && ismember('T_C', in.load_spectrum.Properties.VariableNames)
    T = in.load_spectrum.T_C;
end
nu = gbd.calc.shared.walther(in.nu40_cSt, in.nu100_cSt, T);
end
