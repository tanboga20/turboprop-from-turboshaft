function r = checkPdf(file)
%CHECKPDF Whether a file is a whole PDF, and how many pages it has.
%   r = gbd.report.checkPdf(file) looks at the bytes of the file:
%     ok       true when it begins with %PDF-, its last kilobyte holds %%EOF and it has at
%              least one page
%     pages    the number of its page objects (/Type /Page); NaN when they are not readable,
%              as in a file that keeps its objects compressed (then ok is judged without them)
%     why_tr, why_en   why ok is false or pages is not known, '' otherwise
%   No error for a file that is missing or no PDF: r says so.

r = struct('ok', false, 'pages', NaN, 'why_tr', '', 'why_en', '');
fid = fopen(char(file), 'r');
if fid < 0
    r = because(r, 'missing');
    return
end
bytes = fread(fid, [1 Inf], 'uint8=>char');
fclose(fid);
if ~startsWith(bytes, '%PDF-')
    r = because(r, 'head');
    return
elseif ~contains(bytes(max(1, end - 1023):end), '%%EOF')
    r = because(r, 'end');
    return
end
r.pages = numel(regexp(bytes, '/Type\s*/Page(?![A-Za-z])'));
r.ok = r.pages > 0;
if ~r.ok && contains(bytes, '/ObjStm')
    r.ok = true;
    r.pages = NaN;
    r = because(r, 'packed');
elseif ~r.ok
    r = because(r, 'no_page');
end
end

function r = because(r, id)
t = gbd.calc.shared.say(['readback_pdf_' id]);
[r.why_tr, r.why_en] = t{:};
end
