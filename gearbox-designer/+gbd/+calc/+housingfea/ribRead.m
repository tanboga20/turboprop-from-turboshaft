function [d, more] = ribRead(H)
%RIBREAD How far from the wall and from the nose the stress of a rib is read, and by how much it is raised.
%   [d, more] = gbd.calc.housingfea.ribRead(H): d in mm, H the housing (gbd.calc.housingfea.readHousing). It is the
%   thickness of the rib itself. gbd.calc.housingfea.strengthOf multiplies the stress read there by more.
%   In the model a rib ends at a sharp corner. The stress at such a corner has no finite value: it grows with every
%   finer mesh. The casting has a fillet there. So the rib is judged at a fixed distance, the same for every mesh, and
%   gbd.calc.housingfea.solidMesh puts nodes at just this distance. The corner lies at the free edge of the rib, so the
%   distance belongs to the rib. With the thickness of the wall there, a thicker wall would hide the stress of the same
%   rib.

% The housings of two engines, drawn in CATIA with fillets and holes, were solved in ANSYS and read at the same distances
% [MPa], all at the limit load. This model, with the same walls, gives:
%   T700, front half, ribs of 5.5 mm, read at 5.5 mm: 77.5 against 72.8, with the moment reversed 76.1 against 77.0
%   T700, whole housing, ribs of 6.5 mm, read at 6.5 mm: 74.2 against 70.2, with the moment reversed 68.4 against 71.0
%   M601E, ribs of 7.5 mm, moment reversed: read at 7.5 mm 99.0 against 99.9, at 10.5 mm 93.1 against 92.6
% So the drawn housing had up to 3.8 % more. The factor is the next full per cent above it.
RIB_FACTOR = 1.04;

walls = gbd.calc.housingfea.zoneWalls(H);
d = walls(strcmp(gbd.calc.housingfea.zoneNames(), 'rib'));
more = RIB_FACTOR;
end
