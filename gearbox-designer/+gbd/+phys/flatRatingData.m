function D = flatRatingData()
%FLATRATINGDATA The data of the flat rating calculation, read once.
%   D = gbd.phys.flatRatingData() reads data/flat_rating_lapse.csv and
%   data/flat_rating_examples.csv and returns a struct:
%     k                 the drop of the thermodynamic power above the corner temperature,
%                       relative to the rated power [1/°C]: P_th = P_c (1 - k (T - T_c))
%     R2                coefficient of determination of the fit k comes from [-]
%     dT_fit_min, dT_fit_max   the range of T - T_c the fit's data covers [°C]
%     corner_min, corner_max   the range of the corner temperatures T_c of the fit's
%                       models (its rows of kind "point") [°C]
%     pct_threshold     the smallest rating reduction worth recommending [%]
%     pct_examples_max  the largest reduction of the real examples [%]
%     p0                the reference pressure of the pressure ratio delta = p/p0 [Pa]
%     lapse             data/flat_rating_lapse.csv as a table: kind ("point" for a model
%                       of the fit, else the name of a result), model, P_TO_kW [kW],
%                       T_corner_C [°C], value and its unit (a result), source,
%                       source_en, pdf_page
%     examples          data/flat_rating_examples.csv as a table: engine, P_TO_kW [kW],
%                       T_corner_C [°C], derating_pct [%] against the highest take-off
%                       power of the same core, source, source_en
%   That the fit's models, and the examples' PT6A models of one group, share one gas
%   generator is an inference the type certificate does not state; their source column says
%   what it rests on. k and pct_examples_max depend on that grouping.
%   Every row names its document and page. The files are read once and kept for the MATLAB
%   session ('clear functions' reads them again).

persistent cached
if isempty(cached)
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data');
    L = gbd.lib.readLibrary(fullfile(folder, 'flat_rating_lapse.csv'), ...
        {'P_TO_kW', 'T_corner_C', 'value'});
    E = gbd.lib.readLibrary(fullfile(folder, 'flat_rating_examples.csv'), ...
        {'P_TO_kW', 'T_corner_C', 'derating_pct'});
    result = @(kind) L.value(L.kind == kind);
    cached = struct('k', result("k"), 'R2', result("R2"), ...
        'dT_fit_min', result("dT_fit_min"), 'dT_fit_max', result("dT_fit_max"), ...
        'corner_min', min(L.T_corner_C(L.kind == "point")), ...
        'corner_max', max(L.T_corner_C(L.kind == "point")), ...
        'pct_threshold', result("pct_threshold"), 'p0', result("p0"), ...
        'pct_examples_max', max(E.derating_pct), 'lapse', L, 'examples', E);
end
D = cached;
end
