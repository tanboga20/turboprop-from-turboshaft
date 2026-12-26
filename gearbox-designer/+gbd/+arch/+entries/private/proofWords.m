function s = proofWords(W, lang)
%PROOFWORDS Whether the search has proved that no lighter design is left, in words of the entry.
%   s = proofWords(W, lang): W as weighed gives it, with what gbd.arch.select.prove said in W.proof.
%   The last words say that the designs were compared with an estimated housing.

P = W.proof;
kg = @(x) gbd.ui.fmt(x, lang, 'Decimals', 2);
s = '';
if P.grown
    s = [sprintf(gbd.ui.str('proof_grown', lang), kg(P.kg)) ' '];
end
if P.warm
    s = [s gbd.ui.str('proof_warm', lang) ' '];
end
if P.proven
    s = [s gbd.ui.str('proof_done', lang)];
elseif P.left >= P.below * (1 - 1e-9)
    s = [s sprintf(gbd.ui.str('proof_below', lang), kg(P.below))];
elseif P.within && P.kg > P.below
    s = [s sprintf(gbd.ui.str('proof_below_within', lang), kg(P.below))];
elseif P.within
    s = [s sprintf(gbd.ui.str('proof_within', lang), kg(max(P.kg - P.left, 0)))];
else
    s = [s sprintf(gbd.ui.str('proof_open', lang), kg(P.left), kg(max(P.kg - P.left, 0)))];
end
s = [s ' ' gbd.ui.str('proof_housing', lang)];
end
