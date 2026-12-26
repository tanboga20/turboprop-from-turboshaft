function [Y, P, lube, res] = oilCase(tc, code)
%OILCASE The oil system of a design case, made once in a MATLAB session.
%   [Y, P, lube, res] = oilCase(tc, code): code of designCase ('M0' to 'M4') or, with plain
%   planet bearings, of plainCase followed by p ('M1p', 'M2p', 'M4p', 'M4rp'), or 'pt6a_1971', the design
%   for that engine of the library. An s behind it stands for the design after its housing was sized:
%   'M4s' and 'pt6a_1971s' with what gbd.calc.housingfea.sizeDesign gave them on 23 December 2026
%   (fixtures/oil/sized_*.json), 'M1s' with thick walls and a diaphragm coupling, chosen by hand.
%   'kept_' with the name of an engine of the library is a part plan kept whole, with its oil
%   (fixtures/oil/plan_*.mat, P and lube): the lightest design with its housing sized, as the app
%   chose it on 24 December 2026, those of the CT7-9 and the T700 with their bearings from the
%   catalogues, 'kept_m601e_seat' the later one of the M601E whose coupling has diaphragms and
%   'kept_m601e_thin' that of 25 December 2026, with a middle plate too thin for a drilling,
%   'kept_ct7_9_plain' the CT7-9 of 26 December 2026 before its bearings and its housing are chosen. Finding
%   it takes too long for a test. res is [] then. Y is that of gbd.cad.oil.system with its default options, P the part plan, lube the oil of
%   gbd.cad.oil.supply. The test tc is left incomplete where the architecture has no part plan.
%
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, code) && startsWith(code, 'kept_')
    s = load(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'oil', ['plan_' extractAfter(code, 'kept_') '.mat']));
    kept(code) = {gbd.cad.oil.system(s.P, s.lube), s.P, s.lube, []};
elseif ~isKey(kept, code)
    if endsWith(code, 's')
        res = sized(code(1:end - 1));
    elseif startsWith(code, 'pt6a')                        % its first stage has no bearing on its carrier
        res = gbd.run(todayMaterials(gbd.accept.inputsOf(code)));
    elseif endsWith(code, 'p')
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

function res = sized(code)
if startsWith(code, 'pt6a')
    res = gbd.run(todayMaterials(gbd.accept.inputsOf(code)));
else
    res = designCase(code);
end
if strcmp(code, 'M1')
    res = gbd.calc.housingfea.withWalls(res, [5 7.5 9 11 10.5 5 10 10 7]);
    res.detail.ribs.n = 12;
    [res.detail.coupling, res.detail.mount] = deal('diaphragm', 'straddle');
else
    res.detail = jsondecode(fileread(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'oil', ['sized_' code '.json'])));
end
end
