function s = prose(text, mode, lang)
%PROSE A text of the FEA (T700) set as a reader sees it: its symbols typeset, its code as written.
%   s = gbd.fea.prose(text, 'html', lang)    for the captions, methods, states, audit
%                                            notes and reasons of gbd.fea.itemHtml and
%                                            gbd.fea.excludedHtml, in lang 'tr' or 'en'
%   s = gbd.fea.prose(text, 'plain', lang)   the same text as plain text
%
%   The set cites the earlier project's stored results by their variables and scripts
%   (V.bench.Kt2(4), S.ring_valid, in.ring.h_mass, run_step36): each such name stays as
%   written, in code font in HTML, like a file citation (gbd.ui.citationPattern); the
%   rest goes through gbd.ui.prose, which typesets its symbols (K_γ, Kt_n, F_t) in HTML
%   and writes them in their plain form (Kγ, Ktn, Ft) in plain text. A file of the
%   earlier study is named in words (gbd.report.citationWords): its citation belongs
%   to the source notes.

html = strcmp(mode, 'html');
gbd.ui.prose('', mode);                                % gbd:ui:sym for another mode
text = gbd.report.citationWords(text, lang);
code = ['(?<![\w.])(?:(?:[SV]|in|out)\.[A-Za-z_][\w.]*(?:\([^()]*\))?(?:\.[A-Za-z_]\w*(?:\([^()]*\))?)*' ...
    '|run_step\d+\w*)'];
[names, at, to] = regexp(text, code, 'match', 'start', 'end');
parts = cell(1, 2 * numel(names) + 1);
from = 1;
for k = 1:numel(names)
    parts{2 * k - 1} = gbd.ui.prose(text(from:at(k) - 1), mode);
    if html
        parts{2 * k} = ['<code>' gbd.ui.esc(names{k}) '</code>'];
    else
        parts{2 * k} = names{k};
    end
    from = to(k) + 1;
end
parts{end} = gbd.ui.prose(text(from:end), mode);
s = [parts{:}];
end
