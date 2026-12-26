function r = blanksStep(C)
%BLANKSSTEP How the blank of every part is made and what is cut off it.
%   A part that is larger than its blank is a finding.

say = @gbd.calc.shared.say;
items = gbd.accept.item();
for p = reshape(C.got.cad_plan.parts, 1, [])
    label = {p.name_tr, p.name_en};
    m = gbd.cad.manufacturingType(p);
    gbd.prod.facts(p, [], m.type);
    B = gbd.prod.blank(p, m.type);
    if strcmp(m.type, 'bought')
        items(end + 1) = gbd.accept.item(label, 'ok'); %#ok<AGROW>
    elseif ~isfinite(B.V_chip)
        items(end + 1) = gbd.accept.item(label, 'not_evaluated', say('accept_blank_unknown')); %#ok<AGROW>
    elseif B.V_chip < 0
        items(end + 1) = gbd.accept.item(label, 'finding', say('accept_blank_small')); %#ok<AGROW>
    else
        items(end + 1) = gbd.accept.item(label, 'ok'); %#ok<AGROW>
    end
end
r = gbd.accept.outcome(items);
end
