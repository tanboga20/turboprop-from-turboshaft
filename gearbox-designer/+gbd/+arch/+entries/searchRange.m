function r = searchRange(x)
%SEARCHRANGE The two ends of a search range, the value of its input row in a trace entry.
%   r = gbd.arch.entries.searchRange(x) is [min(x), max(x)] for the tooth counts (or
%   ratios) x an architecture searches, as the entry teeth.rules shows them.

r = [min(x), max(x)];
end
