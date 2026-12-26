function html = chapterTitle(name, ctx)
%CHAPTERTITLE The title of a chapter as HTML, in the language of the context.
%   html = chapterTitle(name, ctx) reads the first heading of the chapter, the title of
%   the tool for a chapter that begins with its placeholder.

B = gbman.blocks(fullfile(ctx.root, ctx.lang, [name '.md']));
if isempty(B) || ~strcmp(B(1).type, 'heading') || B(1).level ~= 1
    error('gbman:format', '%s/%s.md:1: a chapter begins with its title, # ....', ctx.lang, name);
end
ctx.chapter = name;
html = regexprep(inlineHtml(B(1).text, ctx), '</?(a|b)(\s[^>]*)?>', '');
end
