function r = bomStep(C)
%BOMSTEP The bill of materials in both languages, as Excel and CSV, read back.

say = @gbd.calc.shared.say;
P = C.got.cad_plan;
items = gbd.accept.item();
files = {};
for lang = {'tr', 'en'}
    [T, S] = gbd.cad.bom(P, [], lang{1});
    F = gbd.cad.writeBom(T, S, C.folder, ['parca-listesi-' lang{1}], lang{1});
    for f = {F.xlsx, F.csv}
        files{end + 1} = f{1}; %#ok<AGROW>
        [~, name, ext] = fileparts(f{1});
        R = gbd.cad.readBom(f{1});
        same = height(R) == height(T) && isequal(R.part_no, string(T.part_no)) ...
            && isequal(R.qty, T.qty) && closeTo(R.mass_total_kg, T.mass_total_kg);
        items(end + 1) = readItem([name ext], same); %#ok<AGROW>
    end
    if strcmp(lang{1}, C.lang) && isnan(S.cad_kg)
        items(end + 1) = gbd.accept.item(say('accept_plan_mass'), 'not_evaluated', ...
            {S.cad_reason_tr, S.cad_reason_en}); %#ok<AGROW>
    end
end
r = gbd.accept.outcome(items, [], [], files);
end
