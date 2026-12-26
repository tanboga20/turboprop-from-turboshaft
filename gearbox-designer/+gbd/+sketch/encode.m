function text = encode(M)
%ENCODE A drawing as text, for the project file: nothing is lost.
%   text = gbd.sketch.encode(M) is JSON with the fields of the drawing (gbd.sketch.empty) and
%   format, 1; numbers have the digits that give them back exactly. gbd.sketch.decode
%   reads it.

M.format = 1;
text = jsonencode(M);
end
