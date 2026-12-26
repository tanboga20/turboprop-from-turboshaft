function row = fromPad(padId, kind)
%FROMPAD A row of the accessory list from a standard pad.
%   row = gbd.agb.fromPad(padId, kind) is one row of the table of gbd.agb.defaults for an
%   accessory of the kind kind (gbd.agb.data 'kinds') on the pad padId (gbd.agb.pads), for a
%   user who does not know the accessory yet. It takes the ratings of the pad: its speed
%   range, continuous, overload and static torque and overhung moment. These are the limits
%   of the standard, not the load of a real accessory: gbd.agb.list marks them 'standard'.
%   A pad rated by its power gives the torque at its rated speed. What the standard does not
%   give stays empty, and so do the size and the mass of the accessory.
%   Errors gbd:agb:pad for an unknown pad, gbd:agb:kind for an unknown kind.

p = gbd.agb.pads(padId);
K = gbd.agb.data('kinds');
k = find(K.kind == string(kind));
if ~isscalar(k)
    error('gbd:agb:kind', 'Unknown kind of accessory: %s.', char(string(kind)));
end
row = pageRows(1);
row.use = true;
row.on = "rgb";
row.id = K.kind(k);
row.kind = K.kind(k);
row.name_tr = K.name_tr(k);
row.name_en = K.name_en(k);
v = padValues(p);
for f = {'n_lo', 'n_hi', 'T', 'T_over', 'T_static', 'M_over'}
    row.(f{1}) = v.(f{1});
end
row.pad = string(p.id);
row.base = "pad/" + p.id;
row.applies_to = string(p.standard);
row.relation = "own";
row.source_tr = string(p.source_tr);
row.source_en = string(p.source_en);
row.source_url = string(p.source_url);
end
