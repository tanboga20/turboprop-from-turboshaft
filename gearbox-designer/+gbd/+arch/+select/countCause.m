function c = countCause(c, id, r)
%COUNTCAUSE The count of the causes that stop the tooth sets of a run, one set at a time.
%   c = gbd.arch.select.countCause(ids)
%   c = gbd.arch.select.countCause(c, id, r)
%   c = gbd.arch.select.countCause(c, id)
%
%   c counts the tooth sets of an architecture run that give no valid design, by the
%   cause that stops each, as gbd.arch.select.causes words them: a struct with one field
%   per cause, in the order the run gives them, each a struct with n, the number of sets
%   the cause stopped, and best, the reading (gbd.arch.select.reading) of the set that
%   came nearest to passing it, [] while n is 0.
%   countCause(ids) starts the count with the causes of the cellstr ids. countCause(c,
%   id, r) adds a set that cause id stopped with its reading r: n grows by one, and r
%   becomes best when its margin is larger. countCause(c, id) adds a set without a
%   reading, for a cause with no value to read against a limit (the layout of
%   gbd.arch.m3.run: no offset meets its rules); best keeps the reading it had.
%   Error gbd:arch:cause for an id that is no field of c.

if nargin == 1
    c = cell2struct(repmat({struct('n', 0, 'best', [])}, numel(c), 1), reshape(c, [], 1), 1);
    return
end
if ~isfield(c, id)
    error('gbd:arch:cause', 'Unknown cause "%s".', id);
end
c.(id).n = c.(id).n + 1;
if nargin > 2 && (isempty(c.(id).best) || r.margin > c.(id).best.margin)
    c.(id).best = r;
end
end
