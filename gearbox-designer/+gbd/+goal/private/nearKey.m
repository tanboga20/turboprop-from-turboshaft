function key = nearKey(res)
%NEARKEY What tells for which design the table of gbd.goal.nearEqual was made.
%   key = nearKey(res): the design that the result res shows with its inputs, and the mass it has with its
%   running temperatures.

key = {gbd.arch.choice(res, res.R.best, 'mass'), gbd.arch.massOf(res.R.best)};
end
