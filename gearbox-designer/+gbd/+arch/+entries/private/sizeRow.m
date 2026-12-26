function rows = sizeRow(mn)
%SIZEROW The output row of the size factor of the tooth root in a stage entry.
%   rows = sizeRow(mn) is {'Y_X', value, '–'} for a module mn [mm] at which the factor is below 1
%   (gbd.calc.shared.sizeFactor), and 0x3 up to 5 mm, where it is 1 and nothing is to be said.

rows = cell(0, 3);
Y_X = gbd.calc.shared.sizeFactor(mn);
if Y_X < 1
    rows = {'Y_X', Y_X, '–'};
end
end
