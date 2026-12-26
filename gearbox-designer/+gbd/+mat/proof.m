function [t, own] = proof(use)
%PROOF How well a material is proven in a part, as a sentence.
%   t = gbd.mat.proof(use) for a row of gbd.mat.data('uses') is {Turkish, English}: the sentence of its
%   status, materials_proof_<status>, or the row's own (proof_tr, proof_en), which takes its place.
%   A row has one where the standard sentence would say more than the source does: such a part has
%   flown, but the source does not name its alloy.
%   [t, own] = gbd.mat.proof(use) also says whether it is the row's own.

own = strlength(use.proof_tr) > 0;
if own
    t = {char(use.proof_tr), char(use.proof_en)};
else
    t = gbd.calc.shared.say(['materials_proof_' char(use.status)]);
end
end
