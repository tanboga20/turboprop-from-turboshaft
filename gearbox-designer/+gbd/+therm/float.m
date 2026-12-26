function f = float(shaft, T)
%FLOAT The axial travel a shaft asks of its free bearing.
%   f = gbd.therm.float(shaft, T)
%     shaft  L [mm]: length from the bearing that holds the shaft along its axis to the free
%            one, or a row of lengths of pieces between them; alpha_shaft, alpha_housing
%            [1/K]; optional room [mm]: the travel the free bearing allows to each side
%     T      shaft, housing: temperatures [°C], a number or a column; with pieces also a
%            column per piece
%   f has a row per temperature, in mm:
%     shaft, housing   how much longer each has become from 20 °C
%     travel           shaft - housing, positive when the shaft moves outwards
%     margin           room - |travel|, NaN when room is not given
%   Relation: s = sum of L_k (alpha_s (T_s,k - 20) - alpha_h (T_h,k - 20)).
%   Source: free linear expansion, NSK, Technical Report CAT. No. E728h, 12.6, equation (1).
%   Error gbd:therm:temperature when the temperatures do not fit the pieces.

L = double(shaft.L(:).');
f.shaft = grown(L, shaft.alpha_shaft, T.shaft);
f.housing = grown(L, shaft.alpha_housing, T.housing);
if ~isscalar(f.shaft) && ~isscalar(f.housing) && numel(f.shaft) ~= numel(f.housing)
    error('gbd:therm:temperature', 'Shaft and housing have %d and %d temperatures.', numel(f.shaft), ...
        numel(f.housing));
end
f.travel = f.shaft - f.housing;
[f.shaft, f.housing] = deal(f.shaft + 0 * f.travel, f.housing + 0 * f.travel);
room = NaN;
if isfield(shaft, 'room') && ~isempty(shaft.room)
    room = shaft.room;
end
f.margin = room - abs(f.travel);
end

function dL = grown(L, alpha, T)
% The growth of pieces of the lengths L [mm], a row per temperature.
if isrow(L) && size(T, 2) ~= numel(L) && size(T, 2) ~= 1
    error('gbd:therm:temperature', 'A shaft of %d pieces needs as many temperatures, not %d.', numel(L), size(T, 2));
end
dL = sum(alpha * L .* (double(T) - 20), 2);
end
