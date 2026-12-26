function [L, table, bend] = span(od, bore, open, rho, f_need)
%SPAN How long an oil tube may run without a support [mm].
%   [L, table, bend] = gbd.cad.oil.span(od, bore, open, rho, f_need): od and bore the outer
%   and the inner diameter of the tube [mm], open true for a tube that stands free at one end, as
%   one that carries a jet, rho the density of the oil in it [kg/m³], f_need the frequency
%   its lowest natural frequency has to stay above [Hz]. L is the smaller of two limits:
%     table   the support distance for steel tubes of MIL-H-5440, as table 4-12 of
%             TM 1-1500-204-23-2 gives it (data/cad/oil_supports.csv). A diameter between two rows
%             takes the row below, one outside the table the row at its end
%     bend    the length at which the lowest natural frequency of the tube with its oil is f_need:
%             f = k²/(2 pi L²) sqrt(E I/m), k² = 3.516 for the open end, pi² for two ends that
%             are held but free to tilt, the softer of the two ways to hold them

persistent T
if isempty(T)
    root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'oil_supports.csv'), {'od_mm', 'support_mm'});
end
table = T.support_mm(max([1; find(T.od_mm <= od + 1e-9, 1, 'last')]));
g = gbd.cad.grade('321');
EI = g.E_MPa * pi / 64 * (od^4 - bore^4) * 1e-6;           % N m²
m = pi / 4 * (gbd.cad.material('stainless').rho * 1e9 * (od^2 - bore^2) + rho * bore^2) * 1e-6;      % kg/m
k2 = pi^2;
if open
    k2 = 3.516;
end
bend = sqrt(k2 / (2 * pi * f_need) * sqrt(EI / m)) * 1e3;
L = min(table, bend);
end
