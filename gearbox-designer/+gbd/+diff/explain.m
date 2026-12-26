function X = explain(a, b, S)
%EXPLAIN Two results side by side, with the causes of the difference and the sentences on it.
%   X = gbd.diff.explain(a, b)
%   X = gbd.diff.explain(X, S)    the comparison X again, now with the shares S of the inputs
%
%   a is the earlier result and b the later one: gbd.run results, also as the history keeps
%   them (gbd.diff.keep), or their digests (gbd.diff.digest). X has the fields
%     D      the comparison (gbd.diff.compare)
%     L      the arrows of both traces (gbd.diff.links)
%     C      the counter trials (gbd.diff.counterTrial)
%     S      the shares of the inputs (gbd.diff.shares): those that need no search until the
%            second form gives them all; [] without them
%     K      the causes in their order (gbd.diff.chain)
%     T      the sentences and the steps a reader follows (gbd.diff.sentences)
%     full   whether both are whole results. From a digest the old gearbox cannot be tried in
%            the new conditions: K then holds only what the numbers of the two show, and T says
%            what is missing

if nargin == 2 && isfield(a, 'D')
    X = a;
    X.S = b;
else
    if nargin < 3
        S = [];
    end
    X = struct('D', [], 'L', [], 'C', [], 'S', S, 'K', [], 'T', [], 'full', isfield(a, 'R') && isfield(b, 'R'));
    [Ga, Gb] = deal(digestOf(a), digestOf(b));
    X.D = gbd.diff.compare(Ga, Gb);
    X.L = [gbd.diff.links(Ga), gbd.diff.links(Gb)];
    if X.full
        X.C = gbd.diff.counterTrial(a, b);
        if isempty(X.S)
            X.S = gbd.diff.shares(a, b, struct('MaxRuns', 0));
        end
    else
        none = struct('ok', false, 'twin', []);
        X.C = struct('forward', none, 'back', none, 'own', none, ...
            'alone', reshape(struct('id', {}, 'trial', {}), 1, 0), 'found', []);
    end
end
X.K = gbd.diff.chain(X.D, X.L, X.C, X.S);
X.T = gbd.diff.sentences(X);
end

function G = digestOf(x)
G = x;
if isfield(x, 'R')
    G = gbd.diff.digest(x);
end
end
