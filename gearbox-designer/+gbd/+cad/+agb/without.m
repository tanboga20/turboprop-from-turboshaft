function P = without(P)
%WITHOUT A part plan without its accessory gearbox, for what looks at the reducer alone.
%   P = gbd.cad.agb.without(P): the parts of the group 6 are gone, with their seats, their
%   hardware and P.layout.agb; the parts of the reducer keep what they got to fit the box
%   (gbd.cad.agb.rework). A plan without a box comes back as it is.

if isempty(P)
    return
end
box = [P.parts.group] == 6;
if ~any(box)
    return
end
P.parts = P.parts(~box);
P.layout.seats = P.layout.seats(~startsWith({P.layout.seats.part}, {'agb_', 'brg_agb_'}));
P.layout.hardware = P.layout.hardware(~startsWith({P.layout.hardware.id}, 'agb_'));
P.layout = rmfield(P.layout, 'agb');
P.findings = P.findings(~startsWith({P.findings.code}, 'agb_'));
P.mass = rmfield(P.mass, intersect(fieldnames(P.mass), {'agb_kg', 'both_kg'}));
end
