function r = oilStep(C)
%OILSTEP The oil system that fits the part plan, joined to it, and the scripts of both.
%   An entry per finding of the system, one for the lines and parts, and the script files; the
%   value is the oil system (gbd.cad.oil.system).

say = @gbd.calc.shared.say;
P = C.got.cad_plan;
Y = gbd.cad.oil.system(P, gbd.cad.oil.supply(C.got.design));
Q = gbd.cad.oil.addTo(P, Y);
[items, files] = jobItems(Q, fullfile(C.folder, 'CATIA'), struct('products', {{}}));
items = [findingItems(Y.findings, say('accept_step_cad_oil')), gbd.accept.item(say('accept_step_cad_oil'), ...
    'ok', say('accept_oil_text', numel(Y.branches), numel(Q.parts) - numel(P.parts))), items];
r = gbd.accept.outcome(items, [], Y, files);
end
