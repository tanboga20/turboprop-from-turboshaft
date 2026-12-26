function ok = hasOpenSource(texts, urls, dates)
%HASOPENSOURCE Which rows of a data file say where their value comes from.
%   ok = hasOpenSource(texts, urls, dates) is true for each row whose English source text,
%   web address and day of reading hold together. A row with an address has the day it was
%   read. A row without one has no day, and its text says why there is none: the value is
%   an assumption of the app or was chosen for the example, or the text names a standard or
%   a book, which has no free page.
%
%   Shared helper of the tests (not a test itself).

texts = reshape(string(texts), [], 1);
urls = reshape(fillmissing(string(urls), 'constant', ""), [], 1);
dates = reshape(fillmissing(string(dates), 'constant', ""), [], 1);
linked = urls ~= "";
web = arrayfun(@(u) all(startsWith(strtrim(split(u, "|")), "https://")), urls);
day = ~cellfun(@isempty, regexp(cellstr(dates), '^\d{4}-\d{2}-\d{2}$', 'once'));
why = ~cellfun(@isempty, regexp(cellstr(texts), ['[Aa]ssumption of the app|^app assumption: |' ...
    'chosen for this example|estimate of the app|T700 example, designed in detail|' ...
    'earlier (mass )?model of the app|^one power path|^Mass list of (a|the) design|' ...
    'ISO \d|AGMA \d|Shigley|Springer Handbook'], 'once'));
ok = (linked & web & day) | (~linked & dates == "" & why);
end
