# {{tool cad.assembly}}

## Ne işe yarar

Bu sayfa parçaları CATIA V5’te yerlerine koyar ve dişli kutusunun bütününü kurar. Her parçanın yeri tasarımdan gelir.

Dört ayrı dosya oluşur:

| Dosya | Ne işe yarar? |
| --- | --- |
| {{ui cadrun_file_normal}} | Bütün parçalar yerindedir. Çalışmaya bununla devam edersin. |
| {{ui cadrun_file_exploded}} | Parçalar birbirinden uzaklaştırılmıştır. Hangi parçanın nereye geldiği görülür. |
| {{ui cadrun_file_motion}} | Dişliler doğru oranla birlikte döner. |
| {{ui cadrun_file_fasteners}} | Montajın çevresinde cıvata, somun, pul ve pimler de vardır. |

Cıvatalar ve pimler CATIA’nın standart parça kataloğundan alınır. Katalog kurulu değilse {{ui cadrun_file_fasteners}} yapılmaz, diğer üç dosya kurulur. Katalogda olmayan bir ölçü montaja konmaz. {{ui cadrun_tab_compare}} sekmesi bu ölçüleri yazar.

Yağ sistemini çizdirirsen parçaları yalnız {{ui cadrun_file_normal}} dosyasında yer alır. Patlatılmış görünüş ve hareketli montaj onsuz kurulur.

## Ne zaman kullanılır

Parçaları {{tool cad.parts}} sayfasında gözden geçirdikten sonra kullan. Oradaki uyarıları önce gider. Yerine sığmayan bir parça montajı da bozar.

Parçaları önceden kurman gerekmez. Eksik olanları bu sayfa kendisi kurdurur.

## Girdiler

{{ui cadrun_tab_build}} sekmesinde şunlar vardır:

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui cadrun_col_file}} | Kurulacak dosyaların adıdır. |
| {{ui cadrun_col_what}} | Dosyanın ne için kullanıldığını söyler. |
| {{ui cadrun_col_catia}} | Dosyanın ya da kısıtın CATIA’da kurulup kurulmadığını gösterir. |
| {{ui cadrun_gap}} | Patlatılmış görünüşte komşu iki parça arasında kalan boşluktur. |
| {{ui cadpages_num_reset}} | Bu boşluğu uygulamanın değerine döndürür. |
| {{ui cadpages_folder}} | Dosyaların yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui cadpages_open_folder}} | Son işin klasörünü açar. |
| {{ui cadpages_check}} | CATIA’nın açık olup olmadığına ve yanıt verip vermediğine bakar. |
| {{ui cadpages_write}} | Betikleri yazar. CATIA’nın açık olması gerekmez. |
| {{ui cadpages_run}} | Eksik parçaları, sonra montaj dosyalarını CATIA’da kurar. |
| {{ui cadpages_stop}} | O anda kurulan dosya bitince işi durdurur. |
| {{ui cadrun_film}} | Dönen dişlilerin MP4 filmini hazırlar. |

{{shot cad_assembly_page}}

Diğer sekmeler şunlardır:

| Sekme ya da sütun | Ne gösterir? |
| --- | --- |
| {{ui cadrun_tab_compare}} | Kurulan dosyaların tasarımla karşılaştırmasını gösterir. Hangi montajı göreceğini sekmedeki listeden seçersin. |
| {{ui cadrun_tab_places}} | Her parçanın montajdaki yerini gösterir. |
| {{ui cadrun_tab_holds}} | CATIA’da parçaları yerinde tutan koşulları gösterir. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösterir. |
| {{ui cadrun_col_instance}} | Parçanın montajdaki adını gösterir. Aynı parça birkaç kez kullanılabilir. |
| {{ui cadrun_col_part}} | Hangi parça olduğunu gösterir. |
| {{ui cadrun_col_x}}, {{ui cadrun_col_y}}, {{ui cadrun_col_z}} | Parçanın yerini gösterir. z, pervane ekseni boyunca öne doğru artar. |
| {{ui cadrun_col_moved}} | Parçanın patlatılmış görünüşte ne kadar kaydığını gösterir. |
| {{ui cadrun_col_hold}} | Kısıtın türünü gösterir. |
| {{ui cadrun_col_onto}} | Parçanın hangi parçaya göre tutulduğunu gösterir. |

## Adım adım

1. {{tool cad.parts}} sayfasında bütün parçaların işaretli olduğunu gör. Montaj için başka parçaların oturduğu her parça gerekir.
2. CATIA V5’i kendin aç ve açık pencerelerini kapat.
3. Bu sayfada {{ui cadpages_check}} düğmesine (1) bas.
4. İstersen boşluğu (2) değiştir. Bu değer yalnız patlatılmış görünüşü etkiler.
5. {{ui cadpages_run}} düğmesine (3) bas. İş bitene kadar CATIA’ya dokunma.
6. {{ui cadrun_tab_compare}} sekmesine geç ve kırmızı bir satır olup olmadığına bak.

İş birkaç dakika sürer. Parçalar daha kurulmadıysa sürenin çoğu onlara gider.

### Dönen dişlileri izle

Hareketli montajı CATIA’da aç. İş klasöründeki `NASIL_CALISTIRILIR.txt` notu hangi düğmeye basacağını anlatır.

Film için {{ui cadrun_film}} düğmesine bas. CATIA resimleri çeker, uygulama onları birleştirir. Bu bir iki dakika sürer ve o sırada da CATIA’ya dokunmaman gerekir.

## Sonucu okumak

{{ui cadrun_tab_compare}} sekmesi her parçanın yerini, kısıtları ve parça sayısını kontrol eder. Değer, CATIA’da ölçülendir. Sınır, tasarımın istediği değer ya da izin verdiği en büyük farktır.

CATIA ayrıca birbirine giren parçaları arar. Buna girişim kontrolü denir ve CATIA’nın DMU Space Analysis lisansını ister. Lisans yoksa satırda {{ui page_state_not_evaluated}} yazar. O zaman girişimi CATIA’da gözle kontrol et.

Kısıt, bir parçayı diğerine göre yerinde tutan koşuldur. CATIA bir kısıtı kuramazsa parça doğru yerinde sabitlenir. Yeri doğrudur, ama komşusu kayarsa onunla birlikte kaymaz.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. {{ui cadrun_tab_places}} sekmesinde bir planet dişliyi bul. Adedi kadar satırı vardır ve x ile y değerleri birbirinden farklıdır. Çünkü planetler pervane ekseninin çevresine dizilir.

{{ui cadrun_col_moved}} sütununa da bak. Patlatılmış görünüşte parçalar pervane ekseni boyunca kayar. Planet dişliler ayrıca biraz dışa açılır.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Montaj kurulmuyor | Başka bir parçanın oturduğu parçanın kutusu boştur. | {{tool cad.parts}} sayfasında bütün parçaları işaretle. |
| İş yarıda durdu | CATIA’da bir pencere yanıt bekliyordur. | Pencereyi kapat ve düğmeye yeniden bas. Hazır dosyalar atlanır. |
| Film düğmesi çalışmıyor | Hareketli montaj henüz kurulmamıştır. | Önce {{ui cadpages_run}} düğmesine bas. |
| Bir satır kırmızı | Parça tasarımın istediği yerde değildir ya da başka bir parçaya giriyordur. | Satırdaki nedeni oku ve parçaları yeniden kur. |

- Tasarım değişirse montajı yeniden kur. Eski dosyalar kendi klasöründe kalır.
- Parçaların takılabildiğini bu sayfa göstermez. Onu {{tool cad.stages}} sayfasında gör.
