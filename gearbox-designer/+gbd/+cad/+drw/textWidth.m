function [w, size] = textWidth(s, h)
%TEXTWIDTH The width of a text of a sheet in the font Arial.
%   w = gbd.cad.drw.textWidth(s, h)   the width [mm] of the text s (one line, char or
%     string) whose capital letters are h [mm] high. A character outside the table below
%     counts as wide as the widest letter, W.
%   [w, size] = ...   and the size of the font [mm] that gives capitals of the height h:
%     the size MATLAB asks for (72/25.4 points to the mm), whereas a drawing of CATIA
%     takes the height h itself.
%
%   WIDTHS holds the advance widths and CAPITAL the height of the capitals, both in 1/2048
%   of the font size, as the font file states them (Arial 7.07 of Windows, tables hmtx and
%   OS/2). Texts stand without kerning, which can only make a line shorter.

CAPITAL = 1467;
WIDTHS = {
    391, ''''
    455, 'ijl’‘'
    532, '|'
    569, ' !,./:;I[\]ftİıÎî'
    682, '()-`r·“”²³'
    684, '{}'
    727, '"'
    797, '*'
    819, '°'
    913, 'ε'
    961, '^'
    1024, 'Jcksvxyzçşγλν'
    1124, '±≤≥≈√'
    1139, '#$0123456789?L_abdeghnopquğöüâû–η'
    1140, 'δ'
    1165, 'ρ'
    1178, 'β'
    1180, 'µμ'
    1184, 'α'
    1196, '+<=>~×−'
    1251, 'FTZø'
    1264, 'σ'
    1266, 'Σ'
    1328, 'φ'
    1366, '&ABEKPSVXYŞÂ'
    1368, 'Δ'
    1413, 'π'
    1460, '∞'
    1479, 'CDHNRUwÇÜÛ'
    1531, 'Ω'
    1593, 'GOQĞÖØ'
    1599, 'ω'
    1634, 'Φ'
    1706, 'Mm'
    1821, '%'
    1933, 'W'
    2048, '—…'
    2079, '@'
    };
persistent chars units
if isempty(chars)
    chars = [WIDTHS{:, 2}];
    units = repelem([WIDTHS{:, 1}], cellfun(@numel, WIDTHS(:, 2)).');
end
size = h * 2048 / CAPITAL;
[known, at] = ismember(char(s), chars);
w = size / 2048 * (sum(units(at(known))) + 1933 * nnz(~known));
end
