function verifyPinned(tc, x, name, digest)
%VERIFYPINNED A result is the one pinned by its digest, to the last bit where it can be.
%   verifyPinned(tc, x, name, digest) verifies with the test case tc that the digest
%   (resultHash) of x is digest. MATLAB takes other instructions on another processor and
%   may round the last bit of a sum, a root or a power another way, so there a digest that
%   differs is no finding yet: the numbers of x are then compared with those kept under
%   name ('M1.R', 'M1.trace' ...) in tests/fixtures/pinned_runs.mat (pinRuns), and
%   everything else of x (texts, fields, sizes) exactly (numbersOf). On the processor and
%   MATLAB release the numbers were kept on, the digest itself has to hold (another
%   release also stores tables in another way). The log says when the numbers were
%   compared, and how far they are apart.
%   RELTOL, 1e-12 of each number, lies between the two things it has to tell apart: on the
%   AMD processors tried, the bearing loads of M3 were one unit in the last place off
%   (2e-16), and what is computed from them no more; a changed formula, coefficient or
%   input changes a result by far more.
%   Numbers kept for another digest are a failure everywhere: run pinRuns again.
%
%   Shared helper of the tests (not a test itself).

RELTOL = 1e-12;
kept = pinnedRuns();
p = kept.runs(strcmp({kept.runs.name}, name));
tc.assertNumElements(p, 1, [name ' is not in pinned_runs.mat: run pinRuns']);
tc.assertEqual(p.digest, digest, [name ': pinned_runs.mat holds the numbers of another result, run pinRuns']);
now = resultHash(x);
if strcmp(now, digest)
    return
end
if strcmp(kept.processor, getenv('PROCESSOR_IDENTIFIER')) && strcmp(kept.release, version('-release'))
    tc.verifyEqual(now, digest, name);
    return
end
[v, where, rest] = numbersOf(x, name);
tc.verifyEqual(rest, p.rest, [name ': a text, a field or a size']);
tc.assertSize(v, size(p.numbers), name);
gap = relativeGap(v, p.numbers);
[most, k] = max(gap);
tc.verifyLessThanOrEqual(most, RELTOL, sprintf('%s: %.17g, kept %.17g', where{k}, v(k), p.numbers(k)));
tc.log(1, sprintf(['%s: not the digest of %s (R%s), so compared by its numbers: %d of %d differ, ' ...
    'by at most %.1e (%s)'], name, kept.processor, kept.release, nnz(gap), numel(gap), most, where{k}));
end

function kept = pinnedRuns()
% tests/fixtures/pinned_runs.mat, read once.
persistent read
if isempty(read)
    read = load(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'pinned_runs.mat'));
end
kept = read;
end
