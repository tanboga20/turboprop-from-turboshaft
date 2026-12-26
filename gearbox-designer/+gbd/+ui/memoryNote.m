function s = memoryNote(lang, free)
%MEMORYNOTE What the reader is told before the housing is solved on a computer with little free memory.
%   s = gbd.ui.memoryNote(lang) is a cell with the text in 'tr' or 'en', and an empty cell where one solution
%   (gbd.calc.housingfea.solverMemory) fits into the free memory or nobody knows how much is free.
%   s = gbd.ui.memoryNote(lang, free) takes free [MB] as the free memory.

if nargin < 2
    free = gbd.calc.shared.freeMemory();
end
needs = gbd.calc.housingfea.solverMemory();
s = {};
if free < needs
    gb = @(mb) gbd.ui.fmt(round(mb / 1024, 1), lang);
    s = {sprintf(gbd.ui.str('ladder_memory', lang), gb(free), gb(needs))};
end
end
