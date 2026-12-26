function [volume, side] = partTolerance(part)
%PARTTOLERANCE How far a built part may lie off its plan.
%   [volume, side] = gbd.cad.partTolerance(part): volume the share of the volume, side the distance
%   of each side of the box [mm], for a part of the plan (gbd.cad.newPart). They are the rules
%   volume_tol_plain and bbox_tol. A part with teeth has volume_tol_teeth. A propeller blade has
%   volume_tol_blade and bbox_tol_blade: the plan knows its sections, and the surface between them
%   is that of CATIA.

[volume, side] = deal(gbd.cad.rule('volume_tol_plain'), gbd.cad.rule('bbox_tol'));
if strcmp(part.kind, 'blade')
    [volume, side] = deal(gbd.cad.rule('volume_tol_blade'), gbd.cad.rule('bbox_tol_blade'));
elseif ~isempty(part.gear)
    volume = gbd.cad.rule('volume_tol_teeth');
end
end
