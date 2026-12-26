function names = printers()
%PRINTERS The printers of this computer, the default one first.
%   names = gbd.sketch.out.printers() is a row of names, {} when there is none.

NET.addAssembly('System.Drawing');
all1 = System.Drawing.Printing.PrinterSettings.InstalledPrinters;
names = cell(1, all1.Count);
for k = 1:numel(names)
    names{k} = char(all1.Item(k - 1));
end
first = strcmp(names, char(System.Drawing.Printing.PrinterSettings().PrinterName));
names = [names(first), names(~first)];
end
