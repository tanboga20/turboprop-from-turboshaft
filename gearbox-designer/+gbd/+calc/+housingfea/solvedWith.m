function q = solvedWith(parts, seats, opt)
%SOLVEDWITH The housing solved, with elements a little shorter where the first mesh does not fit it.
%   q = gbd.calc.housingfea.solvedWith(parts, seats, opt) is gbd.calc.housingfea.housingFea(parts, seats, opt). With one
%   length of its elements, opt.h, a mesh may leave a narrow seat without a face. Then lengths of 0.93 and
%   0.87 times opt.h are tried. The error of the last one passes on.

h = opt.h;
for shorter = [1 0.93 0.87]
    try
        opt.h = shorter * h;
        q = gbd.calc.housingfea.housingFea(parts, seats, opt);
        return
    catch err
        if any(strcmp(err.identifier, {'gbd:stopped', 'gbd:calc:housingfea:loose'}))
            rethrow(err);
        end
    end
end
rethrow(err);
end
