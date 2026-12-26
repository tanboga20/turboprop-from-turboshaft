# {{tool cad.ansys}}

## Ne işe yarar

ANSYS, parçaların gerilmesini hesaplayan yaygın bir programdır. Bu sayfa, gövdeyi ANSYS’te çözen hazır bir klasör yazar. Klasördeki dosyaya çift tıklarsın, gerisini o yapar. Sonunda ANSYS’in sonuçları uygulamanınkiyle yan yana bir tabloda durur.

Böylece gövdenin hesabını bağımsız bir programla sınamış olursun.

Paket gövdeyi ve pervane milini kapsar. Diğer miller, dişliler ve planet taşıyıcıları sonraki bir sürümde eklenecek.

## Ne zaman kullanılır

Gövdeyi {{tool cad.mounts}} sayfasında boyutlandırdıktan sonra kullan. CATIA gerekmez. Paketi yazmak için ANSYS de gerekmez: klasörü ANSYS olan bir bilgisayara taşıyabilirsin.

ANSYS 2023 R1 ya da daha yeni olmalı ve lisansı bulunmalı.

## Girdiler

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui ansyspack_tab_write}} | Paketin ne içerdiğini gösteren ve onu yazdıran sekmedir. |
| {{ui cadpages_folder}} | Paketin yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui ansyspack_mount}} | Motor bağlantısının eğilmeye karşı rijitliğidir. Boş bırakırsan bağlantı sert kabul edilir. Yalnız `4_PERVANE.bat` kullanır. |
| {{ui ansyspack_src_what}}, {{ui ansyspack_src_mapdl}}, {{ui ansyspack_src_workbench}}, {{ui ansyspack_src_isil}}, {{ui ansyspack_src_pervane}} | ANSYS’in her dosyada neyi aldığını ve bunun nereden geldiğini gösteren tablodur. |
| {{ui ansyspack_write}} | Gövdeyi bir kez daha çözer ve klasörü yazar. |
| {{ui ansyspack_open}} | Yazılan son paketin klasörünü açar. |
| {{ui ansyspack_tab_results}} | ANSYS’in sonuçlarını gösteren sekmedir. |
| {{ui ansyspack_results}} | Paketin klasörünü seçtirir ve sonuçları okur. |
| {{ui ansyspack_results}} düğmesinin yanındaki iki liste | İlki kimin sonucunu göreceğini seçer: `1_MAPDL.bat`, `2_WORKBENCH.bat`, `3_ISIL.bat` ya da `4_PERVANE.bat`. İkincisi yük durumunu seçer. Isı hesabında ise yağın ısı geçişini seçer. |
| Tablonun üstündeki kalın yazı | Bunun nasıl bir karşılaştırma olduğunu söyler. {{ui compare_same_inputs}} yalnız çözümü sınar. {{ui compare_own_model}} modelin kendisini de sınar. |
| {{ui ansyspack_head_what}}, {{ui ansyspack_head_where}} | Neyin karşılaştırıldığını ve gövdenin neresi olduğunu söyler. |
| {{ui ansyspack_head_app}}, {{ui ansyspack_head_ansys}} | İki programın bulduğu değerlerdir. |
| {{ui ansyspack_head_diff}} | ANSYS sonucunun yüzde kaç büyük olduğunu gösterir. |
| {{ui ansyspack_head_allowed}} | O yerde izin verilen en yüksek gerilmedir. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösteren sekmedir. |

{{shot cad_ansys_page}}

## Adım adım

1. {{ui ui_out_choose}} düğmesiyle (1) bir klasör seç.
2. {{ui ansyspack_write}} düğmesine (2) bas. İş birkaç dakika sürebilir.
3. {{ui ansyspack_open}} düğmesine (3) bas ve `BENI_OKU.txt` dosyasını oku.
4. `1_MAPDL.bat` dosyasına çift tıkla. ANSYS gövdeyi pencere açmadan çözer.
5. Gövdeye ANSYS’te bakmak istersen `2_WORKBENCH.bat` dosyasına da çift tıkla. Projeyi kurar, çözer ve kaydeder.
6. Gövdenin sıcaklığı için `3_ISIL.bat` dosyasına çift tıkla.
7. Gövdeyi pervane mili ve dönen pervaneyle birlikte çözmek için `4_PERVANE.bat` dosyasına çift tıkla.
8. Bu sayfada {{ui ansyspack_tab_results}} sekmesine geç, {{ui ansyspack_results}} düğmesine bas ve klasörü seç.

## Sonucu okumak

