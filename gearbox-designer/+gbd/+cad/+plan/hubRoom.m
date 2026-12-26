function room = hubRoom(s)
%HUBROOM The largest hub of a planet carrier that fits between the holes of its planet pins.
%   room = gbd.cad.plan.hubRoom(s), whole mm, for the planetary stage s (ds, dp, brg.d_pin): the
%   circle inside the holes, less the edge break of a hole and the fillet at the foot of the
%   hub on either side (rules shaft_edge_chamfer and shoulder_fillet).

beside = gbd.cad.rule('shaft_edge_chamfer') + gbd.cad.rule('shoulder_fillet');
room = floor(s.ds + s.dp - s.brg.d_pin - 2 * beside + 1e-9);
end
