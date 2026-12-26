# encoding: utf-8
"""gerilme.py - the air's load for the stress of one propeller blade, and the table app beside ANSYS.

Started by 3_PAL_GERILME.bat with the Python that comes with ANSYS.
  gerilme.py yuk     writes calisma/hava.inp: the force of the air on every node. From Fluent when
                     sonuc/pal_yuzey.csv is there, otherwise the load the app found (veri/hava.csv).
  gerilme.py tablo   reads sonuc/pal_dugum.csv and sonuc/pal_apdl.csv of ANSYS and veri/gerilme.csv of the
                     app, and writes sonuc/gerilme.txt.
Axes: x along the blade from the shaft axis outwards, z along the shaft with the air. The blade
turns towards +y. SI units.
"""
import csv
import math
import os
import sys

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(HOME, 'betik'))
import tablo                                                                                    # noqa: E402

WORDS = {
    'tr': {
        'title': 'Pervane palının dayanımı: uygulamanın hesabı ve ANSYS',
        'compare': {'app': 'Aynı girdilerle başka bir çözücü. Ağ, malzeme, devir ve havanın yükü uygulamadan gelir.',
                    'fluent': 'Başka bir programın kendi modeli. Ağ, malzeme ve devir uygulamadan, havanın yükü Fluent\'ten gelir.'},
        'inputs': 'Uygulamanın bulduğu gerilme ve kuvvetler ANSYS\'e verilmez, ANSYS onları kendisi bulur.',
        'point': 'Uçuş noktası: %s m/s, %s m yükseklik, %s dev/dk. Malzeme: %s.',
        'mesh': 'ANSYS ağı: %s blok, %s düğüm.',
        'load_app': 'Hava yükü: uygulamanın kendi pal hesabı. Fluent sonucu bu klasörde yok.',
        'load_fluent': 'Hava yükü: Fluent. Son yinelemedeki basınç ve sürtünme düğümlere dağıtıldı.',
        'load_off': 'DİKKAT: düğümlere dağıtılan yükün momenti Fluent\'inkinden %%%s ayrılıyor.',
        'app': 'uygulama', 'ansys': 'ANSYS', 'diff': 'fark %',
        'mass': 'Bir palın kütlesi [kg]',
        'force': 'Kökte merkezkaç kuvveti [N]',
        'thrust': 'Kökte itkiden gelen eğilme momenti [Nm]',
        'torque': 'Kökte torktan gelen eğilme momenti [Nm]',
        'root': 'Kök kesitinde en büyük gerilme [MPa]',
        'most': 'Pal boyunca en büyük gerilme [MPa]',
        'at': '  bulunduğu yer, r/R',
        'mises': 'En büyük von Mises gerilmesi [MPa]',
        'tip': ['Pal ucunun öne eğilmesi [mm]', 'Pal ucunun dönüş yönünde kayması [mm]', 'Pal ucunda açı değişimi [°]'],
        'place': 'ANSYS\'te en büyük gerilme %s r/R\'de, %s. En büyük von Mises gerilmesi %s r/R\'de, %s.',
        'sides': ['burunda', 'kuyrukta', 'öne bakan yüzde', 'arkaya bakan yüzde'],
        'neck': 'Orada yuvarlak sap pal kesitine döner. Bu geçişin biçimi uygulamanın varsayımıdır, gerçek palda üretici belirler.',
        'limit': 'Uygulamanın sınırı %s MPa. Malzemenin kopma dayanımının dörtte biridir. ANSYS\'teki en büyük gerilme bunun %%%s kadarı.',
        'nolimit': 'Kompozit palın gerilmesi değerlendirilmez. Kovanla birleşme yeri bu sayılara katılmadı.',
        'why': 'Farkların nedenleri',
        'reasons': [
            'Kütle ve merkezkaç kuvveti: uygulama ilk kesite kadar yuvarlak bir çubuk alır, ANSYS\'te bu bölüm yavaş yavaş kesite döner.',
            'Eğilme momentleri: merkezkaç kuvveti eğilen palı doğrultur ve momentin bir bölümünü geri alır, uygulama bunu katmaz.',
            'Gerilme: farkın çoğu bu doğrulmadan gelir. Uygulama bu yüzden çoğunlukla daha büyük gerilme bulur.',
            'Pal boyunca gerilme: ANSYS burulmuş palın merkezkaç altında biraz açılmasını da çözer, uygulamanın çubuk hesabı bunu bilmez.'],
        'reason_hollow': 'İçi boş pal: ince duvarı kendi içinde de eğilir. Uygulamanın çubuk hesabı bunu bilmez, bu yüzden ANSYS bazı yerlerde daha büyük gerilme bulur.',
        'reason_fluent': 'Hava yükü de aynı değildir: uygulama kendi yükünü, ANSYS Fluent\'inkini kullandı.',
        'along': 'Pal boyunca en büyük gerilme [MPa]',
        'modes': 'Dönen palın doğal frekansları',
        'once': 'Pervane saniyede %s kez döner (1P). Her turda %s kez yinelenen bir kuvvetin frekansı %s Hz\'dir (%sP).',
        'heads': ['no', 'frekans [Hz]', 'tur başına', 'palın ucunda hareket', '%sP\'ye uzaklık'],
        'kinds': ['yassı yönde eğilme', 'kiriş yönünde eğilme', 'burulma', 'iki yönde birden eğilme'],
        'notes': ['Uzaklık, devir kaç dev/dk değişirse palın titreşime gireceğini söyler. Eksiyse pervane daha yavaş dönüyordur.',
                  'Tasarımda en az 100 dev/dk uzaklık istenir (USAAMRDL TR-73-34B, s. 137). Daha yakın olanların yanında ! vardır.',
                  'Kök burada sert bir göbekte durur. Gerçek göbek esner ve frekansları düşürür.',
                  'Bu tablo sürekli gerilmeyi verir. Titreşimin ve rüzgâr darbesinin gerilmesi buna eklenir.'],
        'stopped': 'DİKKAT: ANSYS hesabı yakınsamadı. Bu sayıları kullanma.',
        'end': 'Tablo hazır: ',
    },
    'en': {
        'title': 'Strength of the propeller blade: the calculation of the app and ANSYS',
        'compare': {'app': 'Another solver with the same inputs. Mesh, material, speed and the load of the air come from the app.',
                    'fluent': 'Another program\'s own model. Mesh, material and speed come from the app, the load of the air from Fluent.'},
        'inputs': 'The stress and the forces the app found are not given to ANSYS, it finds them itself.',
        'point': 'Flight point: %s m/s, %s m altitude, %s rpm. Material: %s.',
        'mesh': 'Mesh of ANSYS: %s blocks, %s nodes.',
        'load_app': 'Load of the air: the blade calculation of the app. This folder holds no result of Fluent.',
        'load_fluent': 'Load of the air: Fluent. Pressure and friction of the last iteration were shared out to the nodes.',
        'load_off': 'CAUTION: the moment of the load on the nodes is %s %% off that of Fluent.',
        'app': 'app', 'ansys': 'ANSYS', 'diff': 'diff. %',
        'mass': 'Mass of one blade [kg]',
        'force': 'Centrifugal force at the root [N]',
        'thrust': 'Bending moment of the thrust at the root [Nm]',
        'torque': 'Bending moment of the torque at the root [Nm]',
        'root': 'Largest stress in the root section [MPa]',
        'most': 'Largest stress along the blade [MPa]',
        'at': '  where, r/R',
        'mises': 'Largest von Mises stress [MPa]',
        'tip': ['Tip bends forward by [mm]', 'Tip moves with the rotation by [mm]', 'Angle of the tip changes by [°]'],
        'place': 'In ANSYS the largest stress is at %s r/R, %s. The largest von Mises stress is at %s r/R, %s.',
        'sides': ['at the nose', 'at the tail', 'on the side that faces forward', 'on the side that faces back'],
        'neck': 'There the round shank turns into the blade section. The app assumed the shape of this part, for a real blade the maker decides it.',
        'limit': 'The limit of the app is %s MPa, a quarter of the ultimate strength. The largest stress in ANSYS is %s %% of it.',
        'nolimit': 'The stress of a composite blade is not judged. The joint with the sleeve is not in these numbers.',
        'why': 'Why the numbers differ',
        'reasons': [
            'Mass and centrifugal force: the app takes a round bar up to the first section, in ANSYS this part runs slowly into the section.',
            'Bending moments: the centrifugal force pulls the bent blade straight and takes part of the moment back, which the app leaves out.',
            'Stress: most of the difference comes from this straightening. So the app mostly finds more stress.',
            'Stress along the blade: the centrifugal force also untwists the blade a little. ANSYS solves this, the bar of the app cannot.'],
        'reason_hollow': 'Hollow blade: its thin wall also bends by itself. The bar of the app does not know this, so ANSYS finds more stress in some places.',
        'reason_fluent': 'The load of the air is not the same either: the app used its own, ANSYS that of Fluent.',
        'along': 'Largest stress at places along the blade [MPa]',
        'modes': 'Natural frequencies of the turning blade',
        'once': 'The propeller turns %s times a second (1P). A force that comes %s times a turn has %s Hz (%sP).',
        'heads': ['no.', 'frequency [Hz]', 'per turn', 'movement at the tip', 'away from %sP'],
        'kinds': ['bending flatwise', 'bending edgewise', 'twisting', 'bending both ways'],
        'notes': ['Away: by how many rpm the speed must change until the blade resonates. A minus means a slower propeller.',
                  'Design practice asks for at least 100 rpm (USAAMRDL TR-73-34B, p. 137). Anything closer is marked with !',
                  'The root stands in a rigid hub here. A real hub gives way and lowers the frequencies.',
                  'This table gives the steady stress. The stress of vibration and gusts comes on top.'],
        'stopped': 'CAUTION: the solution of ANSYS did not converge. Do not use these numbers.',
        'end': 'The table is ready: ',
    },
}


