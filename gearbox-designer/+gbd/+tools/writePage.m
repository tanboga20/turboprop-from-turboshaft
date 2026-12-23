function r = writePage(P, ctx, kind, place)
%WRITEPAGE What a page shows written to a file: its full report or all its data.
%   r = gbd.tools.writePage(P, ctx, kind)
%   r = gbd.tools.writePage(P, ctx, kind, place)
%   for the page P (gbd.tools.Page) in the language of its context ctx. kind is
%     'pdf'     the full report (document(P)) printed to a PDF by the context (printPdf);
%               when it cannot be, the same page as HTML beside it, and the message says why
%     'excel'   all the data (datasets(P), gbd.report.writeData) as one workbook
%     'csv'     the same data as CSV files, one per table, with those too long for a workbook
%               (a whole finite element mesh), in the folder CSV of a folder named after
%               the tool
%   place is the file, for 'csv' the folder to write into; without it the context asks:
%   askSaveFile with the title of the tool as the name, chooseOutputFolder for 'csv'.
%   r has the fields
%     file   what was written: the PDF, the HTML in its place, the workbook or the folder of
%            the CSV files; '' when nothing was
%     ok     whether that is what was asked for
%     text   @(lang) the message, [] when the user gave up
%     tone   'ok', 'info' (written, but not as asked) or 'error'
%   A page that has nothing to write (exportWhy(P)) says so and writes nothing. Nothing is
%   thrown: an error is the message, an unexpected one goes to reportError too.

arguments
    P
    ctx
    kind {mustBeMember(kind, {'pdf', 'excel', 'csv'})}
    place = ''
end
r = struct('file', '', 'ok', false, 'text', [], 'tone', 'error');
why = exportWhy(P);
if ~isempty(why)
    r.text = @(l) gbd.ui.str(why, l);
    return
end
lang = language(ctx);
name = titles(P);
name = gbd.tools.fileName(name{1 + strcmp(lang, 'en')}, lang);
try
    if isempty(place)
        place = ask(ctx, kind, name);
    end
catch err
    r.text = @(l) sprintf(gbd.ui.str('export_ask_failed', l), err.message);
    reportError(ctx, err);
    return
end
if isempty(place)
    return
end
try
    place = char(place);
    switch kind
        case 'pdf'
            r = printed(P, ctx, place, lang, r);
        case 'excel'
            [folder, base] = fileparts(place);
            place = fullfile(folder, [base '.xlsx']);
            gbd.report.writeData(folder, datasets(P), lang, 'Name', base, 'Csv', false);
            r = written(r, place);
        case 'csv'
            place = fullfile(place, name);
            if ~isfolder(place) && ~mkdir(place)
                error('gbd:io:write', 'No folder %s.', place);
            end
            w = gbd.report.writeData(place, datasets(P), lang, 'Excel', false, 'Full', true);
            r = written(r, w.folder);
    end
catch err
    r.file = '';
    if strcmp(err.identifier, 'gbd:io:write')
        r.text = @(l) sprintf(gbd.ui.str('export_write_failed', l), place);
    else
        r.text = @(l) sprintf(gbd.ui.str('export_error', l), err.message);
        reportError(ctx, err);
    end
end
end

function place = ask(ctx, kind, name)
% The file, or for the CSV files the folder, asked of the user; '' when given up.
switch kind
    case 'pdf'
        place = askSaveFile(ctx, '.pdf', [name '.pdf']);
    case 'excel'
        place = askSaveFile(ctx, '.xlsx', [name '.xlsx']);
    otherwise
        place = chooseOutputFolder(ctx);
end
end

function r = printed(P, ctx, pdf, lang, r)
% The report printed to pdf, or its HTML beside it.
old = isfile(pdf);                                  % before the print, as it may leave a file
page = [tempname '.html'];
cleaner = onCleanup(@() deleteIfThere(page));
html = gbd.report.doc.html(document(P), lang);
gbd.io.writeAtomic(page, html);
[ok, why] = printPdf(ctx, page, pdf);
if ok
    r = written(r, pdf);
    return
end
[folder, name] = fileparts(pdf);
file = fullfile(folder, [name '.html']);
gbd.io.writeAtomic(file, html);
if ~any(strcmp(why, {'no_edge', 'timeout', 'failed'}))
    why = 'failed';
end
[r.file, r.tone] = deal(file, 'info');
r.text = @(l) sprintf(gbd.ui.str(['export_pdf_' why], l), file);
if old                                              % the PDF there is an earlier one
    r.text = @(l) [sprintf(gbd.ui.str(['export_pdf_' why], l), file) ' ' ...
        sprintf(gbd.ui.str('export_pdf_old_kept', l), pdf)];
end
end

function r = written(r, file)
[r.file, r.ok, r.tone] = deal(file, true, 'ok');
r.text = @(l) sprintf(gbd.ui.str('export_written', l), file);
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end
