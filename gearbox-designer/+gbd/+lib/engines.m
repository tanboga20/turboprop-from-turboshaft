function T = engines()
%ENGINES Engine library (data/engines.csv) as a table with string text; empty number cell = NaN.
%   source names the document of an entry's values in Turkish, source_en in English (the
%   English report shows it). T_corner_C [°C] is the ambient temperature up to which the
%   take-off power is flat rated, from the type certificate; empty where no document gives
%   it (gbd.phys.flatRating then takes 15 °C, ISA sea level).
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'engines.csv');
T = gbd.lib.readLibrary(file, {'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'T_lim_Nm', ...
    'K_transient', 'n_cruise_pct', 'm_dry_kg', 'T_corner_C'});
end
