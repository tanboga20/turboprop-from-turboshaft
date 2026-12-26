function refuseOwn(texts, days)
%REFUSEOWN Stops a picture that would show something of this computer.
%   refuseOwn(texts, days) is the error gbman:private when a text holds a path of a folder other
%   than the examples of gbman.setups, or the date of one of the days, a
%   datetime array (gbman.showsToday).

for t = reshape(texts, 1, [])
    s = regexprep(t{1}, 'C:\\(Tasarımlar|Designs)\\', '');
    if ~isempty(regexp(s, '(?<![A-Za-z])[A-Za-z]:[\\/](?!/)|\\\\\w|file://', 'once'))
        what = 'a folder';
    elseif any(arrayfun(@(day) gbman.showsToday(s, day), days))
        what = 'the date of today';
    else
        continue
    end
    error('gbman:private', 'The window shows %s of this computer: %s', what, t{1}(1:min(end, 200)));
end
end
