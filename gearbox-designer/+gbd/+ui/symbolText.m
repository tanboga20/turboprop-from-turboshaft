function s = symbolText(tex)
%SYMBOLTEXT A symbol as plain text, for a table cell, a copied line or a file.
%   s = gbd.ui.symbolText(tex) is gbd.ui.sym(tex, 'plain'): the symbol tex (a TeX
%   symbol, a trace symbol or a parameter id) in the plain form of ISO 6336, without
%   markup and without underscore: Greek letters as characters, a subscript run on
%   with a comma kept between its groups, the digits of a superscript as their small
%   characters (\tau_{eq}: τeq, S_{H,min}: SH,min, d_2: d2, x^2: x²); '' for ''.
%   The tool pages show their symbols in their tables with it, and the calculation
%   sheet of a tool (gbd.report.calcSheet: its CSV and its Excel sheet) writes them
%   with it, so the screen and the files show a symbol the same way.

s = gbd.ui.sym(tex, 'plain');
end
