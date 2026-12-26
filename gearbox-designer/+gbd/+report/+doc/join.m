function J = join(id, title, docs, opts)
%JOIN Several report documents as the chapters of one.
%   J = gbd.report.doc.join(id, title, docs)        docs a cell array of documents
%   J = gbd.report.doc.join(..., 'Kicker', {tr, en}, 'Foot', {tr, en})
%   J is a document as gbd.report.doc.new gives one, with docs in its field parts. Its own
%   lead and sections stand before the chapters: gbd.report.doc.html writes the lead, a
%   list of contents, the sections that have a block, then each chapter with its nine
%   sections.

arguments
    id
    title
    docs cell
    opts.Kicker = {}
    opts.Foot = {}
end
given = [fieldnames(opts), struct2cell(opts)].';
given = given(:, ~cellfun(@isempty, given(2, :)));
J = gbd.report.doc.new(id, title, given{:});
J.parts = reshape(docs, 1, []);
end
