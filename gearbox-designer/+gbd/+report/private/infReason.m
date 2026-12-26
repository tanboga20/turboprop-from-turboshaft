function s = infReason(v, lang, cause)
%INFREASON The reason after a number of the report that is infinite: ' (yük yok)'.
%   s = infReason(v, lang, cause) is ' (<reason>)' when v (a number or an array) holds an
%   infinite value, written by numHtml as a bare ∞ or -∞, and '' otherwise. The reason is
%   that of gbd.ui.valueText in lang for cause ('zero_load' or 'unbounded', as
%   gbd.ui.causeOf gives it; a -∞ always reads unbounded), so an ∞ of the trace and the
%   report never stands without it. Used by gbd.report.entryHtml and
%   gbd.report.writeHtml after valueHtml and numHtml.

s = '';
if isnumeric(v) && any(isinf(v(:)))
    s = regexp(gbd.ui.valueText(double(v), lang, 'Cause', cause), ' \([^()]*\)$', 'match', 'once');
end
end
