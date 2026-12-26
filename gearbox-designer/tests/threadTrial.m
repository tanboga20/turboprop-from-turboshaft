function [y, name] = threadTrial(x, tell)
%THREADTRIAL A small calculation for InThreadsTest: twice the number x.n, told before each of its x.n steps.
%   With x.java it needs Java, which a thread does not have, and with x.fails it ends with an error of its own.
%   With x.within it calculates three numbers with gbd.calc.shared.inThreads in turn.
y = 0;
for k = 1:x.n
    tell('step', k);
    if isfield(x, 'slow')
        pause(0.05);
    end
    y = y + 2;
end
name = sprintf('n%d', x.n);
if isfield(x, 'java')
    name = char(java.lang.String(name));
elseif isfield(x, 'fails')
    error('gbd:test:own', 'its own error');
elseif isfield(x, 'within')
    y = gbd.calc.shared.inThreads(@threadTrial, {struct('n', 1), struct('n', 2), struct('n', 3)}, @(varargin) false, 1);
end
end