def path(*names):
    return os.path.join(HOME, *names)


def rows(*names):
    with open(path(*names), encoding='utf-8-sig') as file:
        return [r for r in csv.reader(file, delimiter=';' if names[0] == 'veri' else ',') if r]


def nodes():
    """for each node: number, station, place round the section, level, corner of a block, x, y, z"""
    return [[int(v) for v in r[:5]] + [float(v) for v in r[5:8]] for r in rows('veri', 'pal_dugum.csv')[1:]]


def app_values():
    values, along = {}, []
    for r in rows('veri', 'gerilme.csv'):
        if r[0] == 'section':
            along.append((float(r[1]), float(r[2])))
        elif r[0] == 'material':
            values[r[0]] = r[1:]
        else:
            values[r[0]] = float(r[1])
    return values, along


# ------------------------------------------------------------------------------------------------ the load

def load():
    """the air's force on the nodes, and how far its moment about the shaft axis is off its source"""
    outside = [n for n in nodes() if n[3] == 0]
    force = {}
    if not os.path.exists(path('sonuc', 'pal_yuzey.csv')):
        for r in rows('veri', 'hava.csv')[1:]:
            force[int(r[0])] = [float(v) for v in r[1:4]]
        return 'app', force, 0.0
    # Fluent: each face gives its force to the nearest node of the three sections around it
    first = int(app_values()[0]['first'])
    sections = {}
    for n in outside:
        if n[1] >= first:
            sections.setdefault(n[1], []).append(n)
    order = sorted(sections)
    radius = [math.hypot(sections[k][0][5], sections[k][0][6]) for k in order]
    given, taken = [0.0] * 3, [0.0] * 3
    for x, press, shear in tablo.surface()[0]:
        f = [a + b for a, b in zip(press, shear)]
        r = math.hypot(x[0], x[1])
        k = min(range(len(order)), key=lambda i: abs(radius[i] - r))
        near = [n for i in range(max(0, k - 1), min(len(order), k + 2)) for n in sections[order[i]]]
        n = min(near, key=lambda n: (n[5] - x[0]) ** 2 + (n[6] - x[1]) ** 2 + (n[7] - x[2]) ** 2)
        sum_ = force.setdefault(n[0], [0.0] * 3)
        for i in range(3):
            sum_[i] += f[i]
        given = [a + b for a, b in zip(given, tablo.cross(x, f))]
        taken = [a + b for a, b in zip(taken, tablo.cross(n[5:8], f))]
    size = math.sqrt(sum(v * v for v in given))
    return 'fluent', force, math.sqrt(sum((a - b) ** 2 for a, b in zip(given, taken))) / size


