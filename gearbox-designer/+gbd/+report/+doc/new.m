function B = new(id, title, opts)
%NEW An empty report document: nine sections in their fixed order.
%   B = gbd.report.doc.new(id, title)     id a MATLAB name, title {tr, en}
%   B = gbd.report.doc.new(..., 'Kicker', {tr, en}, 'Foot', {tr, en})
%
%   Every report of the app is such a document: gbd.report.doc.add puts blocks into it,
%   gbd.report.doc.html writes it as one page in either language, gbd.report.printPdf
%   prints that page. Both languages are in the same document. B has the fields
%     id, title_tr, title_en
%     kicker_tr, kicker_en   the small line above the title (doc_kicker by default)
%     foot_tr, foot_en       the line at the foot of every printed page (doc_foot)
%     lead       the blocks under the title, before the first section: the short answer
%     appendix   the blocks after the last section: details most readers can leave out; no
%                appendix without a block
%     sections   1x9 struct array: id, title_tr, title_en, why_tr, why_en, blocks. The ids
%                are purpose, inputs, method, results, figures, checks, actions, limits and
%                sources. why says why a section without a block is empty
%     parts      documents joined into this one (gbd.report.doc.join), {} for none
%   A block comes from gbd.report.doc.text, table, formula, figure or check.
%   gbd.report.doc.validate checks a document.

arguments
    id {mustBeTextScalar}
    title (1, 2) cell
    opts.Kicker = both('doc_kicker')
    opts.Foot = both('doc_foot')
end
ids = {'purpose', 'inputs', 'method', 'results', 'figures', 'checks', 'actions', 'limits', 'sources'};
name = @(prefix, lang) cellfun(@(s) gbd.ui.str([prefix s], lang), ids, 'UniformOutput', false);
sections = struct('id', ids, 'title_tr', name('doc_sec_', 'tr'), 'title_en', name('doc_sec_', 'en'), ...
    'why_tr', name('doc_none_', 'tr'), 'why_en', name('doc_none_', 'en'), 'blocks', {{}});
B = struct('id', char(id), 'title_tr', title{1}, 'title_en', title{2}, 'kicker_tr', opts.Kicker{1}, ...
    'kicker_en', opts.Kicker{2}, 'foot_tr', opts.Foot{1}, 'foot_en', opts.Foot{2}, 'lead', {{}}, ...
    'sections', sections, 'appendix', {{}}, 'parts', {{}});
end

function t = both(key)
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end
