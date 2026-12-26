function b = text(tr, en, opts)
%TEXT A paragraph, a heading or a list of a report document.
%   b = gbd.report.doc.text(tr, en)       a paragraph in both languages
%   b = gbd.report.doc.text({tr1, tr2}, {en1, en2})   a list, one item per line
%   b = gbd.report.doc.text(..., 'Style', style, 'State', state)
%     style   'body' (default), 'heading' (a heading inside a section), 'note' (small,
%             grey) or 'big' (the main result)
%     state   'pass', 'finding' or 'not_evaluated': the color of the text; '' for none
%   A symbol in the text is typeset (gbd.ui.prose). b has the kind 'text' with text_tr and
%   text_en, or 'list' with items_tr and items_en, and style and state.

arguments
    tr
    en
    opts.Style {mustBeMember(opts.Style, {'body', 'heading', 'note', 'big'})} = 'body'
    opts.State {mustBeMember(opts.State, {'', 'pass', 'finding', 'not_evaluated'})} = ''
end
if iscell(tr)
    b = struct('kind', 'list', 'items_tr', {reshape(tr, 1, [])}, 'items_en', {reshape(en, 1, [])});
else
    b = struct('kind', 'text', 'text_tr', char(tr), 'text_en', char(en));
end
b.style = char(opts.Style);
b.state = char(opts.State);
end
