function why = causeText(cause, lang)
%CAUSETEXT Why a search for a goal left a design out, in words.
%   why = gbd.goal.causeText(cause, lang): cause as the log of gbd.goal.search names it: a condition, what
%   could not be built or sized, or a criterion of the full check; one of a planetary stage with the
%   stage behind it. The rows goalpage_cause_* of data/strings/goalpage.csv.

in = regexp(cause, '^stage(\d*)_(\w+)$', 'tokens', 'once');
D = gbd.ui.str(lang);
row = cause;
if ~isempty(in)                             % a check of one planetary stage
    row = in{2};
end
if isfield(D, ['goalpage_cause_' row])
    why = D.(['goalpage_cause_' row]);
else
    why = sprintf(D.goalpage_cause_other, nameOf(cause, lang));
end
if ~isempty(in) && ~isempty(in{1})
    why = sprintf('%s (%s)', why, gbd.arch.entries.stageName(in{1}, lang, 'loc'));
end
end

function s = nameOf(cause, lang)
% The words of a check of the full check or of the sizing; the word itself for another one.
s = strrep(cause, '_', ' ');
k = gbd.audit.criteria();
at = strcmp({k.id}, cause);
if any(at)
    s = k(at).(['name_' lang]);
    return
end
D = gbd.ui.str(lang);
row = ['cause_' regexprep(cause, '^stage\d+_', '')];
if isfield(D, row)
    s = D.(row);
end
end
