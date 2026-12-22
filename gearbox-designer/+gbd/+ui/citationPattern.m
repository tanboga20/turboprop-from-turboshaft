function p = citationPattern()
%CITATIONPATTERN The regular expression of a file citation in a text a reader sees.
%   p = gbd.ui.citationPattern() matches a reference that a text keeps as written (in
%   code font where it is HTML, gbd.ui.prose), as no symbol and no id:
%     - a file with its extension, optionally its folder and its lines: rgb_layout.m:48,
%       calc/rgb_sizing/iso6336_lite.m:49-51, docs/final_report_tr.pdf, run_step28.m,
%       step36_reference.py:87, or a group of files, campbell_*.png.
%   A file of the earlier T700 study whose name holds an underscore is cited so only in
%   a source column or a source line; any other text names it in words
%   (gbd.report.citationWords). A name of code without its file (a script of the earlier project, a field of its
%   inputs, a call) is no citation: the trace names it by its file
%   (gbd.report.sourceText: rgb_inputs.s0_min reads rgb_inputs.m). A Turkish suffix
%   after an apostrophe (rgb_layout.m'deki) is not part of the citation. The guard of
%   the tests (notationLeaks) leaves the citations out.

p = ['(?<![\w./*-])([\w./*-]*[\w*]\.(m|pdf|csv|json|txt|mat|png|py|bat)(:\d+([-–]\d+)?)?)(?![\w])'];
end
