function pinRuns(file)
%PINRUNS Keep the numbers of the design cases whose digests PlainDesignTest pins.
%   pinRuns() runs the design case of each architecture (designCase) and writes
%   tests/fixtures/pinned_runs.mat: the processor and MATLAB release it ran on (there the
%   digests are checked to the last bit, see verifyPinned) and, for the result (res.R)
%   and the numbers of the trace (withoutTexts) of each case, its digest, its numbers and the digest of the rest of it
%   (numbersOf). It prints the digests in the form of PlainDesignTest.BEFORE, and says
%   for each whether it is the one written there; new ones go there by hand, once the
%   change of the results is understood.
%   pinRuns(file) writes to file instead.
%
%   Shared helper of the tests (not a test itself).

if nargin < 1
    file = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'pinned_runs.mat');
end
processor = getenv('PROCESSOR_IDENTIFIER');
release = version('-release');
runs = struct('name', {}, 'digest', {}, 'numbers', {}, 'rest', {});
for row = PlainDesignTest.BEFORE'
    res = designCase(row{1}, 'search');
    res.R = rmfield(res.R, 'sized');
    for part = {'R', 'trace'; row{2}, row{3}}
        x = res.(part{1});
        if strcmp(part{1}, 'trace')
            x = withoutTexts(x);                % its texts may be written anew
        end
        digest = resultHash(x);
        [v, ~, rest] = numbersOf(x, '');
        runs(end + 1) = struct('name', [row{1} '.' part{1}], 'digest', digest, 'numbers', v, 'rest', rest); %#ok<AGROW>
        word = {'NEW', 'as pinned'};
        fprintf('%s ''%s'' (%s), %d numbers\n', runs(end).name, digest, word{1 + strcmp(digest, part{2})}, numel(v));
    end
end
save(file, 'processor', 'release', 'runs', '-v7');
end
