function t = labelOf(x)
%LABELOF The label of an input; those whose label leans on the page it stands in, or holds a
%   comma that a list would take for the next input, have one of their own.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

switch x.id
    case {'dT_hot_C', 'flat_pct', 'p_plain_MPa', 'T_oil_in_C', 'T_oil_out_C'}
        t = gbd.calc.shared.say(['diffwords_label_' x.id]);
    otherwise
        t = {x.label_tr, x.label_en};
end
end
