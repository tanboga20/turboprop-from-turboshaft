function A = accuracy(family)
%ACCURACY How far the blade calculation lies from the propellers NACA measured.
%   A = gbd.blade.accuracy(family) for the sections 'clarky' (propeller 5868-9 with 3 blades and a
%   spinner, NACA TR 642) or 'naca16' (10-(3)(062)-045 with 2 blades and a spinner, NACA TN 2881),
%   from data/blades/compared.csv (gbd.blade.compare), at the same power:
%     .points    all points compared, .normal those on measured section data (gbd.blade.trusted),
%     .none      points whose power the calculated blade cannot take,
%     .mean .rms .lo .hi     error of the thrust in % over all points,
%     .meanN .rmsN           the same over the normal ones, .loOut .hiOut over the others,
%     .deepest   the greatest share of the thrust from outside the section data (.out) among them,
%     .eta .etaN             mean error of the efficiency, 0.01 is one hundredth,
%     .T         the rows compared.

persistent C
if isempty(C)
    f = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'blades', 'compared.csv');
    C = readtable(f, 'Delimiter', ';', 'TextType', 'string', 'Encoding', 'UTF-8');
end
ids = struct('clarky', "5868-9", 'naca16', "10-3-062-045");
T = C(C.id == ids.(char(family)) & C.hub == "spinner", :);
e = 100 * (T.CT_calc ./ T.CT - 1);
d = T.eta_calc - T.eta;
ok = ~isnan(e);
n = ok & T.normal == 1;
x = ok & ~n;
A = struct('points', height(T), 'normal', nnz(n), 'none', nnz(~ok), 'mean', mean(e(ok)), ...
    'rms', rms(e(ok)), 'lo', min(e(ok)), 'hi', max(e(ok)), 'meanN', mean(e(n)), 'rmsN', rms(e(n)), ...
    'loOut', min(e(x)), 'hiOut', max(e(x)), 'deepest', max(T.out(ok)), ...
    'eta', mean(d(ok)), 'etaN', mean(d(n)), 'T', T);
end
