function found = notationLeaks(txt)
%NOTATIONLEAKS The symbols with an underscore and the Inf a user text shows, which it must not.
%   found = notationLeaks(txt) lists, in order, what txt (a plain text a user reads; an
%   HTML part goes through textOf first) shows against the notation of the app, {} when
%   nothing:
%     - each word with an underscore: a symbol in its source form (S_H, n_f, z_s,
%       S_{H,min}) where the reader must see S<sub>H</sub> in HTML or SH in plain text
%       (gbd.ui.sym), or an id;
%     - each Inf or -Inf: an infinite value reads ∞ with its reason (gbd.ui.valueText);
%     - each ∞ without its reason: an ∞ reads '∞ (yük yok)' or '∞ h (no load)', a
%       cause of the dictionary (value_cause_*, in either language) in parentheses after
%       it and its unit, or stands itself in parentheses inside a reason ('değer
%       sınırsız (∞)'); '∞ (SH)' is a leak.
%   A web address is no symbol, nor is a file citation (gbd.ui.citationPattern: a file
%   with its extension, rgb_layout.m:48, tooth_sets.m, which an HTML page sets in code
%   font; NotationTest allows one of the earlier T700 study only in a source column or
%   line, earlierCitations): their underscores are left
%   out. A library or example id (study_t700, ct7_9) is a word with an underscore, so a
%   leak. Any text in either
%   language can be checked, a dictionary row as well as what a page shows.
%   NotationTest checks the calculator tools and the design side with it.
%
%   Shared helper of the tests (not a test itself).

txt = regexprep(char(txt), 'https?://\S+', '');
txt = regexprep(txt, gbd.ui.citationPattern(), '');
causes = {};
for key = {'value_cause_zero_load', 'value_cause_unbounded'}
    for lang = {'tr', 'en'}
        causes{end + 1} = regexptranslate('escape', gbd.ui.str(key{1}, lang{1})); %#ok<AGROW>
    end
end
found = regexp(txt, ['\S*_\S*|(?<![A-Za-z])-?Inf(?![A-Za-z])|' ...
    '(?<!\()-?∞(?!\)|\]?(\s[^\s()]+)?\s\((' strjoin(causes, '|') ')\))'], 'match');
end
