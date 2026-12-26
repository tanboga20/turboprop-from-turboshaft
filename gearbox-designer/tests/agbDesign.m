function [res, P] = agbDesign(name)
%AGBDESIGN A design with its accessory gearbox, made once in a MATLAB session.
%   [res, P] = agbDesign(name): name an engine of the library ('study_t700', 't56_a1', 'ct7_9')
%   or 'M2', the design case of that architecture with the accessories of the PT6A, or 'M0', 'M3'
%   or 'M4', those with the accessories of the T700. res is the gbd.run result with res.agb from a short search (gbd.agb.run), enough for a train and not
%   for the lightest; P its part plan with both gearboxes (gbd.cad.partPlan, option agb).
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, name)
    short = struct('quick', 12, 'careful', 3);
    if strcmp(name, 'M2')
        res = designCase('M2');
        list = gbd.agb.defaults('pt6a_1971');
    elseif any(strcmp(name, {'M0', 'M3', 'M4'}))
        res = designCase(name);
        list = gbd.agb.defaults('study_t700');
    elseif strcmp(name, 'study_t700')
        res = designCase('M1');
        list = gbd.agb.defaults(name);
    else
        res = gbd.run(todayMaterials(gbd.accept.inputsOf(name)));
        assert(res.ok, 'agbDesign: %s gives no design: %s', name, res.message_en);
        list = gbd.agb.defaults(name);
    end
    res.agb = gbd.agb.run(res, gbd.agb.list(list, res), short);
    assert(res.agb.found, 'agbDesign: no accessory gearbox for %s: %s', name, res.agb.msg_en);
    kept(name) = {res, gbd.cad.partPlan(res, struct('agb', true))};
end
c = kept(name);
[res, P] = c{:};
end
