"""toplam.py : the last job of a run whose machines share one list (gonder.py, 'boxes'). Every box of the list must stand as done
in the result of a machine; one that nobody finished is a failure with its classes. If the machines stop taking
boxes at a time (until), one that nobody began is only named, as left to the whole suite, unless it is a must. Writes log.txt, takes the marks away."""
import json, os, re, subprocess
git = lambda *a: subprocess.run(['git', *a], capture_output=True, text=True, encoding='utf-8', errors='replace').stdout
run = os.environ['GITHUB_REF_NAME']
plan = json.load(open('plans/1.json', encoding='utf-8'))
done, over, seconds, must = set(), set(), [], {i['box'] for i in plan if i['must']}
begun = {int(x) for x in re.findall(r'refs/claims/\S+/(\d+)', git('ls-remote', 'origin', f'refs/claims/{run}-*'))}
for ref in re.findall(r'refs/heads/\S+', git('ls-remote', 'origin', f'refs/heads/res-{run}-*')):
    git('fetch', '-q', '--depth', '1', 'origin', ref)
    log = git('show', 'FETCH_HEAD:log.txt')
    done |= {int(x) for x in re.findall(r'(?m)^@box (\d+)', log)}
    over |= {int(x) for x in re.findall(r'(?m)^@late (\d+)', log)}
    seconds += [f'@machine {ref.split("-")[-1]}: {x}' for x in re.findall(r'(?m)^@m (.*?)\s*$', log)]
boxes = {}
for i in plan:
    boxes.setdefault(i['box'], []).append(i['class'])
left = {b: c for b, c in boxes.items() if b not in done}
late = {b: c for b, c in left.items() if b in over or os.environ.get('UNTIL') and b not in begun and b not in must}
left = {b: c for b, c in left.items() if b not in late}
with open('log.txt', 'w', encoding='utf-8') as h:
    h.write('\n'.join(seconds) + f'\n{len(done)} of {len(boxes)} boxes done\n')
    if late:
        h.write('@@ time up, left to the whole suite: ' + ' '.join(sorted({x for c in late.values() for x in c})) + '\n')
    for b, c in left.items():
        why = 'begun, but no result says it is done: its machine was stopped, or its result was fetched before this last job' if b in begun else 'taken by no machine'
        h.write(f'@@ failed: box {b} ({" ".join(sorted(set(c)))}) was {why}\n')
    h.write(f'@@ total: passed 0 failed {len(left)} incomplete 0\n')
marks = re.findall(r'refs/claims/\S+', git('ls-remote', 'origin', f'refs/claims/{run}-*'))
if marks:
    git('push', '-q', 'origin', '--delete', *marks)
