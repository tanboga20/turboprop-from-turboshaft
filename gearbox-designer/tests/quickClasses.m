function [quick, unmeasured] = quickClasses(names, times)
%QUICKCLASSES Which tests of a suite belong to the quick stage: those of the short classes.
%   quick = quickClasses(names, times) is true for the tests of names (matlab.unittest
%   names) whose class takes LIMIT seconds or less in all, by times, the lines of
%   tests/durations.csv (see suiteShare): the time of the class and of all its lines, those
%   of tests that are gone too. A class is in the quick stage whole or not at all.
%   [quick, unmeasured] = ... also names the classes that have no time. Nobody knows how
%   long they take, so they are not quick: measure them, run_tests(..., 'Times', file).
%
%   Shared helper of the tests (not a test itself).

LIMIT = 60;             % s, the longest class of the quick stage
seconds = containers.Map();
for line = reshape(regexp(cellstr(times), '^(\w+)(?:/[^;]*)?;([\d.]+)\s*$', 'tokens', 'once'), 1, [])
    if ~isempty(line{1})
        c = line{1}{1};
        if ~isKey(seconds, c), seconds(c) = 0; end
        seconds(c) = seconds(c) + str2double(line{1}{2});
    end
end
[classes, ~, of] = unique(regexp(cellstr(names), '^\w+', 'match', 'once'));
known = isKey(seconds, classes);
short = known;
short(known) = cellfun(@(c) seconds(c) <= LIMIT, classes(known));
quick = reshape(short(of), size(names));
unmeasured = reshape(classes(~known), 1, []);
end
