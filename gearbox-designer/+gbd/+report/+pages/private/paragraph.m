function b = paragraph(key, varargin)
%PARAGRAPH A text of the reports of the pages (say) as a paragraph.
t = say(key, varargin{:});
b = gbd.report.doc.text(t{:});
end
