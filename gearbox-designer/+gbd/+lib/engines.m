function T = engines(which)
%ENGINES Engine library (data/engines.csv) as a table with string text.
%   T = gbd.lib.engines() gives every engine of the library. An empty number cell is NaN
%   (gbd.lib.applyEngine resets its parameter). source names the document of an entry's values
%   in Turkish, source_en in English (the English report shows it). turbine says how the engine
%   drives its gearbox: 'free' from a power turbine of its own, 'single' from its only shaft.
%   T_corner_C is the ambient temperature [°C] up to which the engine keeps its take-off power
%   at sea level, its first flat rating breakpoint when the source gives more than one; empty
%   when no source gives it.
%   T = gbd.lib.engines('benchmark') gives the engines the long tests run, those marked in the
%   column benchmark. The others go through one short test (LibraryEnginesTest). Which data of
%   its real gearbox an engine has is another question: gbd.lib.realGearbox.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'engines.csv');
T = gbd.lib.readLibrary(file, {'benchmark', 'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'T_lim_Nm', 'K_transient', ...
    'n_cruise_pct', 'm_dry_kg', 'T_corner_C'});
if nargin > 0
    if ~strcmp(which, 'benchmark')
        error('gbd:lib:unknown', 'Unknown list of engines: %s.', which);
    end
    T = T(T.benchmark == 1, :);
end
end
