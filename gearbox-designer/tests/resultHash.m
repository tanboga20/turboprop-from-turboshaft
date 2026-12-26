function h = resultHash(x)
%RESULTHASH SHA-256 of a value, for a test that pins a result to the last bit.
%   h = resultHash(x) is the digest of the serialised value x (every double with all its
%   bits, every text, the field names and their order) as 64 hexadecimal digits.
%
%   Shared helper of the tests (not a test itself).

md = java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(getByteStreamFromArray(x), 'int8'));
h = lower(reshape(dec2hex(typecast(md.digest(), 'uint8'), 2)', 1, []));
end
