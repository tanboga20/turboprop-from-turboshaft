function q = oilLimits(id)
%OILLIMITS The temperatures an oil of the library allows (data/thermal/oil_limits.csv).
%   q = gbd.therm.oilLimits(id), id of gbd.calc.shared.oil, has the fields
%     T_use       highest temperature of the oil its maker names [°C]
%     T_scuff     mean scuffing temperature of case-hardened aircraft gears in it [°C]: at this
%                 temperature of the contact half of the tests scuff
%     source_tr, source_en
%   NaN and '' for an oil without a row.

persistent T
if isempty(T)
    T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
        'data', 'thermal', 'oil_limits.csv'), {'T_use_C', 'T_scuff_C'});
end
q = struct('T_use', NaN, 'T_scuff', NaN, 'source_tr', '', 'source_en', '');
k = find(T.id == string(id), 1);
if ~isempty(k)
    q = struct('T_use', T.T_use_C(k), 'T_scuff', T.T_scuff_C(k), 'source_tr', char(T.source_tr(k)), ...
        'source_en', char(T.source_en(k)));
end
end
