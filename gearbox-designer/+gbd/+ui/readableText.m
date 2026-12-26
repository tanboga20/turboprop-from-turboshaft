function s = readableText(text, lang)
%READABLETEXT A text of the parameter model with each parameter id named by its label.
%   s = gbd.ui.readableText(text, lang) writes text (a reason or a message of the
%   parameter model, gbd.params.Registry, in lang 'tr' or 'en') for a reader: each
%   parameter id of gbd.params.definitions in it as its label (label_tr, label_en), and
%   the value after "id = " of a choice as the name of that choice (gbd.ui.choiceName).
%   An id is found as a whole word, but not as the name of a file (planet_bearing.m).
%   The ids with an underscore are found in both languages; architecture and objective, which are English words too, only in the
%   Turkish text, where they can only be ids. The message of gbd.run for inputs in
%   conflict writes the reasons of the registry with it, as the conflict list of the
%   app (gbd.ui.conflictHtml) writes them with their symbols. The definitions are read
%   once and kept for the MATLAB session ('clear functions' reads them again): the
%   report and the trace call it for every source, note and guide line
%   (gbd.report.sourceText).

persistent cache
if isempty(cache)
    cache = gbd.params.definitions();
end
defs = cache;
ids = {defs.id};
if ~strcmp(lang, 'tr')
    ids = ids(contains(ids, '_'));
end
pattern = ['(?<![\w.])(' strjoin(ids, '|') ')(?!\w|\.m(?!\w))'];
if ~strcmp(lang, 'tr')                      % a plain word as an id: only where a message names an input
    pattern = [pattern '|((?<=[,:-] )|^)architecture(?= = |, |\.)'];
end
[starts, ends] = regexp(text, pattern, 'start', 'end');
parts = {};
pos = 1;
for m = 1:numel(starts)
    if starts(m) < pos                      % part of a choice value already written
        continue
    end
    parts{end + 1} = text(pos:starts(m) - 1); %#ok<AGROW>
    name = text(starts(m):ends(m));
    pos = ends(m) + 1;
    d = defs(strcmp({defs.id}, name));
    parts{end + 1} = d.(['label_' lang]); %#ok<AGROW>
    if strcmp(d.type, 'choice')
        t = regexp(text(pos:end), '^ = (\w+)', 'tokens', 'once');
        if ~isempty(t) && any(strcmp(t{1}, d.choices))
            parts{end + 1} = [' = ' gbd.ui.choiceName(name, t{1}, lang)]; %#ok<AGROW>
            pos = pos + 3 + numel(t{1});
        end
    end
end
parts{end + 1} = text(pos:end);
s = [parts{:}];
end
