function t = calcSource(source)
%CALCSOURCE The source of a result row in both languages, for a reader without the app.
%   t = calcSource(source) is {tr, en}: another calculator of the app, which the code names
%   gbd.calc.<name>, by the title of its tool; a file of its code (planet_stage.m)
%   and a data file of the app (data/oils.csv) in words, and a method of the app itself
%   (GearboxDesigner) as such; any other source as it is. Shared by gbd.report.calcDocument and
%   calcDatasets.

t = {source, source};
langs = {'tr', 'en'};
C = [];
for j = 1:2
    t{j} = regexprep(t{j}, 'GearboxDesigner', gbd.ui.str('calcdoc_source_app', langs{j}));
    for name = reshape(unique(regexp(source, '(?<=gbd\.calc\.)[a-z]+', 'match')), 1, [])
        if isempty(C)
            C = gbd.tools.catalog('All');
        end
        tool = C(endsWith({C.id}, ['.' name{1}]));
        if ~isempty(tool)
            t{j} = regexprep(t{j}, ['gbd\.calc\.' name{1} '(\.\w+)*'], ...
                regexptranslate('escape', sprintf(gbd.ui.str('calcdoc_source_tool', langs{j}), tool(1).(['title_' langs{j}]))));
        end
    end
    t{j} = regexprep(t{j}, '(?<![\w.])\w+\.m(?!\w)', gbd.ui.str('calcdoc_source_file', langs{j}));
    t{j} = regexprep(t{j}, 'data/\w+\.csv', gbd.ui.str('calcdoc_source_data', langs{j}));
end
end
