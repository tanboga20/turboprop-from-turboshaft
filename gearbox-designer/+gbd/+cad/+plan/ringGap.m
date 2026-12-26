function g = ringGap(kind)
%RINGGAP The room round the outer ring of a bearing in its bore.
%   g = gbd.cad.plan.ringGap(kind) [mm on the radius] for the kind 'roller', 'ball' or 'qj' of a
%   bearing, or for a cell of them. The bore is D + 2 g wide.
%
%   A four-point contact ball bearing ('qj') beside a roller bearing carries the axial load alone. Its
%   outer ring stands free of the bore all round, and a pin keeps it from turning
%   (gbd.cad.plan.ringSlot). Held by a bore it could not follow the shaft when the parts warm up, and
%   the balls would lose their clearance. Sources: rule('qj_gap') in data/cad/geometry.csv.
%   Every other ring is fitted: 0. This is the only place that says which ring stands free. The drawing,
%   the liner, the masses, the temperatures and the clearances ask here.

g = gbd.cad.rule('qj_gap') * strcmpi(kind, 'qj');
end
