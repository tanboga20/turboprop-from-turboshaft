function b = referenceList(E)
%REFERENCELIST The documents the steps E of a calculation name, each once, as a list.
[tr, en] = deal({});
for e = reshape(E, 1, [])
    one = referenceOf(e, {E.id});
    if ~isempty(one{1}) && ~any(strcmp(tr, one{1}))
        tr{end + 1} = one{1}; %#ok<AGROW>
        en{end + 1} = one{2}; %#ok<AGROW>
    end
end
if isempty(tr)
    b = paragraph('no_source');
else
    b = gbd.report.doc.text(tr, en);
end
end
