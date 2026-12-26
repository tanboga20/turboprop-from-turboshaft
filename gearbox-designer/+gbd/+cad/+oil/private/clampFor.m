function c = clampFor(od)
%CLAMPFOR The clamp for an outer oil tube, from data/cad/oil_clamps.csv.
%   c = clampFor(od): the nearest bore that is not wider than the outer diameter od by more than
%   clamp_loose, [] for a tube the table has none for. Fields bore, width, reach (from the middle
%   of the tube to the screw), hole and band, all in mm.

persistent T
if isempty(T)
    root = fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))));
    T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'oil_clamps.csv'), ...
        {'bore_mm', 'width_mm', 'reach_mm', 'hole_mm', 'band_mm'});
end
c = [];
k = find(T.bore_mm <= od + gbd.cad.oil.size('clamp_loose'), 1, 'last');
if ~isempty(k) && od - T.bore_mm(k) <= 2 * gbd.cad.oil.size('clamp_cushion')
    c = struct('bore', T.bore_mm(k), 'width', T.width_mm(k), 'reach', T.reach_mm(k), 'hole', T.hole_mm(k), 'band', T.band_mm(k));
end
end
