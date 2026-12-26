function s = candidateText(c, lang, numbers)
%CANDIDATETEXT The state of a candidate of a run in a line of text.
%   s = gbd.report.candidateText(c, lang)            lang is 'tr' or 'en'
%   s = gbd.report.candidateText(c, lang, numbers)   numbers 'lang' (default) or 'point'
%
%   c is a candidate of a run (an element of res.candidates of gbd.run). A candidate the
%   run ranked gives its rank and the mass of its selected design with two decimals
%   (dictionary row sum_rank_value: '2. sırada, kütlesi 52,00 kg'); any other its state
%   (arch_status_<status>) with the reason after it when it has one: 'bu motora uymuyor.
%   <reason>'. The reason is the run's text in lang, whole sentences, in the number format of
%   lang, as the mass is; with numbers 'point' the mass has a decimal point (the summary in the
%   MATLAB script). The summary of an automatic run (gbd.report.summaryText), the section
%   of a candidate in the report (gbd.report.writeHtml) and the comparison of the window
%   (gbd.ui.architectureRows) write the state of a candidate with it.
%   Errors: gbd:ui:lang (lang not 'tr' or 'en'), gbd:report:numbers.

if nargin < 3
    numbers = 'lang';
end
T = gbd.ui.str(lang);
switch char(numbers)
    case 'lang'
        mass = gbd.ui.fmt(c.mass, lang, 'Decimals', 2);
    case 'point'
        mass = sprintf('%.2f', c.mass);
    otherwise
        error('gbd:report:numbers', 'numbers must be ''lang'' or ''point''.');
end
if isinf(c.mass)                            % never Inf: ∞ with its reason
    mass = gbd.ui.valueText(c.mass, lang);
end
if strcmp(c.status, 'ranked') && ~isnan(c.rank)
    s = sprintf(T.sum_rank_value, sprintf('%d', c.rank), mass);
    return
end
s = T.(['arch_status_' c.status]);
reason = gbd.arch.reasonText(c, char(lang));   % the code once
if ~isempty(reason)
    s = sprintf('%s. %s', s, reason);
end
end
