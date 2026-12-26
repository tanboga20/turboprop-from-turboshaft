function why = badNumber(RB, item, name)
%BADNUMBER Why a number of a report (gbd.cad.readback) is not known, {tr, en}: it is written
%   in another format, or absent. item is that of the row, name its name, '' for any.

why = gbd.calc.shared.say('cadcompare_no_row');
for b = RB.bad
    if strcmp(b.item, item) && (isempty(name) || strcmp(b.name, name))
        why = gbd.calc.shared.say('cadcompare_number_format', b.text);
    end
end
end
