function m = gearMesh(a, b, internal, carrier)
%GEARMESH One mesh of the motion of a 3-D drawing.
%   m = gearMesh(a, b, internal, carrier) is the mesh of the bodies a and b (indices in
%   the motion of the drawing), internal true for an internal mesh (a planet in its
%   ring), carrier the angular speed of the carrier the two axes turn with (0 for a mesh
%   of two fixed axes). m has the fields a, b, internal and carrier.

m = struct('a', a, 'b', b, 'internal', internal, 'carrier', carrier);
end
