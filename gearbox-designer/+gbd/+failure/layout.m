function L = layout(res)
%LAYOUT What the failure analysis needs to know of the arrangement of a design.
%   L = gbd.failure.layout(res) for a gbd.run result res with a design:
%     arch      the arrangement, 'M0' to 'M4'
%     planets   the planets of each planetary stage, a row (1x0 without one)
%     plain     true for each of those stages whose planets run on plain bearings
%   A result that holds no parts (gbd.arch.parts) has planets 1x0, whatever its arrangement.

P = gbd.arch.parts(res);
L = struct('arch', char(res.arch), 'planets', zeros(1, 0), 'plain', false(1, 0));
if ~isempty(P.planetary)
    L.planets = [P.planetary.N];
    L.plain = strcmp({P.planetary.bearing}, 'plain');
end
end
