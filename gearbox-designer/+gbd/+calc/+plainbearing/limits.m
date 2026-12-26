function L = limits()
%LIMITS The limits a plain journal bearing is checked against.
%   L = gbd.calc.plainbearing.limits() gives the numbers the plain bearing calculator
%   (gbd.calc.plainbearing.compute) and the plain planet bearing of a design
%   (gbd.arch.stage.plainPlanet) both take, so that the two cannot differ:
%     p_lim_MPa   mean pressure by bearing material [MPa], ISO 7902-3:2026, Table 3
%     T_force_C   outlet temperature with force feed, oil volume up to 5 times the flow
%                 per minute [°C], ISO 7902-3:2026, Table 4
%     T_conv_C    bearing temperature with lubrication without pressure [°C], the same table
%     h_lim       minimum film thickness, struct with um [µm], a row per diameter range
%                 D(i) < D <= D(i+1) [mm] and a column per sliding speed range
%                 U(j) < U <= U(j+1) [m/s]. The ranges are those of ISO 7902-3:2026,
%                 Table 2, up to a diameter of 1000 mm; a gearbox has no larger journal.
%                 The values come from a formula of the app fitted to that table,
%                     h_lim = 2.6 + 1.8 i + 0.7 j + 0.3 j^2, to whole µm,
%                 i = 0, 1, ... the diameter range and j = 0, 1, ... the speed range.
%                 Before the rounding it lies at most 0.4 µm beside the table, after it it
%                 gives the same whole µm in every range (compared 2026-12-23).
%                 gbd.calc.plainbearing.filmLimit reads it. It holds for a shaft of a
%                 roughness Rz below 4 µm, sliding surfaces with minor geometrical errors,
%                 careful assembly and adequate filtering of the oil (the same standard)
%     rho         density of Eastman Turbo Oil 2380 at 15 °C [kg/m³] (its data sheet), of
%                 the Reynolds number compared with its critical value
%   and the inlet temperature both start from:
%     T_en_C      70 °C, an assumption of the app

D = [24 63 160 400 1000];
U = [0 1 3 10 30 Inf];
[j, i] = meshgrid(0:numel(U) - 2, 0:numel(D) - 2);
L = struct( ...
    'p_lim_MPa', struct('cu_pb', 7, 'cu_sn', 7, 'al_sn', 7, 'al_zn', 7, 'sn_alloy', 5), ...
    'T_force_C', 100, 'T_conv_C', 90, ...
    'h_lim', struct('D', D, 'U', U, 'um', round(2.6 + 1.8 * i + 0.7 * j + 0.3 * j.^2)), ...
    'rho', 974.9, 'T_en_C', 70);
end
