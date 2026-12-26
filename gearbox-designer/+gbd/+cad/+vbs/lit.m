function s = lit(text)
%LIT A text as a VBScript string.
%   s = gbd.cad.vbs.lit(text): the text in quotes with every " doubled. Letters stay as they are,
%   as the scripts are UTF-8 files that say so (gbd.cad.vbs.scriptFile). A control character,
%   which a script file cannot hold, becomes a blank.

text = regexprep(char(text), '[\x00-\x1f\x7f]', ' ');
s = ['"' strrep(strrep(text, '"', '""'), ']]>', ']]" & ">') '"'];
end
