function [RB, rows] = reportRows(file, names)
%REPORTROWS A report of a CATIA script and the check rows that say whether it can be judged.
%   [RB, rows] = reportRows(file, names): file the report, names the ids and numbers by
%   which it may name its part. RB is that of gbd.cad.readback; its complete is false when
%   nothing in it may be judged: no report, one that is cut off, of another part or not
%   readable. rows (gbd.calc.check): 'report', and 'error_<k>' for each failed step.

RB = struct('complete', false, 'errors', []);
why = {};
if ~isfile(file)
    why = say('cadcompare_no_report');
else
    try
        RB = gbd.cad.readback(file);
    catch
        why = say('cadcompare_unreadable');
    end
end
if isempty(why)
    if ~isempty(RB.part) && ~any(strcmp(RB.part, names))
        why = say('cadcompare_other_part', RB.part);
        RB = struct('complete', false, 'errors', []);
    elseif ~RB.complete
        why = say('cadcompare_half');
    elseif ~RB.numberFormatOk
        why = say('cadcompare_number_format', RB.bad(1).text);
    end
end
label = say('cadcompare_report');
if isempty(why)
    rows = gbd.calc.check('report', label, 'pass', NaN, NaN, '', {'', ''});
else
    rows = gbd.calc.check('report', label, 'not_evaluated', NaN, NaN, '', why);
end
for k = 1:numel(RB.errors)
    said = {RB.errors(k).code, RB.errors(k).text};
    said = strjoin(said(~cellfun(@isempty, said)), ', ');
    rows(end + 1) = gbd.calc.check(sprintf('error_%d', k), say('cadcompare_error'), 'finding', NaN, NaN, '', ...
        say('cadcompare_error_at', RB.errors(k).step, said)); %#ok<AGROW>
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
