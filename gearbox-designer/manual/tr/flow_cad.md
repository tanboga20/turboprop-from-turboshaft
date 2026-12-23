# Parçaları ve montajı çizmek

Şimdiye kadar tasarım sayılardan oluşuyordu. Bu aşamada sayılar parçalara dönüşür. Uygulama parçaları CATIA V5’te kurar, sonra kurulan parçayı ölçüp tasarımla karşılaştırır.

## CATIA yoksa

CATIA olmadan da bu aşamadan yararlanabilirsin. Uygulama her parça için bir betik yazar. Betik, CATIA’ya parçayı adım adım çizdiren küçük bir programdır. Onu CATIA olan bir bilgisayarda çalıştırabilirsin.

DXF dosyaları, parça listesi, montaj aşamaları ve {{tool cad.sketch}} da CATIA istemez.

## Hangi sayfalar?

| Sıra | Sayfa | Ne yaparsın? |
| --: | --- | --- |
| 1 | {{tool cad.numbering}} | Parça numaralarının biçimini belirlersin. |
| 2 | {{tool cad.parts}} | Rulmanları seçer, parçaları kurarsın. |
| 3 | {{tool cad.partedit}} | Bir parçayı kendin değiştirirsin. |
| 4 | {{tool cad.assembly}} | Parçaları yerlerine koyarsın. |
| 5 | {{tool cad.stages}} | Kutunun toplanabildiğini adım adım görürsün. |
| 6 | {{tool cad.export}} | Başka programlar için STEP, IGES, STL ve DXF dosyaları yazarsın. |
| 7 | {{tool cad.bom}} | Bütün parçaların listesini alırsın. |

{{tool cad.link}} sayfası CATIA’nın yanıt verip vermediğini gösterir. Bir iş yarıda kalırsa önce oraya bak.

## Hangi sırayla?

### 1. Numaraları baştan belirle

Parça numarası dosya adlarına, listelere ve üretim belgelerine yazılır. Sonradan değiştirirsen eski dosyalarla yenileri birbirini tutmaz. Bu yüzden önce {{tool cad.numbering}} sayfasında projenin adını yaz.

### 2. Rulmanları seç

{{shot flow_cad_parts}}

{{tool cad.parts}} sayfasında bazı rulmanlar {{ui cad_representative}} görünebilir. Böyle bir rulman henüz seçilmemiştir, ölçüleri kaba bir kuraldan gelir. {{ui cadpages_select_bearings}} düğmesi (1) her yer için yükü yeten bir katalog rulmanı bulur. Mil ve yuva ölçüleri de ona göre yenilenir.

### 3. Uyarıları oku

Parçaları kurmadan önce uyarılar sekmesine bak. Orada birbirine değen, çok ince kalan ya da yerine sığmayan parçalar yazar. Onları şimdi düzeltmek, kurulmuş bir modelde düzeltmekten kolaydır.

### 4. Gerekirse bir parçayı değiştir

{{tool cad.partedit}} sayfasında bir mile kama kanalı ekleyebilir ya da bir dişlinin orta bölümünü hafifletebilirsin. Her değişiklik hemen çizilir ve kontrol edilir. Bir kesit zayıflarsa sayfa seni onun dayanımını hesaplayan sayfaya götürür.

Asıl tasarım değişmez. Uygulama yalnız senin değişiklik listeni saklar.

### 5. Parçaları kur ve karşılaştır

1. CATIA’yı aç. Uygulama onu kendisi başlatmaz.
2. {{ui cadpages_check}} düğmesiyle yanıt verdiğini gör.
3. {{ui cadpages_run}} düğmesine bas. İş bitene kadar CATIA’ya dokunma, çünkü fareyle yaptığın bir seçim betiği şaşırtabilir.
4. Karşılaştırma tablosuna bak. CATIA’da ölçülen değer tasarımın istediği değerle uyuşmalıdır.

### 6. Montajı kur

{{tool cad.assembly}} sayfası üç dosya yazar: montaj, patlatılmış görünüş ve dişlileri dönen montaj. Patlatılmış görünüşte parçalar eksen boyunca ayrılır. Böylece her birini görürsün.

### 7. Toplanabildiğini gör

{{tool cad.stages}} sayfası her parçayı sırasıyla yerine koyar. Her adımda parçanın nasıl takıldığı ve hangi aletin gerektiği yazar. Toplanamayan bir tasarım, dayanımı ne kadar iyi olursa olsun üretilemez.

## Vereceğin kararlar

| Karar | Neye bakarsın? |
| --- | --- |
| Rulmanı katalogdan mı, siparişle mi alacaksın? | Seçilen satırın türüne ve bulunabildiğine. |
| Bir parçayı hafifletecek misin? | Kazandığın kütleye ve zayıflayan kesite. |
| Hangi dosya biçimini vereceksin? | Dosyayı alacak kişinin programına. STEP katı modeli taşır, STL yalnız yüzeyi üçgenlerle anlatır. |

## Devam etmeden önce

- Hiçbir rulman {{ui cad_representative}} kalmamalıdır.
- Her parçanın karşılaştırması uygun olmalıdır.
- Montaj aşamalarında takılamayan bir parça olmamalıdır.
- Tasarım değişmişse parçaları yeniden kurmalısın. Eski dosyalar silinmez, yeni iş yeni bir klasöre yazılır.

> Dikkat: Bu model bir ön tasarım modelidir. Neyin çizildiğini ve neyin eksik olduğunu {{ui cadpages_tab_coverage}} sekmesi yazar.

## Sonraki aşamaya ne geçer?

Üretim sayfaları parçaları buradan alır. Numaraların, seçtiğin rulmanlar ve parça düzenleyicideki değişikliklerin oraya kendiliğinden geçer. Sonraki bölüm: {{ref flow_production}}.
