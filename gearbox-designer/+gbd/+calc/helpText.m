function s = helpText(tool, d, lang)
%HELPTEXT What an input of a calculator is, in a sentence or a few; '' when nothing says it.
%   s = gbd.calc.helpText(tool, d, lang) is the explanation in lang, 'tr' or 'en', of the
%   input d (an element of the inputs of gbd.calc.validateSpec) of the tool tool, an id of
%   the catalog ('calc.gearpair'). It is the dictionary row <name>_help_<id> with <name>
%   the part of tool after its dot (gearpair_help_KHb), in the file of the tool,
%   data/strings/<name>.csv: such a row is all a calculator needs. An input that carries
%   the text itself (the optional fields help_tr and help_en) goes before it.
%
%   The text says what the quantity is, where its value is found or how it is chosen and
%   what happens when the field stays empty. The page shows it first in the tooltip of the
%   field, and in full when the button beside the field is pressed (gbd.tools.CalcPage);
%   the source of the value (source_tr, source_en) and the range follow it there.

s = '';
field = ['help_' lang];
if isfield(d, field) && ~isempty(d.(field))
    s = d.(field);
    return
end
name = regexprep(char(tool), '^.*\.', '');
T = gbd.ui.str(lang);
key = [name '_help_' d.id];
if isfield(T, key)
    s = T.(key);
end
end
