function B = add(B, section, blocks, why)
%ADD Blocks put at the end of a section of a report document.
%   B = gbd.report.doc.add(B, section, block)      one block
%   B = gbd.report.doc.add(B, section, {b1, b2})   several, in this order
%   B = gbd.report.doc.add(B, section, {}, why)    none, why {tr, en} the reason the
%                                                  section is empty, in place of the
%                                                  general one
%   section is the id of one of the nine sections (gbd.report.doc.new), 'lead', the short
%   answer under the title, or 'appendix', the details after the last section.
%   Error gbd:report:doc for another section.

if ~iscell(blocks)
    blocks = {blocks};
end
if any(strcmp(section, {'lead', 'appendix'}))
    B.(section) = [B.(section), reshape(blocks, 1, [])];
    return
end
k = find(strcmp({B.sections.id}, section), 1);
if isempty(k)
    error('gbd:report:doc', 'A report has no section ''%s''.', char(section));
end
B.sections(k).blocks = [B.sections(k).blocks, reshape(blocks, 1, [])];
if nargin > 3
    [B.sections(k).why_tr, B.sections(k).why_en] = why{:};
end
end
