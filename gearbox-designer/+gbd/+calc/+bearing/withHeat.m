function L = withHeat(L, in)
%WITHHEAT The loads and requirements of a bearing with what its heat leaves of the rating.
%   L = gbd.calc.bearing.withHeat(L, in) puts ft into L (gbd.calc.bearing.life), from the steel of the
%   inputs in and the temperature of each step (gbd.calc.bearing.heatFactor): the column T_C of the
%   load spectrum, else Top_C for all. A bearing whose steel for the life is M50 (shaft_brg_steel 'vimvar',
%   gbd.calc.bearing.steel) is of that steel here too.

if ~isfield(in, 'steel') || isempty(in.steel)
    return
end
T = in.Top_C;
if istable(in.load_spectrum) && ismember('T_C', in.load_spectrum.Properties.VariableNames)
    T = in.load_spectrum.T_C;
end
if ~isempty(T) && ~any(isnan(T))
    steel = char(in.steel);
    if isfield(in, 'shaft_brg_steel') && strcmp(char(in.shaft_brg_steel), 'vimvar')
        steel = 'M50';
    end
    L.ft = gbd.calc.bearing.heatFactor(T, steel);
end
end
