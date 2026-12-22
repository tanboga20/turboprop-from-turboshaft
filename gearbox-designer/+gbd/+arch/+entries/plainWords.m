function s = plainWords(s)
%PLAINWORDS A Turkish text about planet bearings, for plain ones.
%   s = gbd.arch.entries.plainWords(s) writes "yatak" for "rulman", the word for a rolling
%   bearing, wherever the text s speaks of a planet's ("planet rulmanının": "planet
%   yatağının"). English has one word for both. s is a char row or a cell of them.

s = regexprep(s, '(?<=[Pp]lanet )rulmanlar', 'yataklar');
s = regexprep(s, '(?<=[Pp]lanet )rulman(?=[ıi])', 'yatağ');
end
