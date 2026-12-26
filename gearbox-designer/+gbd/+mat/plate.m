function [E, R] = plate(id)
%PLATE The modulus and the lowest guaranteed yield strength of a grade [MPa], for a plate or a wall.
%   [E, R] = gbd.mat.plate(id) at 20 °C. A steel without a modulus of its own has that of 4340.
%   For a casting R is the strength of any place, not that of a place named on the drawing.

G = gbd.mat.data('grades');
E = gbd.mat.value(id, 'E', 20);
if isnan(E) && any(G.family(G.id == string(id)) == "steel")
    E = gbd.mat.value('4340', 'E', 20);
end
R = gbd.mat.value(id, 'Rp02', 20);
V = gbd.mat.data('values');
least = V.value(V.grade == string(id) & V.property == "Rp02" & V.basis == "min");
if ~isempty(least)
    R = min(R, min(least));
end
end
