function b = figure(source, title, note)
%FIGURE A drawing of a report document.
%   b = gbd.report.doc.figure(source)
%   b = gbd.report.doc.figure(source, {tr, en}, {tr, en})
%     source  a drawing function @(ax, lang) that may return its title, as the drawings of
%             a calculator are (gbd.calc.validateOut), the path of a PNG or JPEG file, or a
%             function @(lang) that writes such a file and gives its path; the file is read
%             and deleted
%     title   the title under the drawing; without one that of the drawing function
%     note    what the drawing shows, in a sentence under it
%   A drawing that fails leaves a line that names it in its place; the rest of the report
%   is written.

arguments
    source
    title (1, 2) cell = {'', ''}
    note (1, 2) cell = {'', ''}
end
b = struct('kind', 'figure', 'source', {source}, 'title_tr', title{1}, 'title_en', title{2}, ...
    'note_tr', note{1}, 'note_en', note{2});
end
