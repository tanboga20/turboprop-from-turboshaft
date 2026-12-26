function C = withShown(res)
%WITHSHOWN The candidates of the result res with its design in the row of its arrangement.
%   C = withShown(res): the candidate res.arch has the design res.R and its mass (gbd.arch.massOf).

C = res.candidates;
k = strcmp({C.code}, res.arch);
if any(k) && ~isempty(res.R)
    [C(k).R, C(k).mass] = deal(res.R, gbd.arch.massOf(res.R.best));
end
end
