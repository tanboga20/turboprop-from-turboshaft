# Sürüm notları

[Türkçe](#türkçe) · [English](#english)

## Türkçe

### 1.0.0

Bu, uygulamanın ilk tam sürümüdür. Bundan önce herkese açık olan sürüm 0.3.0'dı. Bu bölüm o sürümden sonra gelen her şeyi anlatır.

**Sonuçlar neden farklı?**

Aynı motor için 0.3.0'dan farklı bir tasarım ve farklı bir kütle çıkabilir. Bunun nedenleri şunlardır:

- Dişlilerin ömrü artık bütün görev profiliyle hesaplanır.
- Planetler arasındaki yük paylaşımı planet sayısına göre alınır.
- 2 mm'den küçük modüller de denenir.
- Kütle, çizilen parçaların kendisinden hesaplanır.
- Miller ve rulmanlar çalışma sıcaklığına göre yeniden boyutlandırılır.

**Tasarım**

- Hedefler sayfası en hafif yerine başka bir hedefe göre de arar. Hedef verim, ömür, boyut, maliyet, dayanım ya da sessizlik olabilir. Hedef araması saate göre değil, yapılan hesabın miktarına göre biter, bu yüzden her bilgisayar aynı tasarımı bulur.
- Tam denetim sayfası tasarımı havacılıkta aranan koşullarla karşılaştırır. Sağlanmayan koşulun nedenini ve çaresini yazar. Pervane milinin yörünge dönmesini (whirl) ve dişli gövdelerinin titreşimini de hesaplar. Yörünge dönmesinin hesabı rulmanların esnemesini de katar. Gövdenin esnemesi sonucu değiştirebilecekse satır bunu yazar ve ANSYS paketine yollar.
- Dişli gövdesinin titreşimi için veri yetmiyorsa uygulama bunu açıkça yazar. Güvenli kalınlığı ve ekleyeceği kütleyi söyler. Bir düğmeyle o değişikliği denersin, iki tasarımı yan yana görürsün ve hangisinin kalacağına sen karar verirsin.
- Tam denetim, motorun teslim testinde izin verilen en büyük titreşime gövdenin dayanıp dayanmadığını söyler. Dayandığı gösterilemiyorsa motor testinde ölçülen titreşimin en çok ne kadar olabileceğini yazar. Gövdenin kavrama frekansında dayandığı ivmeyi de verir.
- Arıza analizi sayfası her parçanın nasıl arızalanabileceğini, sonra ne olacağını ve tasarımın bunu nasıl önlediğini gösterir. Tek bir arızanın uçağı tehlikeye atıp atamayacağını da söyler.
- Planet jantının, halka jantının ve çark perdesinin kalınlığını istersen sen verirsin. Boş bırakırsan uygulama seçer.
- Parçaların durumu sayfası her parça için hangi adımın bittiğini gösterir. Bir şey değişince neyi yeniden doğrulayacağını yazar.
- Daha önce hesapladığın bir tasarım aynı girdilerle hemen açılır. Örnek motorların tasarımları uygulamayla hazır gelir.
- Sayfalar ilk açılışlarında hazırlanır ve bir girdi değişince yalnız ondan etkilenen adımlar yeniden hesaplanır, bu yüzden daha az beklersin.
- "Neden değişti?" sayfası iki hesabın farkını adım adım anlatır.
- Malzemeler sayfası her parçanın malzemesini ve neden seçildiğini gösterir.
- Aksesuarlar sayfasında pompaları, jeneratörü ve regülatörleri seçersin. Uygulama onları çeviren ikinci dişli kutusunu da boyutlandırır.
- Duyarlılık sayfası her girdinin tasarımı ne kadar değiştirdiğini gösterir.
- Motorun eksik verileri bir panelde görünür. Orada değeri girer, tahmini kullanır ya da onsuz devam edersin.
- Planetler için kaymalı yatak seçilebilir.

**Hesaplar**

- Yeni sayfalar: verim ve ısı, yağlama sistemi, sıcaklık ve genleşme, yağ filmi ve yenme, gürültü, özel durumlar.
- Pervane palı sayfası motorun ve uçağın için bir pal hesaplar ya da NACA'nın ölçtüğü bir pervaneyi ölçekler. İtkiyi, verimi, kütleyi ve göbeğe gelen yükü verir. Hesabın ölçümden ne kadar saptığı da sayfada yazar.
- Ölçüler için yeni sayfalar: ISO geçmeleri, geometrik toleranslar, tolerans yığılması.

**İleri analiz**

- Diş dibi, planet taşıyıcı ve gövde sonlu elemanlar yöntemiyle (FEA) kendi tasarımın için hesaplanır.
- Isınan gövdenin şekil değiştirmesi ve güç hattının burulma titreşimi için birer sayfa vardır.
- Örnek motorların FEA sonuçları uygulamayla birlikte gelir.
- ANSYS paketi sayfası gövdeyi ANSYS'te çözen hazır bir klasör yazar. ANSYS'in sonucunu uygulamanınkiyle karşılaştırır. Klasör gövdenin sıcaklığını ve ısıl şekil değiştirmesini de çözer. Bir başka dosyası gövdeyi pervane mili ve dönen pervaneyle birlikte çözer. Böylece rulmanlar ve gövde esnerken kritik devrin nereye indiğini görürsün.

**CAD ve montaj**

- Bütün parçalar ve montaj CATIA V5'te kurulur ve tasarımla karşılaştırılır.
- Cıvatalar, somunlar, pullar ve pimler CATIA'nın standart parça kataloğundan montaja eklenir ve montaj sırası her parçayı yalnız geçebileceği yerden takar.
- Pervane akışı sayfası, palın etrafındaki akışı Ansys Fluent'te çözen hazır bir klasör yazar. Fluent'in itkisi ve torku uygulamanınkiyle yan yana gelir. Dayanım hesabı için yükler de yazılır.
- Gövdenin duvarları en az kütle için boyutlandırılır.
- Parça düzenleyicide bir mili, pimi ya da dişliyi kendin değiştirirsin.
- Teknik resimler, parça listesi, parça numaraları ve montaj aşamaları hazırlanır.
- Modeller STEP, IGES, STL ve DXF dosyası olarak yazılır.
- Çizim çalışma alanında tasarımdan bağımsız bir çizim yapabilirsin.

**Üretim ve bakım**

- Yeni sayfalar: üretim rotası, ısıl işlem, imalat uygunluğu, muayene planı, malzeme kataloğu, maliyet ve süre, çubuk kesim planı, üretim föyü, bakım planı.

**Raporlar ve yardım**

- Üretim paketi, tasarımın çıktılarını tek klasörde toplar.
- Sözlük uygulamadaki terimleri, kısaltmaları ve sembolleri açıklar.
- Kullanım kılavuzu iki dildedir ve her sayfayı anlatır.
- Uygulama üç biçimde indirilir: kurulum dosyası, ZIP ve MATLAB eklentisi.

### 0.4.0

Bu sürüm ayrıca yayımlanmadı. Yenilikleri 1.0.0 bölümünde yazar.

### 0.3.0

Sayfalar sol menüde toplandı ve Ctrl+K ile aranır. Altta bir durum çubuğu vardır. Yeni hesap sayfaları: dişli çifti, planet kademesi, rulman ömrü, kaymalı yatak, mil, mil–göbek bağlantıları, cıvatalı bağlantı. Sonuçları CSV, Excel ve PDF olarak kaydedilir. Bütün sonuçlar tek bir Excel çalışma kitabına da yazılır. Dişliler üç boyutlu görünümde gerçek oranlarıyla döner. Tasarımın uyarıları ve kapsamı gösterilir. Doğrulama sayfası eklendi. Çalışma bir proje dosyasına kaydedilir ve uygulama kapanırsa kurtarma kopyasından açılır. Pencere ayarları hatırlanır. Hakkında penceresi ve hata raporu eklendi.

### 0.2.0

Dişli kutusu beş düzende denenir (M0–M4) ve en hafif tasarım otomatik seçilir. Düzenler bir tabloda karşılaştırılır. Önceki hesaplar geçmişte saklanır. Örnek dişli kutuları listeden seçilir. Tasarım üç boyutlu görünür ve fareyle döndürülür.

### 0.1.0

İlk sürüm. Motor, pervane ve sınırlar üç adımda girilir. Her girdinin izin verilen aralığı ve çelişen girdiler ekranda görünür. Uygulama ilk örneğin dişli kutusunu boyutlandırır. Bu kutuda bir dişli çifti ve bir planet kademesi vardır. Her hesap adımı formülü ve kaynağıyla gösterilir. HTML raporu, görseller ve MATLAB betiği kaydedilebilir. Örneğin sonlu eleman sonuçları ve denemelik bir .exe dosyası da bu sürümle geldi.

## English

### 1.0.0

This is the first complete version of the app. The version that was public before it was 0.3.0. This section describes everything that came after that version.

**Why are the results different?**

The same engine can give a different design and a different mass than in 0.3.0. These are the reasons:

- The life of the gears is now calculated with the whole mission.
- The load sharing between the planets depends on the number of planets.
- Modules smaller than 2 mm are tried too.
- The mass is calculated from the drawn parts themselves.
- The shafts and bearings are sized again for their working temperature.

**Design**

- The goals page also searches for a goal other than the lightest design. The goal can be efficiency, life, size, cost, strength or low noise. A goal search ends by the amount of calculation, not by the clock, so every computer finds the same design.
- The full check compares the design with the conditions asked for in aviation. It gives the reason and the remedy for a condition that is not met. It also calculates the whirl of the propeller shaft and the vibration of the gear bodies. The whirl includes the give of the bearings. If the give of the housing could change the result, the row says so and points to the ANSYS package.
- When the data does not settle the vibration of a gear body, the app says so openly. It gives the safe thickness and the mass it adds. You can change that thickness and try it with one button. The app shows the mass, the conditions and the vibration of both designs side by side. You decide which one stays, and one click brings the old one back.
- The full check says whether the housing stands the largest vibration that the acceptance test of an engine allows. Where this cannot be shown, it says how large the vibration measured in the engine test may be. It also gives the acceleration the housing stands at the mesh frequency.
- The page Failure analysis shows how each part can fail, what happens then and how the design prevents it. It also says whether a single failure can endanger the aircraft.
- You can give the thickness of the planet rim, the ring rim and the wheel web yourself. Leave them empty and the app chooses.
- The page Status of the parts shows for each part which step is finished. When something changes, it says what to verify again.
- A design you calculated before opens at once for the same inputs. The designs of the example engines come ready with the app.
- A page is prepared when you first open it, and after a change only the steps that it affects are calculated again, so you wait less.
- The page "Why did it change?" explains the difference between two calculations step by step.
- The materials page shows the material of every part and why it was chosen.
- On the accessories page you choose the pumps, the generator and the governors. The app also sizes the second gearbox that drives them.
- The sensitivity page shows how much each input changes the design.
- The missing data of an engine is shown in a panel. There you enter a value, use an estimate or go on without it.
- Plain bearings can be chosen for the planets.

**Calculations**

- New pages: efficiency and heat, lubrication system, temperature and expansion, oil film and scuffing, noise, special cases.
- The propeller blade page calculates a blade for your engine and aircraft or scales a propeller that NACA measured. It gives the thrust, the efficiency, the mass and the load at the hub. The page also says how far the calculation lies from the measurements.
- New pages for dimensions: ISO fits, geometric tolerances, tolerance stack-up.

**Advanced analysis**

- The tooth root, the planet carrier and the housing of your own design are calculated by finite element analysis (FEA).
- There is one page for the deformation of the hot housing and one for the torsional vibration of the drive train.
- The FEA results of the example engines come with the app.
- The ANSYS package page writes a ready folder that solves the housing in ANSYS. It compares the result of ANSYS with that of the app. The folder also solves the temperature and the thermal deformation of the housing. Another file in it solves the housing together with the propeller shaft and the turning propeller. So you see how far the critical speed falls when bearings and housing give.

**CAD and assembly**

- All the parts and the assembly are built in CATIA V5 and compared with the design.
- The bolts, nuts, washers and pins come into the assembly from the catalogue of standard parts of CATIA, and the order of assembly puts a part only where it can pass.
- The page for the flow round the propeller writes a ready folder that solves it in Ansys Fluent. The thrust and torque of Fluent stand beside those of the app. The loads for a strength analysis are written too.
- The walls of the housing are sized for the least mass.
- In the part editor you change a shaft, a pin or a gear yourself.
- Drawings, a parts list, part numbers and assembly stages are prepared.
- The models are written as STEP, IGES, STL and DXF files.
- In the drawing workspace you can make a drawing that does not depend on a design.

**Production and maintenance**

- New pages: manufacturing route, heat treatment, manufacturability, inspection plan, material catalogue, cost and time, bar cutting plan, production sheet, maintenance plan.

**Reports and help**

- The production package gathers the outputs of the design in one folder.
- The glossary explains the terms, abbreviations and symbols of the app.
- The user manual is in two languages and describes every page.
- The app can be downloaded in three forms: an installer, a ZIP file and a MATLAB add-on.

### 0.4.0

This version was not published separately. What it added is in the section on 1.0.0.

### 0.3.0

The pages stand in a menu on the left and are searched with Ctrl+K. There is a status bar at the bottom. New calculation pages: gear pair, planetary stage, bearing life, plain bearing, shaft, shaft–hub connections, bolted joint. Their results are saved as CSV, Excel and PDF. All the results also go into one Excel workbook. In the three-dimensional view the gears turn at their true ratios. The warnings and the scope of the design are shown. The validation page is new. The work is saved in a project file, and it opens from a recovery copy if the app closes unexpectedly. The window settings are remembered. The About window and the error report are new.

### 0.2.0

The gearbox is tried in five arrangements (M0–M4), and the lightest design is chosen automatically. The arrangements are compared in a table. Earlier calculations are kept in the history. Example gearboxes are chosen from a list. The design is shown in three dimensions and turned with the mouse.

### 0.1.0

First release. The engine, the propeller and the limits are entered in three steps. The allowed range of each input and conflicting inputs show on the screen. The app sizes the gearbox of the first example. This gearbox has a gear pair and a planetary stage. Every calculation step is shown with its formula and source. The HTML report, the figures and the MATLAB script can be saved. The finite-element results of the example and a trial .exe file came with this release too.
