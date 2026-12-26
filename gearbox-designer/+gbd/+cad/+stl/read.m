function v = read(file)
%READ The triangles of an STL file, binary or ASCII.
%   v = gbd.cad.stl.read(file) is 3x3xn: v(:, k, i) the corner k [x; y; z] of the triangle i,
%   in the unit of the file. The normals of the file are left out, as the order of the corners
%   gives them.
%   Error gbd:cad:stl for a file that is neither: a binary one has 84 bytes and 50 for each of
%   the triangles its header counts, an ASCII one begins with 'solid' and ends with 'endsolid'
%   and has three corners for each facet.
%   Source: 3D Systems, StereoLithography Interface Specification (1989).

fid = fopen(file, 'r', 'ieee-le');
if fid < 0
    fail('The file %s cannot be read.', file);
end
closer = onCleanup(@() fclose(fid));
fseek(fid, 0, 'eof');
bytes = ftell(fid);
fseek(fid, 80, 'bof');
n = double(fread(fid, 1, 'uint32'));
if ~isempty(n) && n > 0 && bytes == 84 + 50 * n
    raw = fread(fid, [50, n], '*uint8');
    v = reshape(double(typecast(reshape(raw(13:48, :), [], 1), 'single')), 3, 3, n);
    return
end
fseek(fid, 0, 'bof');
text = fread(fid, [1, Inf], '*char');
if isempty(regexp(text(1:min(end, 200)), '^\s*solid\s', 'once')) || isempty(regexp(text(max(1, end - 200):end), 'endsolid[^\n]*\s*$', 'once'))
    fail('%s is no whole STL file.', file);
end
facets = numel(strfind(text, 'endfacet'));
at = strfind(text, 'vertex');
x = zeros(3, numel(at));
rows = regexp(text, 'vertex\s+(\S+)\s+(\S+)\s+(\S+)', 'tokens');
if facets == 0 || numel(rows) ~= 3 * facets
    fail('%s does not have three corners for each triangle.', file);
end
rows = vertcat(rows{:}).';
x(:) = sscanf(sprintf('%s ', rows{:}), '%f');
if any(~isfinite(x(:)))
    fail('%s has a corner that is no number.', file);
end
v = reshape(x, 3, 3, facets);
end

function fail(varargin)
error('gbd:cad:stl', varargin{:});
end
