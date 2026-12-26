function r = warningsStep(C)
%WARNINGSSTEP The warnings of the design result page, one entry each.

W = gbd.report.designWarnings(C.got.design);
items = gbd.accept.item();
states = struct('error', 'finding', 'warning', 'finding', 'info', 'ok');
for k = 1:numel(W)
    items(end + 1) = gbd.accept.item(gbd.calc.shared.say('accept_warning', k), states.(W(k).severity), ...
        {strtrim([W(k).msg_tr ' ' W(k).action_tr]), strtrim([W(k).msg_en ' ' W(k).action_en])}); %#ok<AGROW>
end
if isempty(items)
    r = gbd.accept.outcome('ok');
else
    r = gbd.accept.outcome(items);
end
end
