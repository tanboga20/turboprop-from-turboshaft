function item = lifeLines(life, gears, cycles)
%LIFELINES The item of the numbers of a guide that computes the life factors of the gears.
%   item = lifeLines(life, gears, cycles) is an item of gbd.trace.guideCalc for the gears
%   lifeRows names gears: the load cycles of a tooth in the life L_h and, over a mission,
%   the life factors at the equivalent load cycles. cycles is a cell with one {expression,
%   f} for each gear, its load cycles in a minute.
%   The line of a factor is that of the part of the life curve its cycles lie on
%   (gbd.std.iso6336.lifeCurve): from the knee on, as the fast gears of a turboprop, or
%   before it, as a slow wheel. On the level first part the factor has no line.

item = {gbd.ui.str('gearlife_numbers', 'tr'), gbd.ui.str('gearlife_numbers', 'en')};
for k = 1:numel(gears)
    [expr, f] = cycles{k}{:};
    item{end + 1} = {['N_L,' gears{k}], ['60·L_h·' expr], @(v) 60 * v('L_h') * f(v)}; %#ok<AGROW>
end
if ~strcmp(life.basis, 'mission')
    return
end
power = struct('N1e3', '10³', 'N1e5', '10⁵', 'N2e6', '2·10⁶', 'N3e6', '3·10⁶', 'N5e7', '5·10⁷', 'N1e10', '10¹⁰');
text = @(n) power.(['N' regexprep(sprintf('%.0e', n), 'e\+0?', 'e')]);
for k = 1:numel(gears)
    for p = {'Z_NT,', 'N_eq,H,', 'flank', 'nH'; 'Y_NT,', 'N_eq,F,', 'root', 'nF'}.'
        c = gbd.std.iso6336.lifeCurve(p{3}, life.steel{k});
        j = find(life.(p{4})(k) >= c.N(1:end - 1), 1, 'last');
        if isempty(j)
            continue
        end
        name = [p{2} gears{k}];
        [n0, n1] = deal(c.N(j), c.N(j + 1));
        if c.Z(j) == 1                                       % from the knee on
            [z, expr] = deal(c.Z(j + 1), sprintf('log10(%s/(%s))', name, text(n0)));
            share = @(n) log10(n / n0) / log10(n1 / n0);
        else
            [z, expr] = deal(c.Z(j), sprintf('log10(%s/%s)', text(n1), name));
            share = @(n) log10(n1 / n) / log10(n1 / n0);
        end
        item{end + 1} = {[p{1} gears{k}], sprintf('%g^(%s/log10(%s/(%s)))', z, expr, text(n1), text(n0)), ...
            @(v) z^share(v(name))}; %#ok<AGROW>
    end
end
end
