function s = speed(type, d, n, n_lim, DN_design)
%SPEED Whether a bearing can run at a speed: as it is, made to order for aircraft, or not.
%   s = gbd.calc.bearing.speed(type, d, n, n_lim)
%   s = gbd.calc.bearing.speed(type, d, n, n_lim, DN_design)
%     type    a type of gbd.calc.bearing.factors().types
%     d, n    the bore [mm] and the speed with its overspeed factor [rpm]
%     n_lim   the limiting speed of the catalogue [rpm]; NaN for a bearing without one
%     DN_design  the largest d n the design allows [mm·rpm] (Inf when left out). It holds
%             for every bearing; of it and the cage's limit the lower one decides
%   s has the fields
%     state    'standard'  n <= n_lim: the catalogue bearing as it is
%              'order'     faster, but d n is within the limit of a cage: an aircraft bearing
%                          made to order, its oil sprayed at the inner ring
%              'no'        faster than the best cage or the design allows
%              ''          d or n not known
%     DN       d n [mm·rpm]
%     cage     the plainest cage whose limit holds: 'brass', 'bronze' or 'steel'; with the
%              state 'no' the best one, 'steel'
%     code     its letter in a Timken part number
%     DN_max   the limit of that cage [mm·rpm]
%     DN_best  the largest d n possible: the limit of the best cage or that of the design
%     by       which of the two it is: 'cage' or 'design'
%     n_best   the speed at which DN_best is reached [rpm]
%     special  true above 2 million mm·rpm, where maker and user develop the bearing together
%     page     the page of the limits in the guide
%   The catalogue's limiting speed is that of a standard bearing in ordinary lubrication. For
%   a bearing with a machined cage and oil jets d n and the cage decide: Timken, Aerospace
%   Design Guide, page 15 (roller), 24 (ball bearings with one-piece cages, the two-piece
%   inner ring included; taken for the four-point and the angular contact bearing) and 23
%   (deep groove); jets above 1 million: page 51; above 2 million: page 54. The limits are in
%   data/bearing_cages.csv. New Hampshire Ball Bearings gives the same three for roller
%   bearings with cages of bronze, silicon-iron bronze and silver-plated steel.
%   Both makers give the limits by the bore. No public page was found that limits n d_m, the
%   speed at the mean diameter, for bearings in oil (SKF does for grease), so n d_m is shown
%   but not judged.

if nargin < 5
    DN_design = Inf;
end
persistent cages
if isempty(cages)
    file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
        'data', 'bearing_cages.csv');
    all_ = sortrows(gbd.lib.readLibrary(file, {'DN_max', 'page'}), 'DN_max');
    for kind = unique(all_.kind)'
        cages.(kind) = table2struct(all_(all_.kind == kind, :), 'ToScalar', true);
    end
end
kinds = struct('cyl_roller', "roller", 'deep_groove', "ball_deep", 'angular_40', "ball_full", ...
    'four_point', "ball_full");
C = cages.(kinds.(char(type)));
DN = d * n;
k = find(DN <= C.DN_max, 1);
if isempty(k)
    k = numel(C.DN_max);
end
inCatalogue = n <= n_lim;
limit = C.DN_max(end);
by = 'cage';
if DN_design < limit || inCatalogue     % the cage's limit is for faster bearings
    limit = DN_design;
    by = 'design';
end
if isnan(DN)
    state = '';
elseif DN > limit
    state = 'no';
elseif inCatalogue
    state = 'standard';
else
    state = 'order';
end
s = struct('state', state, 'DN', DN, 'cage', char(C.cage(k)), 'code', char(C.code(k)), 'DN_max', C.DN_max(k), ...
    'DN_best', limit, 'by', by, 'n_best', limit / d, 'special', DN > 2e6, 'page', C.page(k));
end
