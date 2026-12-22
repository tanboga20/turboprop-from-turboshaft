function t = referenceOf(e, ids)
%REFERENCEOF The source of a step of a design, {tr, en}, for a reader without the app: the
%   earlier project it may name in words, without the numbers of its chapters, and each once.
t = both(@(lang) once(regexprep(gbd.ui.prose(gbd.report.sourceText(e.(['reference_' lang]), lang, ids), 'plain'), ...
    'turboprop-from-turboshaft[^;]*', gbd.ui.str('calcdoc_source_earlier', lang))));
end

function s = once(s)
% The sources of a step, each once.
s = strjoin(unique(strsplit(s, '; '), 'stable'), '; ');
end
