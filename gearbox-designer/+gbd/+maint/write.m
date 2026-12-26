function r = write(folder, M, lang, opts)
%WRITE The maintenance handbook as a PDF and the plan as an Excel workbook.
%   r = gbd.maint.write(folder, M, lang)
%   r = gbd.maint.write(folder, M, lang, 'Pdf', tf, 'Excel', tf, 'Name', name, 'Print', f)
%
%   M of gbd.maint.plan, lang 'tr' or 'en'. Written into folder, which is made when missing:
%     <name>.pdf     the handbook (gbd.maint.document) with bookmarks
%     <name>.xlsx    the sheets of gbd.maint.datasets, the contents first
%   Name is the text maintdoc_file by default.
%   Print is what prints the page, [ok, why] = f(htmlFile, pdfFile); gbd.report.printPdf by
%   default. When it cannot, the handbook stays as a web page, <name>.html.
%   r has the fields pdf, html and xlsx, the files written ('' for none), and why, the reason
%   for the missing PDF as f gives it ('no_edge', 'timeout' or 'failed'; '' for none).
%   gbd.maint.readBack reads both again.
%   Errors: gbd:maint:noDesign without a design, gbd:io:write.

arguments
    folder
    M struct
    lang
    opts.Pdf (1, 1) logical = true
    opts.Excel (1, 1) logical = true
    opts.Name = ''
    opts.Print = @(html, pdf) gbd.report.printPdf(html, pdf, 'Bookmarks', true)
end
r = struct('pdf', '', 'html', '', 'xlsx', '', 'why', '');
folder = char(folder);
if ~isfolder(folder) && ~mkdir(folder)
    error('gbd:io:write', 'Cannot write into %s.', folder);
end
name = char(opts.Name);
if isempty(name)
    name = gbd.ui.str('maintdoc_file', lang);
end
if opts.Pdf
    html = fullfile(folder, [name '.html']);
    gbd.io.writeAtomic(html, gbd.report.doc.html(gbd.maint.document(M), lang));
    pdf = fullfile(folder, [name '.pdf']);
    [ok, r.why] = opts.Print(html, pdf);
    if ok
        r.pdf = pdf;
        delete(html);
    else
        r.html = html;
    end
end
if opts.Excel
    x = gbd.report.writeData(folder, gbd.maint.datasets(M), lang, 'Name', name, 'Title', ...
        gbd.calc.shared.say('maintdoc_book_title'), 'Csv', false);
    r.xlsx = x.file;
end
end
