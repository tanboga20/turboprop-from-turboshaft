function s = guideItem(text, varargin)
%GUIDEITEM An item of a trace guide: sentences and the relations they explain.
%   s = gbd.trace.guideItem(text, relation, ...)
%
%   s is the text with each relation on a line of its own after it: the form in which
%   gbd.trace.guide holds an item, its first line prose and every further line a
%   relation, which the page and the report set apart.

s = strjoin([{text}, varargin], newline);
end
