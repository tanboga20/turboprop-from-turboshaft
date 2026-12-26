function r = drawingsStep(C)
%DRAWINGSSTEP The drawings of the part plan in both languages and their CATIA scripts.
%   An entry per finding of the sheets and one for each language; the scripts are those of the
%   language of the run. The value is the plan of these drawings (gbd.cad.drawingPlan).

say = @gbd.calc.shared.say;
items = gbd.accept.item();
for lang = {'tr', 'en'}
    D = gbd.cad.drawingPlan(C.got.cad_plan, struct('res', C.got.design, 'lang', lang{1}));
    items(end + 1) = gbd.accept.item(say(['accept_drawings_' lang{1}]), 'ok', ...
        say('accept_drawings_text', numel(D.sheets))); %#ok<AGROW>
    if strcmp(lang{1}, C.lang)
        kept = D;
    end
end
items = [findingItems(kept.findings, say('accept_step_cad_drawings')), items];
[scripts, files] = jobItems(C.got.cad_plan, fullfile(C.folder, 'CATIA'), ...
    struct('products', {{}}, 'drawings', kept, 'lang', C.lang));
r = gbd.accept.outcome([items, scripts], [], kept, files);
end
