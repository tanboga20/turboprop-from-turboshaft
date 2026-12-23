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
%                 U(j) < U <= U(j+1) [m/s]: ISO 7902-3:1998, Table 1, as printed in the
%                 public preview of the edition,
%                 https://cdn.standards.iteh.ai/samples/14859/8a8dad062e394467bf309c38e72df190/ISO-7902-3-1998.pdf
%                 (PDF p. 9, read 2026-12-21). The foreword of the 2020 edition calls that
%                 edition a minor revision of it; of the table of the 2026 edition the app
%                 knows one cell, 7 µm for 24 < D <= 63 mm and 10 < U <= 30 m/s, the same.
%                 gbd.calc.plainbearing.filmLimit reads the table. It holds for a shaft
%                 of a roughness Rz below 4 µm, sliding surfaces with minor geometrical
%                 errors, careful assembly and adequate filtering of the oil (the same
%                 preview, 3.6, PDF p. 7)
%     rho         density of Eastman Turbo Oil 2380 at 15 °C [kg/m³] (its data sheet), of
%                 the Reynolds number compared with its critical value
%   and the inlet temperature both start from:
%     T_en_C      70 °C, an assumption of the app

L = struct( ...
    'p_lim_MPa', struct('cu_pb', 7, 'cu_sn', 7, 'al_sn', 7, 'al_zn', 7, 'sn_alloy', 5), ...
    'T_force_C', 100, 'T_conv_C', 90, ...
    'h_lim', struct('D', [24 63 160 400 1000 2500], 'U', [0 1 3 10 30 Inf], 'um', [
     3  4  5  7 10
     4  5  7  9 12
     6  7  9 11 14
     8  9 11 13 16
    10 12 14 16 18]), ...
    'rho', 974.9, 'T_en_C', 70);
end
