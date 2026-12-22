function R = ring(D, side, class)
%RING The tolerance band of the bore or outside diameter of a radial bearing.
%   R = gbd.calc.fits.ring(D, side, class) for the nominal diameter D [mm], side 'bore'
%   or 'outside' and the tolerance class 'Normal', 'P6' or 'P5' has the fields
%     upper lower   the limits of the deviation of the mean diameter in a plane
%                   (Delta_dmp, Delta_Dmp) [µm]: upper is 0, both bands run downwards
%     d_lo d_hi     the size step, d_lo < D <= d_hi [mm]
%   The bands are those of ISO 492 as the makers JTEKT and NTN, and NSK for the class
%   Normal, publish them (data/bearing_tolerances.csv, sources in each row); tapered
%   roller bearings have others. A D or class outside the table gives NaN.

persistent T
if isempty(T)
    file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', ...
        'bearing_tolerances.csv');
    T = gbd.lib.readLibrary(file, {'d_lo', 'd_hi', 'upper_um', 'lower_um'});
end
R = struct('upper', NaN, 'lower', NaN, 'd_lo', NaN, 'd_hi', NaN);
t = T(T.side == string(side) & T.class == string(class) & T.d_lo < D & D <= T.d_hi, :);
if ~isempty(t)
    R = struct('upper', t.upper_um, 'lower', t.lower_um, 'd_lo', t.d_lo, 'd_hi', t.d_hi);
end
end
