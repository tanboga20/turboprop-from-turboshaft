function html = uiHtml(key, ctx)
%UIHTML A text of the app's dictionary as HTML, the parts the app fills as an ellipsis.

if ~isvarname(key) || ~isfield(ctx.words, key)
    error('gbman:placeholder', 'the dictionary of the app has no text %s', key);
end
html = gbd.ui.prose(formatText(ctx.words.(key)), 'html');
end
