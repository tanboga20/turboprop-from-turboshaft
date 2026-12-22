function t = whenText(i)
%WHENTEXT When a job is due, in a few words.
%   t = gbd.maint.whenText(i), i of gbd.maint.interval, is {tr, en}: 'every 1,510 hours' for a
%   number, the event for a job that waits for one, 'not known' otherwise. The reason stands in
%   i itself.

switch i.basis
    case {'computed', 'input'}
        t = gbd.calc.shared.say('maintdoc_when_hours', hours(i.value));
    case 'published'
        t = gbd.calc.shared.say('maintdoc_when_range', hours(i.value), hours(i.value_hi));
    case 'condition'
        t = {i.reason_tr, i.reason_en};
    otherwise
        t = gbd.calc.shared.say('maintdoc_when_none');
end
end

function t = hours(x)
t = {gbd.ui.fmt(x, 'tr'), gbd.ui.fmt(x, 'en')};
end