def write_load():
    source, force, off = load()
    with open(path('calisma', 'hava.inp'), 'w', newline='\r\n') as out:
        out.write('! the air\'s force on the nodes, from %s\n' % source)
        out.write('W_PROP=%.9g\n' % (app_values()[0]['rpm'] * math.pi / 30))
        for n in sorted(force):
            for name, value in zip(('FX', 'FY', 'FZ'), force[n]):
                out.write('F,%d,%s,%.7g\n' % (n, name, value))
    with open(path('calisma', 'hava.csv'), 'w', newline='\r\n') as out:
        out.write('%s,%.5g\n' % (source, off))


# ------------------------------------------------------------------------------------------------ the table

def main():
    with open(path('veri', 'dil.txt')) as file:
        language = 'tr' if file.read().strip() == 'tr' else 'en'
    words = WORDS[language]
    app, along = app_values()
    mesh = nodes()
    result = {}
    for r in rows('sonuc', 'pal_dugum.csv')[1:]:
        result[int(float(r[0]))] = [float(v) for v in r[1:7]]
    ansys, modes = {}, []
    for r in rows('sonuc', 'pal_apdl.csv'):
        if r[0] == 'mode':
            modes.append([float(v) for v in r[1:]])
        else:
            ansys[r[0]] = [float(v) for v in r[1:]]
    source, off = rows('calisma', 'hava.csv')[0]
    radius = app['D_m'] / 2

    # the stress is known at the corners of the blocks; next to the sleeve of a composite blade it is
    # that of a joint which this model does not hold
    start = app['first'] + 4 if app['composite'] else 1
    corner = [n for n in mesh if n[4] and not (app['composite'] and n[3] > 2)]
    good = [n for n in corner if n[1] >= start]
    most = max(good, key=lambda n: result[n[0]][3])
    mises = max(good, key=lambda n: result[n[0]][4])
    root = max(result[n[0]][3] for n in corner if n[1] == 1)
    end = max(n[1] for n in mesh)
    tip = sorted((n for n in mesh if n[1] == end and n[3] == 0), key=lambda n: n[2])
    moved = [sum(result[n[0]][i] for n in tip) / len(tip) for i in range(3)]
    nose, tail = [next(n for n in tip if n[2] == app[k]) for k in ('nose', 'tail')]

    def pitch(share):
        y, z = [nose[i] - tail[i] + share * (result[nose[0]][i - 5] - result[tail[0]][i - 5]) for i in (6, 7)]
        return math.degrees(math.atan2(-z, y))

    def number(value, digits):
        text = '%.*f' % (digits, value)
        if float(text) == 0:
            text = text.replace('-', '')
        return text.replace('.', ',') if language == 'tr' else text

    def count(value):
        return '{:,}'.format(int(value)).replace(',', '.' if language == 'tr' else ',')

    def row(name, a, b, digits, compare=True):
        diff = ''
        if a is not None and compare:
            part = round(100 * (b / a - 1), 1) + 0.0
            diff = ('+' if part > 0 else '') + number(part, 1)
        return '%-48s%12s%12s%10s' % (name, '-' if a is None else number(a, digits), number(b, digits), diff)

    def place(n):
        k = 0 if abs(n[2] - app['nose']) <= 2 else 1 if n[2] == app['tail'] else 2 if n[2] < app['nose'] else 3
        return number(math.hypot(n[5], n[6]) / radius, 2), words['sides'][k]

    whole = not app['composite']
    fx, fy, fz, mx, my, mz = ansys['root']
    sign = 1 if my * app['Mt_Nm'] >= 0 else -1
    lines = [words['title'], words['compare'][source], words['inputs'],
             words['point'] % (number(app['V_ms'], 1), count(app['h_m']), count(app['rpm']),
                               app['material'][0 if language == 'tr' else 1]),
             words['mesh'] % (count(ansys['ansys'][2]), count(ansys['ansys'][1])),
             words['load_' + source]]
    if float(off) > 0.02:
        lines.append(words['load_off'] % number(100 * float(off), 1))
    if ansys['done'][0] < 1:
        lines.append(words['stopped'])
    lines += ['', '%-48s%12s%12s%10s' % ('', words['app'], words['ansys'], words['diff']),
              row(words['mass'], app['mass_kg'], ansys['done'][1], 2),
              row(words['force'], app['force_N'], abs(fx), 0),
              row(words['thrust'], app['Mt_Nm'], sign * my, 1),
              row(words['torque'], app['Mq_Nm'], sign * -mz, 1),
              row(words['root'], along[0][1] if whole else None, root / 1e6, 1),
              row(words['most'], app['sigma_max_MPa'], result[most[0]][3] / 1e6, 1),
              row(words['at'], app['sigma_max_at'], math.hypot(most[5], most[6]) / radius, 2, False),
              row(words['mises'], None, result[mises[0]][4] / 1e6, 1),
              row(words['tip'][0], None, -1000 * moved[2], 1),
              row(words['tip'][1], None, 1000 * moved[1], 1),
              row(words['tip'][2], None, pitch(1) - pitch(0), 2), '',
              words['place'] % (place(most) + place(mises))]
    if most[1] < app['first']:
        lines.append(words['neck'])
    if whole:
        lines.append(words['limit'] % (number(app['limit_MPa'], 0), number(result[most[0]][3] / 1e4 / app['limit_MPa'], 0)))
    else:
        lines.append(words['nolimit'])

    # along the blade: the largest stress of ANSYS in the section nearest to every tenth of the radius
    lines += ['', '%-48s%12s%12s%10s' % (words['along'], words['app'], words['ansys'], words['diff'])]
    peak, where = {}, {}
    for n in good:
        peak[n[1]] = max(peak.get(n[1], -1e99), result[n[0]][3])
        if n[3] == 0:
            where[n[1]] = math.hypot(n[5], n[6]) / radius
    for k in range(1, 10):
        near = min(where, key=lambda s: abs(where[s] - k / 10))
        if abs(where[near] - k / 10) < 0.04:
            lines.append(row('  r/R ' + number(where[near], 2), between(along, where[near]), peak[near] / 1e6, 1))

    # the frequencies: which way the tip moves most
    n1, blades = app['rpm'] / 60, app['blades']
    turns = sorted({1, 2, int(blades)})                                   # 2P is the strongest one, TR-73-34B, p. 137
    lines += ['', words['modes'], words['once'] % (number(n1, 1), count(blades), number(blades * n1, 1), count(blades)),
              '%-5s%14s%13s   %-24s' % tuple(words['heads'][:4]) + ''.join('%18s' % (words['heads'][4] % k) for k in turns)]
    angle = math.radians(pitch(0))
    for i, m in enumerate(modes):
        ends = [(m[1 + 2 * j], m[2 + 2 * j]) for j in range(4)]
        flat = lambda u: u[0] * math.sin(angle) + u[1] * math.cos(angle)
        mean = [(ends[2][c] + ends[3][c]) / 2 for c in range(2)]
        sizes = [abs(flat(mean)), abs(mean[0] * math.cos(angle) - mean[1] * math.sin(angle)),
                 abs(flat(ends[0]) - flat(ends[1])) / 2]
        kind = sizes.index(max(sizes))
        if kind < 2 and min(sizes[:2]) > max(sizes[:2]) / 1.5:
            kind = 3
        text = '%-5s%14s%13s   %-24s' % (i + 1, number(m[0], 1), number(m[0] / n1, 2), words['kinds'][kind])
        for k in turns:
            away = 60 * m[0] / k - app['rpm']
            text += '%18s' % (('! ' if abs(away) < 100 else '') + ('+' if away > 0 else '') + number(away, 0))
        lines.append(text)
    lines += [''] + words['notes'] + ['', words['why']]
    reasons = list(words['reasons'])
    if app['hollow']:
        reasons.append(words['reason_hollow'])
    lines += ['  ' + r for r in reasons + ([words['reason_fluent']] if source == 'fluent' else [])]
    file = os.path.join('sonuc', 'gerilme.txt')
    with open(path(file), 'w', encoding='utf-8-sig', newline='\r\n') as out:
        out.write('\n'.join(line.rstrip() for line in lines) + '\n')
    for line in lines[5:20]:
        print(line)
    print(words['end'] + file)


def between(along, x):
    """the app's stress at one place"""
    for (a, s), (b, t) in zip(along, along[1:]):
        if a <= x <= b:
            return s + (t - s) * (x - a) / ((b - a) or 1)
    return along[0][1] if x < along[0][0] else along[-1][1]


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    write_load() if sys.argv[1] == 'yuk' else main()
