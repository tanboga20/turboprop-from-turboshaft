function [L, c, d] = pinLengths(d)
%PINLENGTHS The lengths in which a parallel pin of a diameter is sold.
%   [L, c] = gbd.cad.plan.pinLengths(d): d the nominal diameter, L its lengths, a row that rises,
%   [] for a diameter that is not sold, c the length of the chamfer at its end (NaN then) [mm].
%   Hardened pins of steel, from data/cad/parallel_pins.csv (ISO 8734:1997, Table 1).
%   [~, ~, d] = gbd.cad.plan.pinLengths() gives the diameters that are sold instead.

persistent T
if isempty(T)
    root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'parallel_pins.csv'), {'d_mm', 'c_mm'});
    T.L = arrayfun(@(s) sscanf(s, '%f').', T.lengths_mm, 'UniformOutput', false);
end
[L, c] = deal([], NaN);
if nargin < 1
    d = T.d_mm.';
    return
end
k = find(T.d_mm == d, 1);
if ~isempty(k)
    [L, c] = deal(T.L{k}, T.c_mm(k));
end
end
