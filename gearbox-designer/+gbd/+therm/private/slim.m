function s = slim(res)
%SLIM The part of a gbd.run result the thermal network reads: its design and its inputs.
%   s = slim(res) leaves out the lists of the search, which can hold thousands of designs: a
%   function handle that keeps them costs half a second a call.

s = struct('ok', res.ok, 'arch', res.arch, 'params', res.params, ...
    'R', struct('best', res.R.best, 'in', res.R.in));
end
