function r = maintenanceStep(C)
%MAINTENANCESTEP The maintenance plan of the design, its handbook and its workbook, read back.
%   The period of the overhaul, the handbook, the workbook and, where the temperatures of the
%   parts could not be calculated, that they are missing are the entries. The value is the plan
%   (gbd.maint.plan).

say = @gbd.calc.shared.say;
M = gbd.maint.plan(C.got.design);
reason = {M.period.reason_tr, M.period.reason_en};
if isnan(M.period.value)
    items = gbd.accept.item(say('accept_maint_period'), 'not_evaluated', reason);
else
    items = gbd.accept.item(say('accept_maint_period'), 'ok', gbd.maint.whenText(M.period));
end
files = gbd.maint.write(C.folder, M, C.lang);
if ~isempty(files.why)
    items(end + 1) = pdfItem(say('maintdoc_title'), files.why);
end
back = gbd.maint.readBack(files, M, C.lang);
states = {'error', 'ok'};
text = {back.why_tr, back.why_en};
if back.ok
    text = say('accept_maint_open', numel(M.unknowns));
end
items(end + 1) = gbd.accept.item(say('accept_maint_files'), states{1 + back.ok}, text);
if ~isempty(M.failure)
    u = M.unknowns(strcmp({M.unknowns.id}, 'temps'));
    items(end + 1) = gbd.accept.item(say('accept_maint_temps'), 'not_evaluated', {u.text_tr, u.text_en});
end
made = {files.pdf, files.html, files.xlsx};
r = gbd.accept.outcome(items, [], M, made(~cellfun(@isempty, made)));
end
