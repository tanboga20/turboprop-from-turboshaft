function row = numberRow(RB, partNo)
%NUMBERROW The check row number of a report (gbd.cad.readback): the document bears the number
%   partNo, letters outside ASCII read as '?'.

label = gbd.calc.shared.say('cadcompare_number');
plan = regexprep(partNo, '[^ -~]', '?');
if isempty(RB.partNumber)
    [state, why] = deal('not_evaluated', gbd.calc.shared.say('cadcompare_no_row'));
elseif strcmp(RB.partNumber, plan)
    [state, why] = deal('pass', {'', ''});
else
    [state, why] = deal('finding', gbd.calc.shared.say('cadcompare_number_differs', RB.partNumber, plan));
end
row = gbd.calc.check('number', label, state, NaN, NaN, '', why);
end
