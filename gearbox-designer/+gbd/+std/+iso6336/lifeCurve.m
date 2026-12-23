function c = lifeCurve(part, steel)
%LIFECURVE The life curve of a gear steel: life factor against load cycles.
%   c = gbd.std.iso6336.lifeCurve(part, steel)
%
%   part is 'flank' (Z_NT, ISO 6336-2:2019, Table 5) or 'root' (Y_NT, ISO 6336-3:2019,
%   Table 3), steel 'case' (case-carburised, Eh; the flank without any pitting) or
%   'nitrided' (nitriding steel, NT, and nitrided through hardening steel, NV). c has
%     N   the load cycles of the three points of the table: the end of the static range,
%         the knee and 1e10
%     Z   the life factors there; at 1e10 the lower of the two values the tables give,
%         that for critical service
%     p   the slopes of the two lines between the points on log-log axes, Z ~ N^(-1/p);
%         twice the exponent of the torque of ISO 6336-6:2019, Table A.1 for the flank and
%         that exponent itself for the root
%   Error gbd:std:life for any other part or steel.

persistent curves
if isempty(curves)
    curves = struct( ...
        'flank_case',     curve([1e5 5e7 1e10], [1.6 1 0.85]), ...
        'flank_nitrided', curve([1e5 2e6 1e10], [1.3 1 0.85]), ...
        'root_case',      curve([1e3 3e6 1e10], [2.5 1 0.85]), ...
        'root_nitrided',  curve([1e3 3e6 1e10], [1.6 1 0.85]));
end
key = [char(part) '_' char(steel)];
if ~isfield(curves, key)
    error('gbd:std:life', 'No life curve for the part ''%s'' of a ''%s'' gear.', char(part), char(steel));
end
c = curves.(key);
end

function c = curve(N, Z)
c = struct('N', N, 'Z', Z, 'p', diff(log(N)) ./ -diff(log(Z)));
end
