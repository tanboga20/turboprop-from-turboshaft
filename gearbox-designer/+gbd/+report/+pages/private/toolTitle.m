function t = toolTitle(id)
%TOOLTITLE The title of a tool of the catalog in both languages.
C = gbd.tools.catalog('All');
e = C(strcmp({C.id}, id));
t = {e.title_tr, e.title_en};
end
