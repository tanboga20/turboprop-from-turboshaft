function found = notationLeaks(txt)
%NOTATIONLEAKS The symbols with an underscore and the Inf a user text shows, which it must not.
%   found = notationLeaks(txt) lists, in order, what txt (a plain text a user reads; an
%   HTML part goes through textOf first) shows against the notation of the app, {} when
%   nothing:
%     - each word with an underscore: a symbol in its source form (S_H, n_f, z_s,
%       S_{H,min}) where the reader must see S<sub>H</sub> in HTML or SH in plain text
%       (gbd.ui.sym), or an id;
%     - each Inf or -Inf: an infinite value reads ∞ with its reason (gbd.ui.valueText);
%     - each ∞ without its reason: an ∞ reads '∞ (yük sıfır)' or '∞ h (zero load)', its
%       reason in parentheses after it and its unit, or stands itself in parentheses
%       inside a reason ('değer sınırsız (∞)').
%   A web address is no symbol: its underscores are left out. Any text in either
%   language can be checked, a dictionary row as well as what a page shows.
%   NotationTest checks the calculator tools with it.
%
%   Shared helper of the tests (not a test itself).

txt = regexprep(char(txt), 'https?://\S+', '');
found = regexp(txt, ['\S*_\S*|(?<![A-Za-z])-?Inf(?![A-Za-z])|' ...
    '(?<!\()-?∞(?!\)|\]?(\s[^\s()]+)?\s\()'], 'match');
end
