function p = citationPattern()
%CITATIONPATTERN The regular expression of a file citation in a text a reader sees.
%   p = gbd.ui.citationPattern() matches a reference that a text keeps as written (in
%   code font where it is HTML, gbd.ui.prose), as no symbol and no id:
%     - a file with its extension, optionally its folder and its lines: rgb_layout.m:48,
%       calc/rgb_sizing/iso6336_lite.m:49-51, docs/final_report_tr.pdf, run_step28.m,
%       step36_reference.py:87, or a group of files, campbell_*.png.
%   No shown text cites a script of the folder sizing: a source column says
%   'assumption of the app' or 'from the calculation: this step' for it
%   (gbd.report.sourceText), any other text names it in words (gbd.report.citationWords).
%   A name of code without its file (a field of its inputs, a call) is no citation.
%   A Turkish suffix after an apostrophe (rgb_layout.m'deki) is not part of the citation.
%   The guard of the tests (notationLeaks) leaves the citations out.

p = ['(?<![\w./*-])([\w./*-]*[\w*]\.(m|pdf|csv|json|txt|mat|png|py|bat)(:\d+([-–]\d+)?)?)(?![\w])'];
end
