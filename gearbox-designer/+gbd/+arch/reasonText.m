function s = reasonText(c, lang)
%REASONTEXT The reason of a candidate as a list of the candidates writes it after its code.
%   s = gbd.arch.reasonText(c, lang)
%
%   c is a candidate of gbd.run (res.candidates: code, reason_tr, reason_en), lang 'tr'
%   or 'en'. s is its reason in lang without the code it may start with: the message of
%   an architecture run names its architecture first ("M2: 51,785 tooth sets found, ...",
%   gbd.arch.select.causes), and a list writes the code before the reason, so that the
%   line reads "- M2: 51,785 tooth sets found, ..." with the code once. The message of
%   gbd.run, the note of arch.select (gbd.arch.rank), the notes of the report's figures
%   (gbd.report.figures), the candidate text (gbd.report.candidateText), the comparison
%   table (gbd.report.writeHtml) and the free run of a validation (gbd.validate.run)
%   write the reason with it.

s = regexprep(c.(['reason_' lang]), ['^' regexptranslate('escape', c.code) ': '], '');
end
