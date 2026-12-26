function x = formulaValue(n, names, values)
%FORMULAVALUE The value of a formula tree (parseFormula) with the values of its symbols.
%   x = formulaValue(tree, names, values): names the symbols, values their numbers.

a = cellfun(@(m) formulaValue(m, names, values), n.args);
if any(isnan(a))
    x = NaN;                                        % min and max would pass over it
    return
end
switch n.op
    case 'num'
        x = str2double(n.text);
    case 'pi'
        x = pi;
    case 'sym'
        x = double(values{strcmp(names, n.text)});
    case 'neg'
        x = -a;
    case 'sum'
        x = sum(a .* (1 - 2 * (n.text == '-')));
    case 'mul'
        x = prod(a);
    case 'div'
        x = a(1) / a(2);
    case 'pow'
        x = a(1) ^ a(2);
    case 'group'
        x = a;
    case 'deg'
        x = a * pi / 180;
    case 'func'
        switch n.text
            case 'sqrt'
                x = sqrt(a);
            case 'cbrt'
                x = nthroot(a, 3);
            case 'sin'
                x = sin(a);
            case 'cos'
                x = cos(a);
            case 'tan'
                x = tan(a);
            case 'asin'
                x = asin(a);
            case 'acos'
                x = acos(a);
            case 'atan'
                x = atan(a);
            case 'exp'
                x = exp(a);
            case 'ln'
                x = log(a);
            case 'log10'
                x = log10(a);
            case 'abs'
                x = abs(a);
            case 'min'
                x = min(a);
            case 'max'
                x = max(a);
        end
end
end
