function t = lowerFirst(t)
%LOWERFIRST A label inside a sentence; one that starts with a name or a symbol (M1, SH) keeps it.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

for j = 1:2
    s = t{j};
    if numel(s) > 1 && s(2) == lower(s(2)) && isletter(s(2))
        switch s(1)
            case 'İ', c = 'i';
            otherwise, c = lower(s(1));
        end
        t{j} = [c s(2:end)];
    end
end
end
