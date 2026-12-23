# Babil V0.2 performans ölçümü

20 Aralık 2026 · Godot 4.7.2 · Windows · Ryzen 7 5700U / AMD Radeon Graphics · GL Compatibility · 1280×720 pencere · 60 Hz ekran ve fizik.

## Sonuç

Son iki koşuda **119,90 ve 119,80 FPS** ölçüldü. 9.316 karede 33 ms aşımı veya fizik adımı birikmesi görülmedi. 1.084 dash karesinin en uzunu 18,61 ms sürdü. VSync açıkken çizim ve kamera düzenlemeleri 19,65 FPS’yi 59,84–59,95 FPS’ye taşıdı.

| Sürüm | VSync | FPS | %1 düşük FPS | Ort. ms | P99 ms | En uzun ms | >33 ms / kare | Dash en uzun ms | Dash >33 ms | Dash fizik birikmesi |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Önce | Açık | 19,65 | 8,27 | 50,892 | 113,431 | 140,654 | 749 / 764 | 140,654 | 84 | 86 / 86 |
| Ara 1 | Açık | 59,95 | 45,28 | 16,679 | 18,609 | 29,152 | 0 / 2330 | 22,251 | 0 | 0 / 272 |
| Ara 2 | Açık | 59,84 | 40,42 | 16,712 | 22,285 | 30,261 | 0 / 2325 | 25,180 | 0 | 2 / 270 |
| Önce | Kapalı | 26,23 | 14,24 | 38,130 | 65,883 | 81,536 | 685 / 1020 | 67,211 | 93 | 111 / 118 |
| Ara | Kapalı | 127,73 | 57,42 | 7,829 | 15,737 | 22,888 | 0 / 4964 | 22,173 | 0 | 0 / 552 |
| Son 1 | Kapalı, 120 | 119,90 | 61,09 | 8,341 | 15,093 | 22,549 | 0 / 4660 | 18,612 | 0 | 0 / 543 |
| Son 2 | Kapalı, 120 | 119,80 | 60,66 | 8,347 | 15,110 | 20,321 | 0 / 4656 | 17,937 | 0 | 0 / 541 |

| Sürüm | VSync | TIME_PROCESS ms | TIME_PHYSICS_PROCESS ms | Düğüm | Çizim çağrısı | Düşman yeniden çizimi/kare |
|---|---|---:|---:|---:|---:|---:|
| Önce | Açık | 41,6 / 67,37 | 12,86 / 31,6 | 1205,94 / 1238,0 | 668,8 / 1058,0 | 9,23 / 12,0 |
| Ara 1 | Açık | 15,23 / 20,41 | 4,84 / 12,0 | 1217,8 / 1253,0 | 435,32 / 674,0 | 2,05 / 5,0 |
| Ara 2 | Açık | 16,31 / 21,7 | 6,6 / 14,88 | 1214,26 / 1253,0 | 432,28 / 674,0 | 1,98 / 5,0 |
| Önce | Kapalı | 33,59 / 46,93 | 11,73 / 17,12 | 1200,98 / 1243,0 | 656,41 / 1059,0 | 8,72 / 12,0 |
| Ara | Kapalı | 10,31 / 14,95 | 8,17 / 19,18 | 1214,88 / 1253,0 | 425,12 / 614,0 | 1,88 / 4,0 |
| Son 1 | Kapalı, 120 | 7,08 / 17,89 | 6,43 / 12,01 | 1218,76 / 1253,0 | 436,7 / 674,0 | 1,04 / 5,0 |
| Son 2 | Kapalı, 120 | 7,5 / 14,54 | 6,52 / 10,86 | 1218,76 / 1252,0 | 436,54 / 674,0 | 1,04 / 5,0 |

İlk 3 saniye hariçtir. Her koşu yaklaşık 42 saniye sürdü. Monitör hücreleri ortalama / tepe değeridir. Godot zaman monitörleri dönemsel güncellenir ve toplanmaz. FPS toplam kare / gerçek süre, %1 düşük FPS en yavaş %1’in ortalama süresinin tersidir. Fizik birikmesi, ardışık çizimler arasında en az iki fizik adımı geçen kare sayısıdır.

### En uzun 10 kare

