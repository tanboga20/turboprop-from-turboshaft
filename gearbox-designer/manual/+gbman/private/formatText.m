function s = formatText(s)
%FORMATTEXT A dictionary text as a reader sees it: %s, %d and the like as …, %% as %.

if ~isempty(regexp(s, '%[-+0-9.]*[sdfg]|%%', 'once'))
    s = regexprep(s, '%[-+0-9.]*[sdfg]', char(8230));
    s = strrep(s, '%%', '%');
end
end
