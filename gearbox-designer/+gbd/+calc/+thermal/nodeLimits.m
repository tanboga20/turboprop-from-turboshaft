function L = nodeLimits(M, in, T_oil)
%NODELIMITS The highest temperature that each node of the network may have [°C].
%   L = gbd.calc.thermal.nodeLimits(M, in, T_oil) is a column with an element per node of M
%   (gbd.calc.thermal.readTables), from the limits of the inputs in and T_oil, that of the oil; NaN
%   for a node without a limit. The nodes of a bearing with a limit of its own (the column Tmax_C of
%   the table of bearings) get that one.

by = struct('gear', in.Tgear_C, 'shaft', in.Tgear_C, 'ring', in.Tring_C, 'bearing', in.Tbrg_C, 'case', in.Tcase_C, 'oil', T_oil);
L = nan(numel(M.group), 1);
for g = reshape(fieldnames(by), 1, [])
    L(strcmp(M.group, g{1})) = by.(g{1});
end
for b = M.bearings
    if ~isnan(b.Tmax_C)
        k = [b.ni, b.nw, b.no];
        L(k(strcmp(M.group(k), 'bearing'))) = b.Tmax_C;
    end
end
end
