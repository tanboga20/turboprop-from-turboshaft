function T = inputTexts(S)
%INPUTTEXTS The inputs of a design as texts, to tell later whether one of them changed.
%   T = gbd.arch.inputTexts(S) has one field for each input of the parameter model that the
%   parameter values S hold (gbd.params.Registry toStruct; derived values are left out, as
%   they follow from the inputs): the text of a choice, a number with 17 significant digits,
%   so that no two different numbers give the same text, a row of numbers separated by
%   spaces, '' for an input not given.
%   gbd.arch.choice keeps them with a chosen design, gbd.arch.readChoice compares them.

persistent ids
if isempty(ids)
    defs = gbd.params.definitions();
    ids = {defs(~strcmp({defs.kind}, 'derived')).id};
end
T = struct();
for id = ids
    if ~isfield(S, id{1})
        continue
    end
    v = S.(id{1});
    if isnumeric(v)
        v = v(:).';
        if all(isnan(v))
            v = [];
        end
        v = strjoin(arrayfun(@(x) sprintf('%.17g', x), v, 'UniformOutput', false), ' ');
    end
    v = char(v);
    if isempty(v)
        v = '';                             % the same empty text a project file gives back
    end
    T.(id{1}) = v;
end
end
