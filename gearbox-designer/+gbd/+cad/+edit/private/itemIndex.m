function k = itemIndex(E, id)
%ITEMINDEX The place of an item in the list; error gbd:cad:editItem when it is not there.
k = find(strcmp({E.items.id}, id));
if ~isscalar(k)
    error('gbd:cad:editItem', 'The list has no item %s.', char(id));
end
end
