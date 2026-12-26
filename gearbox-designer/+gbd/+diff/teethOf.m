function z = teethOf(L)
%TEETHOF The tooth and planet counts of a design as one row.
%   z = gbd.diff.teethOf(L) for a design L of a search (gbd.run R.best, R.designs): the
%   counts of its stages in their order, each stage z1 z2 z3 z4 or zs zp zr, then N, as far
%   as it has them. Two designs of one arrangement with the same row have the same gears but
%   for their modules and widths.

z = [];
for f = {'t', 't1', 't2'}
    if isfield(L, f{1})
        t = L.(f{1});
        for g = {'z1', 'z2', 'z3', 'z4', 'zs', 'zp', 'zr', 'N'}
            if isfield(t, g{1})
                z(end + 1) = t.(g{1}); %#ok<AGROW>
            end
        end
    end
end
end
