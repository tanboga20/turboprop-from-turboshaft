function d = withSizeFactor(d, mn)
%WITHSIZEFACTOR The worked formulas of a stage with the size factor of the tooth root.
%   d = withSizeFactor(d, mn) takes the lines of the design part of a stage guide
%   ({text_tr, text_en, {symbol, formula, function}, ...}) and gives the bending safeties of the
%   rated torque the factor Y_X (sizeRow) when the module mn [mm] is one at which it is below 1.
%   The static ones, whose names end in ',st', keep their formula: their factor is 1.

if gbd.calc.shared.sizeFactor(mn) == 1
    return
end
for i = 1:numel(d)
    for j = 3:numel(d{i})
        x = d{i}{j};
        if startsWith(x{1}, 'S_F,') && ~endsWith(x{1}, ',st')
            f = x{3};
            x{2} = strrep(x{2}, '/σ_F', '·Y_X/σ_F');
            x{3} = @(v) f(v) * v('Y_X');
            d{i}{j} = x;
        end
    end
end
end
