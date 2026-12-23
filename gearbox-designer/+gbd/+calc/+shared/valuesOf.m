function V = valuesOf(out, ids, symbols)
%VALUESOF Result rows as the values of a formula of a story (gbd.calc.step, 'Values').
%   V = gbd.calc.shared.valuesOf(out, ids) has a row {symbol, value, unit, label_tr,
%   label_en} per id of ids, a cellstr of ids of out.rows; a row the result does not have
%   is left out. A story gives them where one symbol stands for several rows, such as the
%   contact stress of two meshes.
%   V = gbd.calc.shared.valuesOf(out, ids, symbols) writes them under the symbols given.

V = cell(0, 5);
for k = 1:numel(ids)
    r = out.rows(strcmp({out.rows.id}, ids{k}));
    if isempty(r)
        continue
    end
    V(end + 1, :) = {r(1).symbol, r(1).value, r(1).unit, r(1).label_tr, r(1).label_en}; %#ok<AGROW>
    if nargin > 2
        V{end, 1} = symbols{k};
    end
end
end
