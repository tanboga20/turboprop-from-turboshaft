function [mfg, why] = blankType(part)
%BLANKTYPE How the blank of a part is made, for the rules of production.
%   mfg = gbd.prod.blankType(part), part a gbd.cad.newPart: 'forged', 'bar', 'casting' or
%   'bought', the type of gbd.cad.manufacturingType. A kind that has no rule there, as the small
%   parts of the oil system, is cut from ready bar, tube or plate ('bar') or, with make_buy
%   'buy', comes from its maker ('bought').
%   [mfg, why] = ... also gives the reason, {tr, en}, with its source.
%   Error gbd:cad:manufacturing as gbd.cad.manufacturingType.

R = gbd.cad.manufacturingType();
if any(R.kind == string(part.kind))
    m = gbd.cad.manufacturingType(part);
    mfg = m.type;
    why = {m.evidence_tr, m.evidence_en};
elseif strcmp(part.make_buy, 'buy')
    mfg = 'bought';
    why = gbd.calc.shared.say('production_from_maker');
else
    mfg = 'bar';
    why = gbd.calc.shared.say('production_from_stock');
end
end
