function write(file, v, title)
%WRITE Triangles as a binary STL file.
%   gbd.cad.stl.write(file, v, title): v as gbd.cad.stl.read gives it, title up to 80 ASCII
%   letters for the header, which must not begin with 'solid' (that is how an ASCII file
%   begins). The file is written whole or not at all (gbd.io.writeAtomic).

head = zeros(1, 80, 'uint8') + uint8(' ');
title = regexprep(title, '[^ -~]', '?');
head(1:min(80, end)) = uint8(sprintf('%-80.80s', title));
n = size(v, 3);
e1 = reshape(v(:, 2, :) - v(:, 1, :), 3, n);
e2 = reshape(v(:, 3, :) - v(:, 1, :), 3, n);
normal = cross(e1, e2, 1);
len = vecnorm(normal);
normal = normal ./ max(len, realmin);
raw = zeros(50, n, 'uint8');
raw(1:48, :) = reshape(typecast(reshape(single([normal; reshape(v, 9, n)]), [], 1), 'uint8'), 48, n);
gbd.io.writeAtomic(file, @put);

    function put(tmp)
        fid = fopen(tmp, 'w', 'ieee-le');
        closer = onCleanup(@() fclose(fid));
        fwrite(fid, head, 'uint8');
        fwrite(fid, n, 'uint32');
        fwrite(fid, raw, 'uint8');
    end
end
