function B = start(tool, lead, state, purposes)
%START The report of a page, begun: its title, its answer and what it is for.
%   B = start(tool, lead, state, purposes) for the tool of that id (gbd.tools.catalog), the
%   answer lead {tr, en} in the color of state ('' for none) and the texts purposes, a cell
%   of {tr, en}.
C = gbd.tools.catalog('All');
e = C(strcmp({C.id}, tool));
B = gbd.report.doc.new(strrep(tool, '.', '_'), {e.title_tr, e.title_en});
B = gbd.report.doc.add(B, 'lead', gbd.report.doc.text(lead{:}, 'Style', 'big', 'State', state));
for t = purposes
    B = gbd.report.doc.add(B, 'purpose', gbd.report.doc.text(t{1}{:}));
end
end