| Önce, VSync açık | Son 1, Windows varsayılanı | Son 2, Windows varsayılanı |
|---|---|---|
| 140,654 · 4,98 · B1 x1629 dash+hava | 22,549 · 16,24 · B2 x3935 saldiri+hava+hitstop | 20,321 · 33,51 · B3 x7096 saldiri |
| 126,409 · 6,61 · B1 x2106 saldiri+hava | 20,793 · 34,63 · B3 x7442 hareket | 19,12 · 6,02 · B1 x1870 saldiri+hava+hitstop |
| 122,138 · 6,14 · B1 x1907 hareket+hava | 20,25 · 41,77 · B4 x8129 saldiri+hava | 18,466 · 18,39 · B2 x4285 hareket |
| 118,121 · 6,02 · B1 x1876 hareket+hava | 19,388 · 4,61 · B1 x1473 hareket+hava | 18,431 · 34,63 · B3 x7442 hareket |
| 115,821 · 6,48 · B1 x2083 hareket+hava | 18,612 · 14,57 · B2 x3415 dash | 18,189 · 36,01 · B4 x8129 saldiri |
| 115,593 · 5,09 · B1 x1657 saldiri+hava | 17,993 · 8,35 · B2 x2460 hareket+hava+olum | 17,937 · 35,59 · B4 x7981 dash |
| 115,009 · 4,84 · B1 x1540 dash+hava | 17,983 · 8,37 · B2 x2460 hareket+hava+olum | 17,784 · 31,84 · B3 x6778 saldiri |
| 113,431 · 6,37 · B1 x2048 hareket+hava | 17,425 · 35,21 · B4 x7868 hareket | 17,765 · 16,22 · B2 x3935 saldiri+hava+hitstop |
| 112,028 · 6,25 · B1 x1967 dash+hava | 17,262 · 39,06 · B4 x8913 hareket | 17,693 · 31,01 · B3 x6508 saldiri |
| 109,014 · 6,72 · B1 x2130 hareket | 16,798 · 14,68 · B2 x3504 dash | 17,503 · 14,55 · B2 x3415 dash |

Her hücrede süre (ms), ölçüm zamanı (sn), bölge, oyuncunun x konumu ve olay yer alır. Olay, o sırada gözlenen durumu gösterir. B1 kamp, B2 vadi, B3 hendek ve rampalar, B4 arenadır.

## Bulgular ve değişiklikler

