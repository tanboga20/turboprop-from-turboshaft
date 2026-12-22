function s = speed(type, d, n, n_lim)
%SPEED Whether a bearing can run at a speed: as it is, made to order for aircraft, or not.
%   s = gbd.calc.bearing.speed(type, d, n, n_lim)
%     type    a type of gbd.calc.bearing.factors().types
%     d, n    the bore [mm] and the speed with its overspeed factor [rpm]
%     n_lim   the limiting speed of the catalogue [rpm]; NaN for a bearing without one
%   s has the fields
%     state    'standard'  n <= n_lim: the catalogue bearing as it is
%              'order'     faster, but d n is within the limit of a cage: an aircraft bearing
%                          made to order, its oil sprayed at the inner ring
%              'no'        faster than the best cage allows
%              ''          d or n not known
%     DN       d n [mm·rpm]
%     cage     the plainest cage whose limit holds: 'brass', 'bronze' or 'steel'; with the
%              state 'no' the best one, 'steel'
%     code     its letter in a Timken part number
%     DN_max   the limit of that cage [mm·rpm]
%     DN_best  the limit of the best cage
%     n_best   the speed at which that limit is reached [rpm]
%     special  true above 2 million mm·rpm, where maker and user develop the bearing together
%     page     the page of the limits in the guide
%   The catalogue's limiting speed is that of a standard bearing in ordinary lubrication. For
%   a bearing with a machined cage and oil jets d n and the cage decide: Timken, Aerospace
%   Design Guide, page 15 (roller), 24 (ball bearings with one-piece cages, the two-piece
%   inner ring included; taken for the four-point and the angular contact bearing) and 23
%   (deep groove); jets above 1 million: page 51; above 2 million: page 54. The limits are in
%   data/bearing_cages.csv.

persistent cages
if isempty(cages)
    file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
        'data', 'bearing_cages.csv');
    cages = sortrows(gbd.lib.readLibrary(file, {'DN_max', 'page'}), 'DN_max');
end
kinds = struct('cyl_roller', "roller", 'deep_groove', "ball_deep", 'angular_40', "ball_full", ...
    'four_point', "ball_full");
C = cages(cages.kind == kinds.(char(type)), :);
DN = d * n;
k = find(DN <= C.DN_max, 1);
state = 'order';
if isnan(DN)
    state = '';
elseif n <= n_lim
    state = 'standard';
elseif isempty(k)
    state = 'no';
end
if isempty(k)
    k = height(C);
end
s = struct('state', state, 'DN', DN, 'cage', char(C.cage(k)), 'code', char(C.code(k)), 'DN_max', C.DN_max(k), ...
    'DN_best', C.DN_max(end), 'n_best', C.DN_max(end) / d, 'special', DN > 2e6, 'page', C.page(k));
end
