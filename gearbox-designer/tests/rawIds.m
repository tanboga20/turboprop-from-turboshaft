function found = rawIds(txt, lang)
%RAWIDS The parameter ids and code names a user text shows, which it must not.
%   found = rawIds(txt, lang) lists, in order, each word of txt (a text in lang, 'tr' or
%   'en') that is an id of an input or a derived value of gbd.params.definitions, or the
%   name of the function toLegacyInputs; {} when there is none. The ids are built from
%   the definitions, so that a new parameter is covered too:
%     - an id with an underscore (offset_min_mm, gear_steel, n_prop_rpm) in both
%       languages, as a whole word, but not as a file (planet_bearing.m);
%     - architecture and objective, which are English words too, only in the Turkish
%       text, where they can only be ids;
%     - i_min is left out: it is the symbol of its own parameter, as the guides write
%       it (verifyTraceTexts).
%   verifyTraceTexts checks the texts of the trace with it, MultiRunTest the messages
%   of runs and of conflicts.
%
%   Shared helper of the tests (not a test itself).

defs = gbd.params.definitions();
ids = setdiff({defs.id}, {'i_min'}, 'stable');
if ~strcmp(lang, 'tr')
    ids = ids(contains(ids, '_'));
end
found = regexp(txt, ['(?<![\w.])(' strjoin([ids, {'toLegacyInputs'}], '|') ')(?!\w|\.m(?!\w))'], 'match');
end
