function [Y, P, lube, res] = oilCase(tc, code)
%OILCASE The oil system of a design case, made once in a MATLAB session.
%   [Y, P, lube, res] = oilCase(tc, code): code of designCase ('M0' to 'M4') or, with plain
%   planet bearings, of plainCase followed by p ('M1p', 'M2p', 'M4p'). Y is that of
%   gbd.cad.oil.system with its default options, P the part plan, lube the oil of
%   gbd.cad.oil.supply. The test tc is left incomplete where the architecture has no part plan.
%
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, code)
    if endsWith(code, 'p')
        res = plainCase(code(1:end - 1));
    else
        res = designCase(code);
    end
    try
        P = gbd.cad.partPlan(res);
    catch err
        tc.assumeNotEqual(err.identifier, 'gbd:cad:arch', ['No part plan yet: ' code]);
        rethrow(err);
    end
    lube = gbd.cad.oil.supply(res);
    kept(code) = {gbd.cad.oil.system(P, lube), P, lube, res};
end
k = kept(code);
[Y, P, lube, res] = k{:};
end
