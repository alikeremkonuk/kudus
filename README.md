# Kudüs — Babil, Demo V0.4

CladioPolis Studio'nun 2D parkur ve dövüş oyunu. Bir şehir, altı dönem; bu demo ilk dönemi, Babil kuşatmasını içerir.

## ▶ Oyna
**Tarayıcıda:** https://alikeremkonuk.github.io/kudus/
Kurulum gerekmez. Bilgisayar ve klavye gerekir; ilk açılışta yaklaşık 45 MB iner. Tuşlar çalışmıyorsa oyunun içine bir kez tıkla. Kayıt o tarayıcıda durur.

**Windows'ta:** [Son sürüm](https://github.com/alikeremkonuk/kudus/releases/latest) sayfasından `Kudus-Windows.zip` dosyasını indir, klasöre çıkar, `Kudus.exe` dosyasını aç. Dosya imzalı olmadığı için Windows uyarı gösterebilir: **Ek bilgi → Yine de çalıştır**.

Atılma için `Shift` yerine `L` de kullanılabilir. Shift'e art arda beş kez basmak Windows'un Yapışkan Tuşlar penceresini açabilir.

## Oynadıktan sonra
Takıldığın, haksız bulduğun ya da sevdiğin yeri [Issues](https://github.com/alikeremkonuk/kudus/issues) bölümüne yaz. Bölgenin adını, ne olduğunu ve sonuç ekranındaki süreyi ekle.

## Projeyi açma (geliştirme)
- Godot 4.7.2 ile `project.godot` dosyasını aç, `F5` ile çalıştır (ana sahne: `scenes/ana_menu.tscn`). GL Compatibility, GDScript, 1280×720.
- Godot winget ile kuruluysa `OYNA.bat` oyunu doğrudan açar.
- **Yeni Oyun** V0.4 bölümünü baştan başlatır. **Devam Et** V0.4 kaydına döner; V0.4 kaydı yoksa V0.2 kaydını açar. **Eski Demo (V0.2)** önceki bölümü açar.

## Kontroller
| Eylem | Tuş |
|---|---|
| Hareket | `A / D` veya `← / →` |
| Zıplama (değişken yükseklik) | `W` veya `↑` |
| Kenara tutunma, tırmanma | Kenara doğru zıpla, asılıyken `W` |
| Kenardan sarkıp inme | Kenarda dururken `S` basılı |
| Halata tutunma, çıkma, inme | Halatta `W` / `S` |
| Halattan yana atlama | Yön + `W` |
| Kayma | Koşarken `S` |
| Çömelme | Dururken `S` |
| Tek yönlü ahşap platformdan inme | `S + W` (veya çift `S`) |
| Ahşap kaplı duvarda kayma, karşı duvara zıplama | Duvara yaslan, `W` |
| Halkada salınma | Halkaya zıpla (kendin tutunursun), `A / D` ile hızlan, `W` ile bırak |
| Oklu duvarda koşma | Koşarak zıpla, yönü bırakma; `W` ile ayrıl |
| Gerili bezden fırlama | Beze düşerken `W` basılı |
| 3'lü Khopesh kılıç kombosu | `Boşluk` / `Sol Tık` / `J` |
| Dalış saldırısı | Havada `S` + `Boşluk` |
| Tekme | Kayarken `Boşluk` |
| Babil bronz ciriti (3'lü sadak) | `Q` / `Sağ Tık` / `K` |
| Hızlı atılma (havada 1 kez, kısa dokunulmazlık) | `Sol Shift` / `L` |
| Şalter çekme, yazıt okuma | `F` |
| Duraklatma | `Esc` |

## Nasıl oynanır (V0.4)
Babil ordugâhından Dış Sur Kapısı'na kadar 11 bölge: Babil Ordugâhı → Kuşatma Rampası → **Kule Şantiyesi** → Yanık Teras Yamacı → Lağım Tüneli → Sarnıç ve Kova Kuyusu → **Taş Ocağı Yarığı** → Dış Hendek ve Yağ Geçidi → Gedik Kulesi → **Yanan Sur Yolu** → Dış Sur Kapısı Meydanı (Sur Komutanı).

- **Kızıl şerit öldürür.** Uçurum, ezici, kızgın yağ ve yangın tam canı da götürür; son kontrol noktasından bir saniye içinde yeniden başlarsın. Kazık, ok ve sarkaç yalnız can götürür.
- **Tuzaklar önce haber verir.** Ezicinin yere inmesini, yağın dinmesini, kazığın yükselmesini izle, sonra geç.
- **Yanan Sur Yolu'nda durma.** Yangın arkandan gelir. Ölürsen kaçış aynı noktadan temiz başlar.
- **Çevreyi kullan.** Kombonun son vuruşu ve tekme düşmanı savurur: uçuruma, kazığa ya da ezicinin altına düşen düşman sana bir cirit kazandırır.
- **Ağır kapılar** plaka ya da şalterle açılır. Bazıları bir süre sonra kapanır, oyalanma.
- **Yuvarlanan kütüğün** üstünden zıpla ya da ciritle kır. **Taş bloğu** iterek yerine oturt.
- **17 kontrol noktası** oyunu kaydeder. **3 kestirme** koşu boyunca açık kalır.
- **6 mühür** (+25 can) ve **6 gizli yazıt** kalıcı koleksiyondur, Yeni Oyun silmez. Yazıt kartlarında "Tarihî bilgi" ya da "Kurgu" etiketi yazar. Altı mühür sonuç ekranına altın çerçeve getirir.
- Kayıtlar yalnız cihazda durur ve ayrıdır: V0.4 `user://kudus_v04_kayit.json`, V0.2 `user://kudus_v02_kayit.json`. V0.3 kaydıyla bu sürümde devam edilemez; dosyası silinmez.

## Demo V0.2'den gelenler
- **Görsel dil & atmosfer:** 1280×720 el boyaması Babil/Kudüs ana menü illüstrasyonu, 2 katmanlı paralaks gün batımı ve Kudüs surları, kesme kireçtaşı/toprak/sedir ahşap dokuları, pelerin fizikli eklemli karakter çizimleri, gölgelendiriciler (hit-flash, meşale parıltısı, hasar vinyeti) ve Babil→Helenistik çağ geçişi kapı illüstrasyonları.
- **Yenilenen savaş ve hareket:** Anlık yön algılamalı 3'lü kılıç kombosu (3. vuruş kalkan kırar), kılıç hilal yayları, hitstop, ekran sarsıntısı, gecikmeli beyaz/amber can barı izi, hayalet izli dash, 3'lü cirit sadağı (yakın vuruşla hızlanan dolum) ve ölüm sekansı.
- **Telgraflı düşmanlar ve Boss:** Ucuz temas hasarı kaldırıldı. Mızraklı Savunucu, Kalkanlı Muhafız (önden bloklar; Cirit veya 3. kombo kırar, Dash ile arkasına geçilebilir), Okçu (görünür nişan hattı) ve 2 fazlı **Sur Komutanı** seçkin düşmanı.
- **4 bölgeli seviye ve kayıt:** Babil Kuşatma Kampı → Zeytinlik Vadisi ve Kırık Su Kemeri (+ yüksek yolda Gizli Tarihî Yazıt) → Hareketli platformlu Dış Hendek → Dış Sur Kapısı Meydanı. 2 ateş çanağı kontrol noktası, otomatik kayıt/devam (`user://kudus_v02_kayit.json`), kırılabilir anfora/sandıklar ve iyileşme eşyaları.
- **Ses:** 22 sentezlenmiş WAV ses efekti + döngüsel Babil rüzgâr/çerçeve davulu ambiyansı (`assets/ses/`). Tüm varlık kaynakları `assets/LISANS_KAYDI.md` içinde kayıtlıdır.

## Otomatik Test
```powershell
$godot = "Godot_v4.7.2-stable_win64_console.exe"   # bu klasörde çalıştır
& $godot --headless --path . --fixed-fps 60 -s res://tests/test_v04.gd                 # TUM V0.4 TESTLERI GECTI
& $godot --headless --path . --fixed-fps 60 -s res://tests/test_v04_regresyon.gd       # TUM V0.4 REGRESYON TESTLERI GECTI
& $godot --headless --path . -s res://tests/araclar/geometri_denetle_v04.gd           # hata 0
& $godot --headless --path . --fixed-fps 60 -s res://tests/araclar/rota_v04.gd         # ROTA V0.4 TAMAM
#   -- --yan (yan yollar: 5 yazıt, 6 mühür; 6. yazıt ana yoldadır) · -- --yavas (kovalamaca payı) · -- --dusman (yapay zekâ açık; rapor)
& $godot --headless --path . -s res://tests/test_parkur_oyuncu.gd
& $godot --headless --path . -s res://tests/test_parkur_nesneler.gd
& $godot --headless --path . --fixed-fps 60 -s res://tests/test_ileri_parkur.gd
& $godot --headless --path . --fixed-fps 60 -s res://tests/test_v04_nesneler.gd
& $godot --headless --path . -s res://tests/test_v02.gd                               # DİKKAT: V0.2 kaydını sıfırlar
# Pencereli:
& $godot --path . -s res://tests/araclar/ekran_v04.gd                                  # tests/araclar/cikti/v04/  (-- --arayuz: menü ve sonuç ekranı)
& $godot --path . -s res://tests/araclar/perf_olcum.gd -- --v04                        # --v04 yazılmazsa V0.2 ölçülür
```
Başarılı betiklerin çıkış kodu `0` olur.
