function [psi, free] = widths(S)
%WIDTHS The face width ratios the search tries for each stage.
%   psi = gbd.arch.stage.widths() is the row 0.4, 0.5, ... 1.0 of the ratio of the face width
%   to the pinion diameter (parallel stage) or to the smaller of the sun and planet diameters
%   (planetary stage).
%   [psi, free] = gbd.arch.stage.widths(S) gives those for the inputs S (gbd.params.Registry
%   toStruct): the one ratio of the input face_width_ratio when the user fixed it (free is
%   false), else the row above. A struct without the field is one of the ordinary search with
%   the 0.8 of rgb_inputs (psi1, psi2).
%   Both ends: Dudley's Handbook of Practical Gear Design and Manufacture, 4th ed., Ch. 5,
%   Table 5.11, p. 235, the guide for the choice of face width: 0.4 for gears of lower
%   accuracy, 1.0 for good mounting accuracy without helix modification; p. 233: a face wider
%   than the pinion diameter is often not advisable, as the twist of the pinion moves the load
%   to one end. Built ratios inside it: the gearbox of General Electric's propfan study,
%   12,500 hp, has 0.39 and 0.57 (NASA CR-168113, Table 4.13-2, p. 352: pinions of 30 teeth at
%   5.00/in and 22 at 4.15/in, faces of 2.35 and 3.00 in). The step 0.1 is an assumption.

psi = [0.4 0.5 0.6 0.7 0.8 0.9 1.0];
free = true;
if nargin < 1
    return
end
if ~isfield(S, 'face_width_ratio')
    base = rgb_inputs();
    [psi, free] = deal(base.psi1, false);
elseif ~isnan(S.face_width_ratio)
    [psi, free] = deal(S.face_width_ratio, false);
end
end