Uygulamanın bulduğu yer değiştirmeler, gerilmeler ve sıcaklıklar ANSYS’e verilmez. ANSYS’in ne aldığı ve bunun nereden geldiği bu tablodadır:

| Ne? | `1_MAPDL.bat` | `2_WORKBENCH.bat` | `3_ISIL.bat` | `4_PERVANE.bat` |
| --- | --- | --- | --- | --- |
| Biçim | Uygulamanın sade biçimi | CATIA’daki biçim, montajın STEP dosyası varsa | Uygulamanın sade biçimi | Sade biçim ve çizimdeki pervane mili |
| Ağ | Uygulamadan | ANSYS kurar, STEP dosyası varsa | Uygulamadan | Gövde uygulamadan, mil ANSYS’ten |
| Bağlantı | Motora bağlanan kenar sabit | Motora bağlanan kenar sabit | Yalnız kayması önlenir, serbestçe genleşir | Kenar sabit ya da girdiğin kadar esner |
| Malzeme | Uygulamadan | Uygulamadan | Uygulamadan | Uygulamadan |
| Yük | Uygulamanın rulman kuvvetleri | Uygulamanın rulman kuvvetleri | Rulmanların ısısı, yağ ve hava | Dişlilerin ve pervanenin kuvvetleri |
| Neyi sınar? | Yalnız çözümü | Çözümü, biçimi ve ağı | Yalnız çözümü | Rulman kuvvetlerini, esnemeyi ve kritik devri |

`1_MAPDL.bat` farkı sıfıra yakın bulur, çünkü ağ ve kuvvetler aynıdır. Bu yalnız çözümün doğru olduğunu gösterir. Rulman kuvvetlerini ise uygulamanın mil hesabı bulur. Pervane milinin kuvvetlerini `4_PERVANE.bat` sınar. Diğer millerinkini paket sınamaz.

`1_MAPDL.bat` yer değiştirmeleri ve tepkileri aynı bulmalı. Gerilmeler birkaç yüzde ayrılabilir, çünkü iki program komşu elemanların gerilmesini farklı ortalar.

`2_WORKBENCH.bat` dosyasında farklar daha büyüktür. STEP dosyası varsa yeni bir ağ kurar. Bir yuvanın yükünü de yuvanın bütün çevresine yayar. Uygulama ise makaralı rulmanın yükünü yuvanın bastırılan yarısına verir. Bu yüzden ANSYS rulman göbeklerinde daha düşük bir gerilme bulabilir. Fark en çok burnun ucundaki halkada görülür. Orada uygulamanın değerini esas al.

M601E’nin CATIA’da çizilen gövdesi bir örnektir. Limit yükte kaburgalardaki en yüksek gerilme uygulamada 89,9 MPa, ANSYS’te 82,7 MPa çıktı. En büyük yer değiştirme uygulamada 0,217 mm, ANSYS’te 0,162 mm oldu.

### Isı hesabı

ANSYS yalnız ağı, malzemeyi, rulmanların ısısını, yağ ile havanın sıcaklığını ve ısı geçişini alır. Isı geçişi, bir yüzeyin her derece fark için ne kadar ısı alıp verdiğidir.

`3_ISIL.bat` uygulamanın denklemleri doğru çözdüğünü ve ısıyı doğru yere verdiğini sınar. Isı geçişinin, rulmanların ısısının ve sade biçimin doğru olduğunu göstermez, çünkü bunlar uygulamadan gelir.

Montajın STEP dosyası varsa `2_WORKBENCH.bat` ısıyı da çözer. O zaman biçim CATIA’dan, ağ ANSYS’ten gelir. Böylece sade biçim de sınanır.

Yağın ısı geçişi bir varsayımdır. `3_ISIL.bat` bu yüzden düşük ve yüksek bir değerle de hesaplar. Aradaki fark, sıcaklığın bu varsayıma ne kadar bağlı olduğunu gösterir. M601E’nin gövdesinde ortalama sıcaklık iki programda da 114,3 °C çıktı. Düşük değerle 111,1 °C, yüksek değerle 116,8 °C oldu.

### Pervane mili ve dönen pervane

`4_PERVANE.bat` gövdeyi pervane mili, rulmanları ve pervaneyle birlikte çözer. Mil çizimdeki çaplarla kurulur. Rulmanlar yaydır ve sertlikleri ISO 16281:2025 standardından hesaplanır. Pervane, kütlesi ve dönme ataleti olan bir noktadır.

