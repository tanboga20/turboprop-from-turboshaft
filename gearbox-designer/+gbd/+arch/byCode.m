function a = byCode(C, code)
%BYCODE The entry of a catalog that holds an architecture code.
%   a = gbd.arch.byCode(C, code) returns the entry of the catalog C (gbd.arch.catalog, or
%   the catalog of a run, res.catalog) whose code is code (char or string). The result
%   views, the report and the architecture runs find an entry with it.
%   Error gbd:arch:unknown when C holds no entry of that code.

code = char(code);
k = find(strcmp({C.code}, code), 1);
if isempty(k)
    error('gbd:arch:unknown', 'The catalog holds no architecture %s.', code);
end
a = C(k);
end
