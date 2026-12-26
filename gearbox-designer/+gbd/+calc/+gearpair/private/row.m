function r = row(id, symbol, value, unit, method, source)
%ROW A result row of the gear pair calculator: its label gearpair_r_<id> and its method
%   gearpair_m_<method> from the dictionary (gbd.calc.row).
r = gbd.calc.row(id, say(['gearpair_r_' id]), symbol, value, unit, ...
    say(['gearpair_m_' method]), source);
end
