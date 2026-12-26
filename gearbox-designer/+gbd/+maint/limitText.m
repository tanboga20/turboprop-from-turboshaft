function [new, limit] = limitText(w)
%LIMITTEXT The size of a new part and its limit as a tool reads them.
%   [new, limit] = gbd.maint.limitText(w), w a row of gbd.maint.wear, are {tr, en}: 'at most
%   0.559 mm', '3.042 to 3.072 mm'. One that is not known: not published for the teeth, as
%   their tolerances are the maker's, not calculated for a spline. Lengths have three
%   decimals, flows two, micrometres none.

say = @gbd.calc.shared.say;
places = {'mm', 3; 'L/min', 2; 'µm', 0};
d = places{strcmp(places(:, 1), w.unit), 2};
size = @(x) {gbd.ui.fmt(x, 'tr', 'Decimals', d), gbd.ui.fmt(x, 'en', 'Decimals', d)};
if strcmp(w.kind, 'spline')
    new = say('maintdoc_new_none');
elseif isnan(w.new_lo)
    new = say('maintdoc_size_open');
elseif w.new_lo == w.new_hi
    new = say('maintdoc_new_one', size(w.new_lo), w.unit);
elseif w.new_lo == 0
    new = say('maintdoc_new_most', size(w.new_hi), w.unit);
else
    new = say('maintdoc_new_range', size(w.new_lo), size(w.new_hi), w.unit);
end
if isnan(w.limit) && any(strcmp(w.kind, {'tooth', 'backlash'}))
    limit = say('maintdoc_size_open');
elseif isnan(w.limit)
    limit = say('maintdoc_limit_open');
else
    limit = say(['maintdoc_limit_' w.sense], size(w.limit), w.unit);
end
end
