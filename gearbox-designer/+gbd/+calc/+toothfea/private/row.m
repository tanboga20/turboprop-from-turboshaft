function r = row(id, symbol, value, unit, source)
%ROW A result row of the tooth root calculator: its label toothfea_r_<id> and its method
%   toothfea_m_<id> from the dictionary (gbd.calc.row).
r = gbd.calc.row(id, say(['toothfea_r_' id]), symbol, value, unit, say(['toothfea_m_' id]), source);
end
