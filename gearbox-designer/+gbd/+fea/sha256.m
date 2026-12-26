function h = sha256(text)
%SHA256 The SHA-256 of a text (its UTF-8 bytes) as 64 hexadecimal digits.
d = java.security.MessageDigest.getInstance('SHA-256');
d.update(typecast(unicode2native(char(text), 'UTF-8'), 'int8'));
h = lower(reshape(dec2hex(typecast(d.digest(), 'uint8'), 2).', 1, []));
end
