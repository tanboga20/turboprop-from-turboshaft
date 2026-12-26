function D = data()
%DATA The tables of the propeller blades: section data, published blades, measured curves.
%   D = gbd.blade.data() with
%     naca16   .cld .tc .M .alpha .cl .cl_ .cd: griddedInterpolants of the NACA 16 sections
%              cl(alpha [deg], M, t/c, design lift), cd(cl, M, t/c, design lift); NASA
%              TM-85696, listing of the program, PDF p. 47-79 (data of Borst, vol. III)
%     clarky   table: the Clark Y family over its thickness; NACA TR 628, table II, PDF p. 55
%     scale    griddedInterpolant: what the greatest lift of a Clark Y section gains or loses at
%              the Reynolds number Re against 8 million, over t/c and log(Re); NACA TR 586,
%              fig. 44, PDF p. 38, with the type of each thickness from TR 628, table II
%     curve    table: the lift curve up to its top ('before') and past it ('past'); NACA TR 502,
%              tables II, III and V, PDF p. 15; the drag above the least one ('rise'); NACA
%              TR 586, fig. 45, PDF p. 38
%     ordinates table: the outline of the Clark Y; NACA TR 650, table II, PDF p. 37
%     materials table: blade materials with density, strength and make-up
%     forms    table: chord, thickness and twist of the published blades over the radius
%     measured table: their measured thrust and power coefficients; hub: 'spinner' where a
%              spinner covered the hub, 'open' where hub and round shanks stood in the wind
%   Kept in memory after the first call.
persistent K
if isempty(K)
    f = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'blades');
    rd = @(n) readtable(fullfile(f, n), 'Delimiter', ';', 'VariableNamingRule', 'preserve', ...
        'TextType', 'string', 'Encoding', 'UTF-8');
    D.clarky = rd('clarky.csv');
    S = rd('scale.csv');
    t = str2double(extractAfter(string(S.Properties.VariableNames(2:end)), "t")) / 1e4;
    D.scale = griddedInterpolant({t, log(S.Re)}, S{:, 2:end}', 'linear', 'nearest');
    D.curve = rd('curve.csv');
    D.ordinates = rd('ordinates.csv');
    D.materials = rd('materials.csv');
    D.materials.id = string(D.materials.id);
    D.forms = rd('forms.csv');
    D.forms.id = string(D.forms.id);
    D.measured = rd('measured.csv');
    D.measured.id = string(D.measured.id);
    D.measured.hub = string(D.measured.hub);
    T = rd('naca16.csv');
    M = str2double(extractAfter(string(T.Properties.VariableNames(5:end)), "M")) / 1000;
    cld = unique(T.cld);
    tc = unique(T.tc);
    a = unique(T.x(T.kind == "cl"));
    c = unique(T.x(T.kind == "cd"));
    L = zeros(numel(a), numel(M), numel(tc), numel(cld));
    Dr = zeros(numel(c), numel(M), numel(tc), numel(cld));
    for i = 1:numel(tc)
        for j = 1:numel(cld)
            on = abs(T.tc - tc(i)) < 1e-9 & abs(T.cld - cld(j)) < 1e-9;
            L(:, :, i, j) = sortrows(T{on & T.kind == "cl", [4 5:end]}, 1) * ...
                [zeros(1, numel(M)); eye(numel(M))];
            Dr(:, :, i, j) = sortrows(T{on & T.kind == "cd", [4 5:end]}, 1) * ...
                [zeros(1, numel(M)); eye(numel(M))];
        end
    end
    D.naca16.cl = griddedInterpolant({a, M', tc, cld}, L, 'linear', 'nearest');
    D.naca16.cd = griddedInterpolant({c, M', tc, cld}, Dr, 'linear', 'nearest');
    K = D;
end
D = K;
end
