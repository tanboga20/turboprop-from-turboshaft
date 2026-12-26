function L = withSteel(L, in)
%WITHSTEEL The loads and requirements of a bearing with the factor of its steel.
%   L = gbd.calc.bearing.withSteel(L, in) puts a_steel into L (gbd.calc.bearing.life) from the
%   inputs shaft_brg_steel, brg_steel_a and brg_type of the bearing page (gbd.calc.bearing.steel).

if isfield(in, 'shaft_brg_steel') && ~isempty(in.shaft_brg_steel)
    L.a_steel = gbd.calc.bearing.steel(in.shaft_brg_steel, char(in.brg_type), in.brg_steel_a).a;
end
end
