function [W, sets] = widthsOf(a, S, in, make)
%WIDTHSOF The search of an architecture over every face width, calculated once.
%   [W, sets] = gbd.arch.select.widthsOf(a, S, in, make): a is a row of the catalog (gbd.arch.catalog), S are
%   the inputs of the run and in its sizing inputs. The outputs are those of gbd.goal.everyWidth. make
%   calculates them where they are not known yet. The last two are kept for each architecture: more room in a
%   bore, another oil or a grade with the same numbers changes the inputs of none.

[W, sets] = gbd.calc.shared.remember(['widths_' a.code], ...
    {gbd.arch.select.searchInputs(S, a.code, in), a, gbd.arch.select.worth(S)}, make, 2);
end
