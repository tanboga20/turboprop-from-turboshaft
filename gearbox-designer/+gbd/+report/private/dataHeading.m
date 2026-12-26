function s = dataHeading(d, lang)
%DATAHEADING The line at the top of the sheet of a data set: its calculation and its title.
%   s = dataHeading(d, lang) is 'Mil: Sonuçlar' for the data set d (gbd.report.dataset)
%   with a tool, its title alone without one. Shared by gbd.report.writeData and
%   gbd.report.readData.

s = d.(['title_' lang]);
tool = d.(['tool_' lang]);
if ~isempty(tool)
    s = [tool ': ' s];
end
end
