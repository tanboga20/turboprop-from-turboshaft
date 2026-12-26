function [how, why] = toPrinter(W, printer, file)
%TOPRINTER A page sent to a printer at true size.
%   [how, why] = gbd.sketch.out.toPrinter(W, printer), W of gbd.sketch.out.page and printer one
%   of gbd.sketch.out.printers, prints one sheet with the printer's own settings. how is
%     'printed'     it was sent
%     'no_paper'    the printer has no paper of the size of W; nothing was printed. A smaller
%                   paper would change the scale or cut the drawing
%     'failed'      Windows did not print; why says the reason
%   [how, why] = gbd.sketch.out.toPrinter(W, printer, file) tells a printer that writes a file
%   where to put it (Microsoft Print to PDF, which else asks for it in a window of its own).
%
%   There is no printer window of Windows here on purpose: it belongs to another process and
%   can open behind the app, which then seems to hang. The page offers the printers instead.
%   The drawing goes to the printer in millimetres (gbd.sketch.out.draw). The sheet is asked
%   for by its size, in hundredths of an inch as Windows counts, two of them give or take.

NET.addAssembly('System.Drawing');
why = '';
job = System.Drawing.Printing.PrintDocument();
done = onCleanup(@() job.Dispose());
if ~isempty(W.title)
    job.DocumentName = W.title;
end
job.PrinterSettings.PrinterName = printer;
if ~job.PrinterSettings.IsValid
    [how, why] = deal('failed', char(printer));
    return
end
if nargin > 2
    job.PrinterSettings.PrintToFile = true;
    job.PrinterSettings.PrintFileName = file;
end
want = sort(W.size) / 25.4 * 100;
sizes = job.PrinterSettings.PaperSizes;
paper = [];
for k = 0:sizes.Count - 1
    one = sizes.Item(k);
    if isempty(paper) && all(abs(sort(double([one.Width, one.Height])) - want) <= 2)
        paper = one;
    end
end
if isempty(paper)
    how = 'no_paper';
    return
end
job.DefaultPageSettings.PaperSize = paper;
job.DefaultPageSettings.Landscape = W.size(1) > W.size(2);
job.OriginAtMargins = false;
job.PrintController = System.Drawing.Printing.StandardPrintController();
fault = [];
listener = addlistener(job, 'PrintPage', @onPage);
try
    job.Print();
catch fault
end
delete(listener);
if isempty(fault)
    how = 'printed';
else
    [how, why] = deal('failed', fault.message);
end

    function onPage(~, e)
        try
            edge = [double(e.PageSettings.HardMarginX), double(e.PageSettings.HardMarginY)] * 0.254;
            gbd.sketch.out.draw(e.Graphics, W, edge);
        catch fault
            e.Cancel = true;
        end
        e.HasMorePages = false;
    end
end
