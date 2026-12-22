# Miller ve kritik hız

Miller dişlilerin torkunu taşır, dişli kuvvetleriyle eğilir ve döner. Uygulama her mil için üç şeyi bulur: mili eğen moment, bu yükü taşıyan en küçük çap ve milin titreşime gireceği devir.

## Millerin yükleri

Bir dişli çiftinde kuvvetin üç bileşeni vardır. Teğetsel kuvvet torku iletir. Radyal kuvvet iki dişliyi birbirinden iter. Helisel dişte bir de mil ekseni boyunca eksenel kuvvet doğar. Bu kuvvetler mili iki rulmanın arasında eğer. Dişli iki rulmanın ortasında sayılır; giriş milinin eğilme momenti şöyledir:

{{formula study.layout.shafts 1}}

Planet kademesinin güneşi böyle bir moment görmez. Çevresindeki planetlerin kuvvetleri birbirini dengeler, güneş yalnız tork taşır.

Pervane milinin yükü başkadır. Pervane, dış rulmanın önünde bir konsolun ucunda durur ve mili üç yolla eğer:

- **Ağırlığı** mili aşağı çeker. Uçak manevra yaparken bu yük katlanır.
- **1P momenti**, pervane diski hava akımına tam dik olmadığında doğar: aşağı inen pal ile yukarı çıkan pal aynı itkiyi vermez ve pervane mili eğmeye çalışır.
- **Jiroskopik moment**, uçak yunuslarken ya da saparken doğar: hızla dönen pervane ekseninin yönünü değiştirmeye direnir.

Sürekli yükler yorulma hesabına, en büyük yükler sınır yük hesabına girer:

{{formula study.layout.shafts 4}}

{{formula study.layout.shafts 5}}

## Mil çapı

Mil içi boş bir borudur. Uygulama küçük bir dış çaptan başlar, üç koşulu sağlayan ilk çapa kadar adım adım büyütür:

| Koşul | Neyi sınar | Neden gerekli |
| --- | --- | --- |
| Yorulma, $n_{f}$ | Milin sürekli yük altında sonsuz ömrü | Dönen mil her turda bir çekilir, bir basılır. Durağan yükü rahat taşıyan bir mil bu tekrarla kırılabilir. |
| Akma, $n_{y}$ | Sınır yükte kalıcı şekil değişimi | Mil, uçuşta görebileceği en büyük yükten sonra düz kalmalıdır. |
| Kopma, $n_{u}$ | Sınır yükün belirli bir katında kırılma | Sınır yük aşılsa bile mil kopmamalıdır. |

Yorulmada iki gerilme birlikte hesaba girer. Eğilme her turda yön değiştirir ($\sigma_{a}$), tork ve eksenel kuvvet sabit kalır ($\sigma_{m}$). Goodman doğrusu ikisini tek bir emniyet katsayısında birleştirir (Budynas ve Nisbett, Shigley's Mechanical Engineering Design, 11. baskı, bölüm 6):

{{formula study.layout.shafts 6}}

$S_{ut}$ çeliğin çekme dayanımı, $S_{e}$ yorulma sınırıdır. Yorulma sınırı milin kendi durumuna göre düşürülür: yüzeyi ne kadar düzgün, çapı ne kadar büyük ve ne kadar güvenilirlik isteniyor. Omuz ve yuva gibi yerlerde gerilme yığılır; uygulama bunu her kesit için aynı çentik katsayısıyla hesaba katar.

Sınır yükte iki koşul vardır:

{{formula study.layout.shafts 7}}

{{formula study.layout.shafts 8}}

T700 çalışmasında giriş mili {{value study.layout.shafts.d_o,in}}, ara mil {{value study.layout.shafts.d_o,mid}}, pervane mili {{value study.layout.shafts.d_o,prop}} dış çapla bulunur. Üçünde de belirleyici koşul yorulmadır. Pervane milinin yorulma emniyeti {{value study.layout.shafts.n_f,prop}} olur; istenen en küçük değer {{value study.layout.shafts.n_f,min}}.

## Dişli miline sığıyor mu

Küçük bir pinyonun dip dairesi, milinin çapına yaklaşabilir. Uygulama her mimaride bunu denetler:

- Dip dairesi milden küçükse dişli ne mile geçirilebilir ne de milin üstüne açılabilir. Tasarım geçersizdir.
- Dişin altında kalan et inceyse dişli milden ayrı bir parça olamaz, milin üstüne açılır. Buna entegre pinyon denir. Tasarım geçerlidir ve hesap izi dişliyi adıyla söyler.

Etin kalın sayılması için ölçü ISO 6336-3:2019'dan gelir: dip dairesinin altındaki kalınlık en az 1,2 diş yüksekliği olmalıdır (denklem 68).

## Kritik hız

Her milin, kütlesine ve rijitliğine bağlı bir doğal titreşim frekansı vardır. Milin devri bu frekansa eşitlenirse en küçük dengesizlik bile büyük bir titreşime dönüşür. Bu devre kritik hız denir.

Dişli taşıyan bir mil, iki rulman arasında ortasında bir disk olan bir kiriş gibi hesaplanır. Diskin ve milin kendi kütlesinin frekansları ayrı ayrı bulunur, sonra birleştirilir (Dunkerley):

{{formula study.layout.critical 1}}

{{formula study.layout.critical 2}}

{{formula study.layout.critical 3}}

Pervane mili, ucunda pervanenin kütlesini taşıyan bir konsoldur:

{{formula study.layout.critical 4}}

Kritik hız, çalışma devrinin üstünde bir pay kadar yukarıda olmalıdır:

{{formula study.layout.critical 5}}

T700 çalışmasında pervane milinin kritik hızı {{value study.layout.critical.n_crit,prop}}, gereken en küçük değer {{value study.layout.critical.n_lim,prop}} olur.

> Dikkat: Bu hesap rulmanları ve gövdeyi sonsuz sert kabul eder ve pervanenin jiroskopik etkisini saymaz. Gerçek kritik hız daha düşüktür. Pervane milinde pay küçükse sonucu yeterli saymayın.

## Millerde denetlenmeyenler

Çaplar yalnız dayanıma göre seçilir. Bir mil dayanıklı olduğu hâlde çok esnek olabilir; o zaman üstündeki dişliler tam kavramaz. {{tool design.result}} sayfasındaki uyarılar bunu söyler. Uyarı görürseniz mili {{tool calc.shaft}} aracına alın: sehim, eğim ve kritik hız orada kendi ölçülerinizle hesaplanır. Milin göbeğe bağlantısı {{tool calc.shafthub}} aracındadır.
