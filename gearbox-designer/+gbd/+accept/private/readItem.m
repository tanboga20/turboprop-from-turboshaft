function it = readItem(name, same, why)
%READITEM The entry of a file the app has written and read back.
%   it = readItem(name, same)        same: the file holds what was written
%   it = readItem(name, same, why)   why {tr, en}: what differs, [] for the usual words
%   A file that does not is an error of the app.

if same
    it = gbd.accept.item({name, name}, 'ok');
    return
end
if nargin < 3 || isempty(why)
    why = gbd.calc.shared.say('accept_file_differs');
end
it = gbd.accept.item({name, name}, 'error', why);
end
