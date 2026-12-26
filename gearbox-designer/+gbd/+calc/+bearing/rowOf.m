function row = rowOf(designation)
%ROWOF The row of a bearing by its designation, from the catalogue or the aircraft table.
%   row = gbd.calc.bearing.rowOf(designation) is a table of one row with the columns of
%   gbd.calc.bearing.catalog(); [] when neither table has the bearing. An aircraft roller is
%   found by its part number with the letter of its cage ('RUB 308', 'RUZ 308', 'RUH 308';
%   gbd.calc.bearing.aero).

name = string(designation);
T = gbd.calc.bearing.catalog();
row = T(T.designation == name, :);
size_ = regexp(char(name), '^RU[BZH] (\d{3})$', 'tokens', 'once');
if height(row) ~= 1 && ~isempty(size_)
    A = gbd.calc.bearing.aero();
    row = A(A.designation == "RU " + size_{1}, T.Properties.VariableNames);
    row.designation(:) = name;
end
if height(row) ~= 1
    row = [];
end
end