ANSYS’e dişlilerin ve pervanenin kuvvetleri verilir. Rulman kuvvetlerini ANSYS bulur. Uygulama yalnız makaralı rulmanın yuvasına nasıl bastığını verir. Rulman yuvanın yüklü yarısına daha çok basar. Tablo rulman kuvvetlerini uygulamanınkiyle yan yana koyar. Gerilmelerin uyması kuvvetlerin ve hesabın doğru olduğunu gösterir. Ağ iki programda aynıdır, onun hakkında bir şey söylemez.

Tablo iki soruyu daha yanıtlar:

- Mil ne kadar eğilir? Eğim büyürse dişlilerin teması bozulur.
- Kritik devir nerede? Kritik devirde mil, kendi titreşimiyle aynı hızda döner. O devirden uzak durulur.

Sütunlar esnemenin etkisini adım adım gösterir. İlkinde rulmanlar ve gövde serttir. Sonra rulmanlar, en son gövde esner.

Pervanenin göbeği bu modelde esnemez. Uygulama ise mili pervanenin ortasına kadar uzatır. Bu yüzden ilk iki sütunun kritik devri uygulamanınkinden yüksek çıkabilir.

Pervane mili iki makaralı rulmanda durur. Böyle bir milde esneme rulman kuvvetlerini değiştirmez. Milin eğimini ve kritik devri değiştirir.

Örnek yine M601E’dir. Limit yükte iki programın rulman kuvvetleri en çok %0,3 ayrıldı. Gövdenin en yüksek gerilmesi uygulamada 99,0 MPa, ANSYS’te 98,8 MPa çıktı. Pervanenin yeri sert modelde 0,73 mm, esneyen gövdede 1,07 mm yana kaydı. Aynı yöndeki kritik devir 21.571 d/dk’dan 10.702 d/dk’ya indi. Pervane 2080 d/dk ile döner, yani kritik devir yine onun beş katıdır.

Uygulama kritik devri esnek rulmanla ve sert gövdeyle bulur. Gövde de esneyince değer düşer. ANSYS’te çözülen beş motorda uygulamanın değerinin %29’u ile %63’ü arası kaldı. Tam denetim bu yüzden bir kez de yumuşak bir gövdeyle hesaplar. İstenen uzaklık orada sağlanmıyorsa sonucu kesin saymaz. O zaman bu dosyanın sonucunu kullan.

### İzin verilen gerilme

Kırmızı bir değer izin verilen gerilmeyi aşar. Önce onun hangi yük durumunda ve nerede olduğuna bak.

Montajın STEP dosyasını {{tool cad.export}} sayfası yazar. Dosya varsa paket onu kendiliğinden alır.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. {{ui ansyspack_write}} düğmesine bas ve klasörü aç. ANSYS varsa `1_MAPDL.bat` dosyasını çalıştır. Bitince sonuc klasöründeki `karsilastirma_mapdl.txt` dosyasında yer değiştirmelerin farkı sıfıra yakın olmalı.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Pencere ANSYS’i bulamadığını yazıyor | Bu bilgisayarda ANSYS 2023 R1 ya da daha yenisi yoktur. | Klasörü ANSYS olan bir bilgisayara taşı. |
| Pencere lisans sorunu yazıyor | Lisans yoktur ya da lisansa ulaşılamıyordur. | ANSYS’in kendisini aç ve bir çözüm dene. |
| Düğüm sayısı sınırı aşılıyor | Ücretsiz öğrenci sürümü en çok 128.000 düğüm çözer. Gövdenin ağı çoğu zaman daha büyüktür. | Tam lisanslı bir ANSYS kullan. CATIA’daki gövdeyi daha seyrek bir ağla da çözebilirsin. Bunun için betik klasöründeki `kur.py` dosyasında SIZES satırının ilk sayısını 15 yap. |

- Gövde, motora bağlandığı kenarda sabit tutulur. Cıvatalar ve contalar modelde yoktur.
- Gövdenin kendi ağırlığı yük olarak verilmez.
- Sıcaklık farkları dört yük durumunda yoktur. Onları `3_ISIL.bat` ayrı bir hesapta çözer.
- Pervanenin havayla birlikte sallanması bu hesapta yoktur. Buna whirl flutter denir ve ayrı bir hesap ister.
- `4_PERVANE.bat` rulmanların boşluğunu ve ön yükünü hesaba katmaz. Boşluk, düşük yükte kritik devri azaltabilir.
- Klasörde `4_PERVANE.bat` yoksa pervanenin kütlesi ya da dönme ataleti bilinmiyordur. İkisini de tasarımın girdilerine yaz.
- Klasörde `3_ISIL.bat` yoksa uygulama gövdenin sıcaklığını çözememiştir. Nedenini {{tool advanced.housingtherm}} sayfası yazar.
- Tasarım değişirse paketi yeniden yaz.
