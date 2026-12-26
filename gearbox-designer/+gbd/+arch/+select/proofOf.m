function P = proofOf(res)
%PROOFOF Whether the design a run shows is proven to be the lightest of all its arrangements.
%   P = gbd.arch.select.proofOf(res)
%
%   res is a result of gbd.run. P is [] when the run did not ask (a chosen design, a search for a goal,
%   sizes of the shafts given by hand) or gave no design. Otherwise it puts together what
%   gbd.arch.select.prove said of each arrangement with a design:
%     proven   true when no arrangement has a design left that could be lighter than the lightest found
%     kg       [kg] the drawn mass of the lightest one found
%     left     [kg] what a design that was not looked at weighs at least, kg when proven
%     grown    true when the shafts of a design got thicker afterwards for the working temperature
%              (gbd.size.settle): kg and left are the masses before that
%     warm     true when all designs were compared with the materials that the temperatures of the one
%              shown ask for: a cooler design may do with lighter ones

P = [];
if ~isequal(res.ok, true) || isfield(res, 'choice') && ~isempty(res.choice) || ~isfield(res, 'candidates')
    return
end
for c = reshape(res.candidates, 1, [])
    if ~strcmp(c.status, 'ranked') || isempty(c.R) || isempty(c.R.best)
        continue
    end
    if ~isfield(c.R, 'weighed') || isempty(c.R.weighed.proof)
        P = [];
        return
    end
    one = c.R.weighed.proof;
    if isempty(P)
        P = struct('proven', false, 'kg', Inf, 'left', Inf, 'grown', false, 'warm', false);
    end
    [P.kg, P.left] = deal(min(P.kg, one.kg), min(P.left, one.left));
    [P.grown, P.warm] = deal(P.grown || one.grown, P.warm || one.warm);
end
if ~isempty(P)
    P.proven = P.left >= P.kg * (1 - 1e-9);
    P.left = min(P.left, P.kg);
end
end
