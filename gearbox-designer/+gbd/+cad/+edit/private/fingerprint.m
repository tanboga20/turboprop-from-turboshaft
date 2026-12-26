function s = fingerprint(part)
%FINGERPRINT A text that changes when the shape of a design's part does.
%   s = fingerprint(part): the kinds and the sizes of its items, and where its functional
%   surfaces lie, six significant digits each.

E = gbd.cad.edit.fromPart(part);
s = sprintf('z0 %.6g', E.z0);
T = gbd.cad.edit.types(E.body);
for I = E.items
    s = [s, '; ', I.type, sprintf(' %.6g', cellfun(@(f) I.(f), T(strcmp({T.type}, I.type)).fields))]; %#ok<AGROW>
end
u = reshape(part.surfaces, 1, []);
s = [s, '; at', sprintf(' %.6g', [[u.z0]; [u.z1]])];
end
