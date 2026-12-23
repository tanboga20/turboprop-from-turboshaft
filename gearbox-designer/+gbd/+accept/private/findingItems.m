function items = findingItems(F, label)
%FINDINGITEMS The findings of a part plan (code, msg_tr, msg_en) as entries named label.

items = gbd.accept.item();
for f = reshape(F, 1, [])
    items(end + 1) = gbd.accept.item(label, 'finding', {f.msg_tr, f.msg_en}); %#ok<AGROW>
end
end
