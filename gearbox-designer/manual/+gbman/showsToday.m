function tf = showsToday(texts, today)
%SHOWSTODAY Whether a text shows the date of the clock.
%   tf = gbman.showsToday(texts) looks for the date of today as the app writes dates, dd.MM.yyyy
%   and yyyy-MM-dd, in every text of a cell array. A date that belongs to a source does not
%   count: a source read today says so, and says the same tomorrow. Such a date stands in
%   brackets, behind "okuma" or "read", or behind a web address.
%   tf = gbman.showsToday(texts, today) takes another day, a datetime.

if nargin < 2
    today = datetime('now');
end
iso = char(today, 'yyyy-MM-dd');
rest = regexprep(texts, ['(\(|\<okuma\s+|\<read\s+|://\S*,\s*)' iso], '$1');
tf = contains(rest, {char(today, 'dd.MM.yyyy'), iso});
end
