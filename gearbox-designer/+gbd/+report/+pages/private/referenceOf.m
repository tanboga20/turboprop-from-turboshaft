function t = referenceOf(e, ids)
%REFERENCEOF The source of a step of a design, {tr, en}, for a reader without the app: each
%   source once.
t = both(@(lang) once(gbd.ui.prose(gbd.report.sourceText(e.(['reference_' lang]), lang, ids), 'plain')));
end

function s = once(s)
% The sources of a step, each once.
s = strjoin(unique(strsplit(s, '; '), 'stable'), '; ');
end
