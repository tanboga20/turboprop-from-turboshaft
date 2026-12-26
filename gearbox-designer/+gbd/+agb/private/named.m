function t = named(t)
%NAMED The rows of an accessory table with their names: the kind's name where a row has none,
%   numbered when several rows share it ('Takometre 1', 'Takometre 2').

K = gbd.agb.data('kinds');
[known, at] = ismember(t.kind, K.kind);
for c = {'name_tr', 'name_en'}
    s = t.(c{1});
    none = s == "";
    s(none & known) = K.(c{1})(at(none & known));
    s(none & ~known) = t.kind(none & ~known);
    for on = ["rgb", "engine"]
        for one = reshape(unique(s(t.on == on)), 1, [])
            k = find(s == one & t.on == on);
            if numel(k) > 1
                s(k) = one + " " + string((1:numel(k)).');
            end
        end
    end
    t.(c{1}) = s;
end
end
