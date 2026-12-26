function it = item(label, state, reason)
%ITEM One entry of a step of the library run: a calculation, a file, a warning.
%   it = gbd.accept.item(label, state, reason)
%   it = gbd.accept.item()        the empty list (1x0), to start one
%
%   label   {tr, en}: what the entry is, for a reader
%   state   one of gbd.accept.states
%   reason  {tr, en}: why it is not 'ok'; for 'ok' a short result or {'', ''}
%   it has the fields label_tr, label_en, state, reason_tr, reason_en.

if nargin == 0
    it = reshape(struct('label_tr', {}, 'label_en', {}, 'state', {}, 'reason_tr', {}, 'reason_en', {}), 1, 0);
    return
end
if nargin < 3
    reason = {'', ''};
end
it = struct('label_tr', char(label{1}), 'label_en', char(label{2}), 'state', state, ...
    'reason_tr', char(reason{1}), 'reason_en', char(reason{2}));
end
