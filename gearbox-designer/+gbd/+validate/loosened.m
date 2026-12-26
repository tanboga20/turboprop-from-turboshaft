function d = loosened(example)
%LOOSENED The limits an example of the library sets more loosely than the app does by default.
%   d = gbd.validate.loosened(example) holds the definitions (gbd.params.definitions) of the
%   limits of step 3 whose value in the example lies on the easy side of the default: a
%   smaller least safety factor, a larger allowable pressure or oil outlet temperature of
%   the plain planet bearings; 1x0 when there is none.
%   A design found only behind a loosened limit shows that the app can find it, not that the
%   app finds it by its own rules: make_validation gives no label 'validated' on it.

defs = gbd.params.definitions();
E = gbd.lib.examples();
E = E(E.example == string(example), :);
smaller = {'SH_min', 'SF_min'};             % a smaller value is the easier one
larger = {'p_plain_MPa', 'T_oil_out_C'};    % a larger one is
on = false(1, numel(defs));
for k = find(ismember({defs.id}, [smaller, larger]))
    x = E.typed(E.param == defs(k).id);
    if ~isempty(x)
        step = x{1} - defs(k).default;
        on(k) = step > 0 && any(strcmp(defs(k).id, larger)) || step < 0 && any(strcmp(defs(k).id, smaller));
    end
end
d = reshape(defs(on), 1, []);
end
