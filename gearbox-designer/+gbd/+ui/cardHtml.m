function html = cardHtml(opts)
%CARDHTML HTML page of one card, for a uihtml component of the app.
%   html = gbd.ui.cardHtml(Name, Value, ...)
%     'Title'     heading of the card
%     'Subtitle'  line under the heading ('' for none)
%     'Badge'     {text, kind}: a pill at the right of the heading, kind 'ok' (green),
%                 'warn' (amber), 'fail' (red) or 'na' (grey); {} for none
%     'Rows'      n x 2 cell of {name, value}: one line each, the name at the left and
%                 the value at the right; a row whose value is '' is a sub-heading
%     'Notice'    text in an amber box under the rows, before the note: a limit of the
%                 result the reader must see ('' for none)
%     'Note'      small text under the rows ('' for none); its line breaks stay, as in
%                 the lines "- <code>: <reason>" of the message of a run that stopped
%     'NoteKind'  'muted' (default, grey) or 'fail' (red: the message of a failed run)
%     'More'      {question, text}: a line with a question mark under the note that opens
%                 and closes the text; {} for none. The page then tells its component its
%                 height with the event "height" [pixels], when it is drawn and whenever it
%                 changes, so that the component can follow it
%   Every text is HTML-escaped (gbd.ui.esc); the rows, the notice and the note have their
%   symbols typeset and their file citations in code font (gbd.ui.prose). The card has
%   the look of the app: white on the light window background, rounded, with a soft
%   shadow, Segoe UI. The page fills
%   its component and scrolls when its content is taller (overflow-y auto), so no text
%   is cut off where the component is lower than the card.

arguments
    opts.Title = ''
    opts.Subtitle = ''
    opts.Badge = {}
    opts.Rows = cell(0, 2)
    opts.Notice = ''
    opts.Note = ''
    opts.NoteKind {mustBeMember(opts.NoteKind, {'muted', 'fail'})} = 'muted'
    opts.More = {}
end
badge = '';
if ~isempty(opts.Badge)
    badge = sprintf('<span class="badge %s">%s</span>', opts.Badge{2}, gbd.ui.esc(opts.Badge{1}));
end
parts = {sprintf('<div class="head"><h2>%s</h2>%s</div>', gbd.ui.esc(opts.Title), badge)};
if ~isempty(opts.Subtitle)
    parts{end + 1} = sprintf('<div class="sub">%s</div>', gbd.ui.esc(opts.Subtitle));
end
for k = 1:size(opts.Rows, 1)
    [name, value] = opts.Rows{k, :};
    if isempty(value)
        parts{end + 1} = sprintf('<div class="row heading">%s</div>', gbd.ui.prose(name, 'html')); %#ok<AGROW>
    else
        parts{end + 1} = sprintf('<div class="row"><span class="k">%s</span><span class="v">%s</span></div>', ...
            gbd.ui.prose(name, 'html'), gbd.ui.prose(value, 'html')); %#ok<AGROW>
    end
end
if ~isempty(opts.Notice)
    parts{end + 1} = sprintf('<div class="notice">%s</div>', gbd.ui.prose(opts.Notice, 'html'));
end
if ~isempty(opts.Note)
    parts{end + 1} = sprintf('<div class="note %s">%s</div>', opts.NoteKind, gbd.ui.prose(opts.Note, 'html'));
end
script = '';
if ~isempty(opts.More)
    parts{end + 1} = sprintf(['<details class="more"><summary><span class="q">?</span>%s</summary>' ...
        '<div class="note">%s</div></details>'], gbd.ui.prose(opts.More{1}, 'html'), gbd.ui.prose(opts.More{2}, 'html'));
    script = ['<script>function setup(c){var last=0,card=document.querySelector(".card");' ...
        'function tell(){var h=Math.ceil(card.getBoundingClientRect().height)+12;' ...
        'if(document.documentElement.clientWidth>60&&Math.abs(h-last)>1){last=h;c.sendEventToMATLAB("height",h);}}' ...
        'new ResizeObserver(tell).observe(card);tell();}</script>'];
end
html = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' css() '</style>' script '</head>' ...
    '<body><div class="card">' [parts{:}] '</div></body></html>'];
end

function s = css()
s = ['html,body{height:100%}' ...
    'body{margin:0;padding:2px 3px 8px;box-sizing:border-box;overflow-y:auto;' ...
    'font-family:"Segoe UI",Arial,sans-serif;background:#f4f6f9;color:#1d2733}' ...
    '.card{background:#fff;border-radius:12px;box-shadow:0 1px 3px rgba(16,24,40,.10),0 4px 14px rgba(16,24,40,.06);' ...
    'padding:14px 18px}' ...
    '.head{display:flex;align-items:center;justify-content:space-between}' ...
    'h2{font-size:16px;margin:0}.sub{font-size:12px;color:#5b6675;margin:3px 0 6px}' ...
    '.row{display:flex;justify-content:space-between;align-items:baseline;gap:16px;padding:7px 0;' ...
    'border-top:1px solid #eef0f3;font-size:13px}' ...
    '.row .k{color:#5b6675;white-space:nowrap}.row .v{color:#1d2733;text-align:right}' ...
    '.row.heading{font-weight:600;color:#3b4654}' ...
    '.badge{font-size:11.5px;font-weight:600;padding:2px 10px;border-radius:10px;white-space:nowrap}' ...
    '.ok{background:#e3f6ea;color:#16794a}.warn{background:#fff4dd;color:#9a6700}' ...
    '.fail{background:#fdecea;color:#b42318}.na{background:#eef0f3;color:#5b6675}' ...
    '.notice{font-size:12px;background:#fff4dd;color:#7a5200;padding:8px 10px;border-radius:8px;' ...
    'margin-top:10px;line-height:1.45}' ...
    '.note{font-size:12px;color:#8a94a3;margin-top:10px;line-height:1.45;white-space:pre-line}' ...
    '.note.fail{background:#fdecea;color:#b42318;padding:8px 10px;border-radius:8px}' ...
    '.more summary{cursor:pointer;list-style:none;font-size:12.5px;color:#1b5ca8;margin-top:8px}' ...
    '.more summary::-webkit-details-marker{display:none}.more .note{color:#5b6675}' ...
    '.q{display:inline-block;width:17px;height:17px;line-height:17px;margin-right:7px;border-radius:50%;' ...
    'text-align:center;font-size:11.5px;font-weight:700;background:#e4eefb;color:#1b5ca8}'];
end
