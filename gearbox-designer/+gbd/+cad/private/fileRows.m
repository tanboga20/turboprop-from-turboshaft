function rows = fileRows(RB)
%FILEROWS The check rows saved and closed of a report (gbd.cad.readback): the file is saved,
%   its document is closed. One left open after saving passes with a note.

rows = gbd.calc.check();
saved = RB.saved.flag;
if isnan(saved)
    why = badNumber(RB, 'saved', '');
    add('saved', 'not_evaluated', why);
    add('closed', 'not_evaluated', why);
    return
elseif saved == 1
    add('saved', 'pass', {'', ''});
else
    add('saved', 'finding', say('cadcompare_not_saved', RB.saved.path));
end
if isnan(RB.closed)
    add('closed', 'not_evaluated', badNumber(RB, 'closed', ''));
elseif RB.closed == 1 && saved == 1
    add('closed', 'pass', {'', ''});
elseif saved == 1
    add('closed', 'pass', say('cadcompare_left_open'));
elseif RB.closed == 1
    add('closed', 'finding', say('cadcompare_closed_unsaved'));
else
    add('closed', 'finding', say('cadcompare_open_unsaved'));
end

    function add(id, state, why)
        rows(end + 1) = gbd.calc.check(id, say(['cadcompare_' id]), state, NaN, NaN, '', why);
    end
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end
