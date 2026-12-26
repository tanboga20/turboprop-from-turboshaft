function [S, source] = clearance(kind, d, class)
%CLEARANCE The internal clearance a new bearing of a clearance class has before mounting.
%   S = gbd.therm.clearance(kind, d, class)
%   [S, source] = gbd.therm.clearance(kind, d, class)
%     kind    'roller' (single-row cylindrical roller bearing) or 'four_point' (four-point
%             contact ball bearing, contact angle 35°)
%     d       bore [mm]
%     class   'CN' (the normal class), 'C3', 'C4' or, for a roller bearing, 'C5' or the clearance
%             of a bearing made to order (gbd.therm.special)
%   S = [smallest, largest] radial clearance [µm], [NaN NaN] for a bore or a class without a
%   row in data/thermal/clearance.csv; source {tr, en}.
%   Makers give a four-point bearing its axial clearance G_a. A ball that touches at the angle
%   35° closes the same gap by a radial movement tan(35°) times as long, so the radial
%   clearance that is used up together with G_a is G_a tan(35°) (derivation of the app).

persistent T
if isempty(T)
    T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
        'data', 'thermal', 'clearance.csv'), {'d_lo', 'd_hi', 'CN_lo', 'CN_hi', 'C3_lo', 'C3_hi', 'C4_lo', 'C4_hi', 'C5_lo', 'C5_hi'});
end
S = [NaN NaN];
source = {'', ''};
own = gbd.therm.special(class);
if ~isempty(own) && strcmp(kind, 'roller')
    S = own;
    return
end
k = find(T.kind == string(kind) & T.d_lo < d & T.d_hi >= d, 1);
if isempty(k) || ~any(strcmp(class, {'CN', 'C3', 'C4', 'C5'}))
    return
end
S = [T.([char(class) '_lo'])(k), T.([char(class) '_hi'])(k)];
if strcmp(kind, 'four_point')
    S = S * tand(35);
end
source = {char(T.source_tr(k)), char(T.source_en(k))};
end
