function mm = sumpGrowth(in)
%SUMPGROWTH How much wider the housing is than its gears ask for, so that the oil runs off [mm].
%   mm = gbd.arch.layout.sumpGrowth(in) for the sizing inputs in: 0 unless the settled design asked for
%   it (gbd.cad.oil.sumpRoom, the option 'LeastBore' of gbd.run).

mm = 0;
if isfield(in, 'sump_mm')
    mm = in.sump_mm;
end
end
