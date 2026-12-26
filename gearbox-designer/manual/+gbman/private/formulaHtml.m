function html = formulaHtml(tex, ctx)
%FORMULAHTML A formula drawn by MATLAB's LaTeX interpreter, as an image inside the page.
%   html = formulaHtml(tex, ctx) draws tex (without $) with gbd.report.texImage in lines
%   no wider than the text of the manual, its decimal mark that of the language. Each
%   formula is drawn once per session. With ctx.draw false it is the formula as plain
%   text (gbd.ui.texText); so is, always, a line of a panel that is no LaTeX but words
%   and signs (no command, brace, _ or ^). Error gbman:placeholder for a formula of which
%   nothing would be seen.

persistent drawn
WIDTH = 690;                % widest line, screen pixels
SCALE = 0.95;               % of its size on the screen: 655 pixels, the width of the text
plain = gbd.ui.prose(gbd.ui.texText(tex, ctx.lang), 'plain');
if isempty(regexp(plain, '\w', 'once'))
    error('gbman:placeholder', 'the formula is empty');
end
if ~ctx.draw || isempty(regexp(tex, '[\\{}_^]', 'once'))
    html = ['<div class="formula">' gbd.ui.esc(plain) sprintf('</div>\n')];
    return
end
if isempty(drawn)
    drawn = containers.Map();
end
tex = gbd.ui.texLocal(tex, ctx.lang);
if ~isKey(drawn, tex)
    file = [tempname '.png'];
    remover = onCleanup(@() deleteIfThere(file));
    gbd.report.texImage(tex, file, WIDTH);
    info = imfinfo(file);
    drawn(tex) = sprintf('<div class="formula"><img src="%s" width="%.0f" alt=""></div>\n', dataUri(file), ...
        SCALE * info.Width / 2);
end
html = drawn(tex);
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end
