function res = detailed(res, detail)
%DETAILED A design with these fields in its res.detail, over those it has.
for f = reshape(fieldnames(detail), 1, [])
    res.detail.(f{1}) = detail.(f{1});
end
end