- **Görüş dışı çizim.** VSync kapalı sabit kampta uzak düşmanların görsel güncellemelerini durdurmak medyanı 37,47 ms’den 13,59 ms’ye indirdi. [dusman_gorsel.gd:156](../../scripts/dusman_gorsel.gd#L156) görüş payıyla çiziyor, nişan ışınını ve son temizleme karesini koruyor. [Poz hesabını](../../scripts/dusman_gorsel.gd#L122) 60 Hz fizik adımına bağlamak 120 FPS sınırında aynı kareye düşen ortalama düşman çizimini 1,95’ten 1,04’e indirdi. Yapay zekâ ve çarpışmalar sürüyor. [can_esya.gd:62](../../scripts/can_esya.gd#L62) uzakta yalnız çizimi atlıyor.
- **Sabit nesneler.** Aynı deneyde kırılabilirlerin görsel güncellemesini durdurunca 13,59 → 10,89 ms ölçüldü. [yikilabilir.gd:40](../../scripts/yikilabilir.gd#L40) gövdeyi yalnız hasar animasyonunda yeniliyor. [yikilabilir.gd:376](../../scripts/yikilabilir.gd#L376) şifa parıltısını ayırıyor.
- **GL çizim maliyeti.** 400 şekillik ayrı deneyde daire 13,09 ms / 400 çağrı, dörtgen poligon 10,91 ms / 400 çağrı, kenar yumuşatmalı çoklu çizgi 22,47 ms / 1200 çağrı verdi. Aynı sayıda dörtgen `draw_primitive` ile 1,89 ms / 1 çağrı, düz çizgiler 2,55 ms / 1 çağrı sürdü. [hizli_cizim.gd:7](../../scripts/hizli_cizim.gd#L7) ortak daire maskesi, üçgenler ve çizgi parçaları kullanıyor. [karakter_gorsel.gd:637](../../scripts/karakter_gorsel.gd#L637), [dusman_gorsel.gd:1291](../../scripts/dusman_gorsel.gd#L1291), [mermi.gd:233](../../scripts/mermi.gd#L233) ve [efekt_yoneticisi.gd:249](../../scripts/efekt_yoneticisi.gd#L249) bu maliyeti azaltıyor.
- **Dash izi.** [efekt_yoneticisi.gd:380](../../scripts/efekt_yoneticisi.gd#L380) dört hayaleti birer kez çiziyor ve saydamlığı kalan süre oranının karesiyle azaltıyor. 10 tekrarda dört iz için çizim sayısı 24–31’den 4’e düştü. Dördünü oluşturmak toplam 0,44–0,71 ms sürdü. Genel bir efekt veya mermi havuzu eklenmedi.
- **Kamera.** [project.godot:75](../../project.godot#L75) fizik interpolasyonunu açıyor. [oyuncu.tscn:21](../../scenes/oyuncu.tscn#L21) kamerayı fiziğe bağlıyor. Yumuşatma hızı 9 olarak kaldı. Işınlama deneyinde hedef 3675 iken ilk kamera merkezi 847’ydi. Önce `align()` çağrılınca ilk karede 3675 oldu. [oyuncu.gd:660](../../scripts/oyuncu.gd#L660), [babil_v02.gd:160](../../scripts/babil_v02.gd#L160), [komutan_boss.gd:95](../../scripts/komutan_boss.gd#L95) ve [mermi.gd:34](../../scripts/mermi.gd#L34) konum sıçramalarını sıfırlıyor. [karakter_gorsel.gd:123](../../scripts/karakter_gorsel.gd#L123) yön dönüşünde yalnız görselin interpolasyonunu sıfırlıyor.
- **Ses.** [ses_yoneticisi.gd:36](../../scripts/ses_yoneticisi.gd#L36) kısa WAV efektlerini mevcut önbelleğe alıyor. 10 oynatıcı zaten havuzdaydı. İlk dash sesi 2,37–3,14 ms, tekrarları 0,12–0,24 ms sürüyordu. Ön yüklemeden sonra ilk çağrı 0,20 ms sürdü.

VSync kapalı ara ölçümde ilk vuruş parlaması 3,80 ms, tekrarları 3,77–9,17 ms sürdü. Shader ısıtması için kanıt çıkmadı. 10 bin oyuncu grubu sorgusu yaklaşık 5,4 ms sürdü. Sabit sahnede arka plan tek başına 1,81 ms, boş pencere 0,70 ms ölçüldü. Arka plan her karede baştan kurulmuyor. Ana döngüde sürekli günlük çıktısı görülmedi. Vuruş duraklamasının süresi ve zaman ölçeği korundu. Son iki koşuda hitstop sırasında ölçülen 291 karede de 33 ms aşılmadı.

## Tekrar çalıştırma ve doğrulama

[perf_olcum.gd:56](perf_olcum.gd#L56) 6 × 420 fizik adımında sağa koşma, zıplama, dash, saldırı, cirit ve arenada yön değiştirme girdilerini üretir. Beş kesit geçişi ve ölüm kareleri dahildir. Her kesit sabit konumdan başlar. Kesitler arasında can ve düşman durumu sıfırlanmaz. Kayıt yazımı ölçümde devre dışıdır. [Satır 84](perf_olcum.gd#L84) ardışık `frame_post_draw` zamanlarını tutar. CSV ölçümden sonra yazılır. Aynı rota başlangıç kopyasında ve düzenlenen projede kullanıldı. Ara satırları çizim ve kamera değişikliklerinden sonra, ses önbelleği, Windows sınırı ve düşman pozlarının fizik adımına bağlanmasından önceki koşulardır.

```powershell
# Kudus/oyun dizininde
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$d = Join-Path $env:TEMP 'KudusPerf_20261220'
& $godot --path . -s res://tests/araclar/perf_olcum.gd -- "--csv=$env:TEMP/babil.csv"
# PERF OLCUM TAMAM
# Sınırsız karşılaştırma, öncesi için --path $d ve ara sürüm için --path . ile alındı.
& $godot --disable-vsync --path . -s res://tests/araclar/perf_olcum.gd -- "--csv=$env:TEMP/babil_free.csv"
# PERF OLCUM TAMAM
# Aşağıdaki iki mevcut betik kaydı sıfırlar. Çalıştırmadan önce kaydı yedekleyin.
& $godot --headless --path . -s res://tests/test_v02.gd
# TUM V0.2 TESTLERI GECTI
& $godot --path . -s "$d/ekran_goruntusu_al.gd"
# TUR 2 EKRAN GORUNTULERI TAMAM
```

`$d` geçici ölçüm dizinidir (`%TEMP%\KudusPerf_20261220`). [Ekran görüntüsü betiğinin](ekran_goruntusu_al.gd) yalnız çıktı öneki geçici kopyada değiştirildi. Kamp, dövüş, su kemeri, avlu, boss ve çağ geçişi görüntülerinde yeni belirgin bozulma görülmedi. Üç doğrulama komutu da 0 çıkış koduyla tamamlandı. Mevcut kayıt geri yüklendi ve SHA-256 özeti eşleşti. Oynanış sabitleri, yerleşim, kontroller, kayıt biçimi ve entegrasyon testi korunuyor.

**Sınırlar.** Kare süreleri motorun çizim aralığıdır. Monitöre fiziksel sunum gecikmesi, soğuk sürücü önbelleği ve farklı donanımlar ölçülmedi. Konturların köşelerinde ve daire kenarlarında piksel düzeyinde fark olabilir. Sınırsız ara koşuda 127,73 FPS ölçüldü. Daha fazla gereksiz çizimi önlemek ve 60 Hz fizik başına iki çizimi hedeflemek için Windows’ta [120 FPS sınırı](../../project.godot#L7) ve [kapalı VSync](../../project.godot#L24) seçildi. VSync kapalı olduğundan bazı ekranlarda yırtılma görülebilir. 60 Hz panel fiziksel olarak saniyede en fazla 60 tam kare gösterir.
