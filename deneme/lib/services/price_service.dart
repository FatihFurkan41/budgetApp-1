import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/investment.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PriceService {
  // Önbellek süresini 15 dakika olarak ayarlıyoruz
  final Duration _cacheDuration = const Duration(minutes: 15);

  Future<double> getLivePrice(String symbol) async {
    final cleanSymbol = symbol.toUpperCase().trim();

    // 1. Önbellekten (FlutterSecureStorage) kontrol et
    const storage = FlutterSecureStorage();
    final cachedPriceKey = 'price_cache_$cleanSymbol';
    final cachedTimeKey = 'time_cache_$cleanSymbol';

    final cachedPriceStr = await storage.read(key: cachedPriceKey);
    final cachedTimeStr = await storage.read(key: cachedTimeKey);

    if (cachedPriceStr != null && cachedTimeStr != null) {
      final cachedTime = DateTime.parse(cachedTimeStr);
      final difference = DateTime.now().difference(cachedTime);

      // Son güncellemenin üzerinden 15 dakika GEÇMEDİYSE API'ye gitme, eski veriyi göster
      if (difference < _cacheDuration) {
        print('$cleanSymbol için önbellekteki veri kullanılıyor. Kalan süre: ${(_cacheDuration - difference).inMinutes} dk');
        return double.parse(cachedPriceStr);
      }
    }

    // 15 dakikayı geçtiyse veya daha önce hiç alınmadıysa API'ye git
    double price = 0.0;
    try {
      print('$cleanSymbol için API\'den yeni veri çekiliyor...');

      if (cleanSymbol == 'USD' || cleanSymbol == 'EUR' || cleanSymbol == 'GBP') {
        // --- DÖVİZ: Frankfurter API ---
        price = await _fetchFiatPrice(cleanSymbol);
      } 
      else if (cleanSymbol == 'BTC' || cleanSymbol == 'ETH' || cleanSymbol == 'BITCOIN' || cleanSymbol == 'ETHEREUM') {
        // --- KRİPTO: CoinGecko API ---
        price = await _fetchCryptoPrice(cleanSymbol);
      } 
      else if (cleanSymbol == 'GA' || cleanSymbol == 'CA' || cleanSymbol == 'ONS') {
        // --- ALTIN ---
        // Frankfurter API ile USD/TRY kurunu alıyoruz, Gold API'den (veya Yahoo/Binance'den) ons altın fiyatını almak için yine alternatif bir yol gerekli.
        // Konsept olarak altın fiyatları da dövize veya diğer apiye bağlı olabilir, örnek için Yahoo'dan ons verisi kalsın, usdTRY frankfurter'dan alınsın:
        final onsUsdPrice = await _fetchYahooFinancePrice('GC=F'); 
        final usdTryPrice = await _fetchFiatPrice('USD');
        
        final gramAltinTl = (onsUsdPrice / 31.1034768) * usdTryPrice;
        
        if (cleanSymbol == 'GA') price = gramAltinTl;
        else if (cleanSymbol == 'CA') price = gramAltinTl * 1.605; 
        else price = onsUsdPrice;
      }
      else {
          // Hisseler kaldırıldı, desteklenmeyen bir tür girilirse 0 döner
          print('Desteklenmeyen yatırım sembolü: $cleanSymbol');
      }

      // 3. Fiyat başarıyla alındıysa kalıcı önbelleğe (FlutterSecureStorage) kaydet
      if (price > 0) {
        await storage.write(key: cachedPriceKey, value: price.toString());
        await storage.write(key: cachedTimeKey, value: DateTime.now().toIso8601String());
        print('$cleanSymbol yeni fiyat kaydedildi: $price ₺');
      } else if (cachedPriceStr != null) {
        // Eğer API'den hata yüzünden 0 döndüyse ve önbellekte varsa, eski fiyatı fallback olarak döndür
        print('$cleanSymbol API hata verdi, fallback olarak son kayıtlı fiyat kullanılıyor.');
        return double.parse(cachedPriceStr);
      }

      return price;
    } catch (e) {
      print('Fiyat cekerken hata: $cleanSymbol -> $e');
      if (cachedPriceStr != null) {
        return double.parse(cachedPriceStr);
      }
      return 0.0;
    }
  }

  /// Calculates the total live value of a portfolio of investments
  Future<double> calculateTotalPortfolioValue(List<Investment> investments) async {
    double total = 0.0;
    for (var inv in investments) {
      final livePrice = await getLivePrice(inv.symbol);
      total += (livePrice * inv.amount);
    }
    return total;
  }

  // ==========================================
  // API GATHERING METHODS
  // ==========================================

  Future<double> _fetchFiatPrice(String symbol) async {
    try {
      // Frankfurter API: https://api.frankfurter.app/latest?from=USD&to=TRY
      final response = await http.get(Uri.parse('https://api.frankfurter.app/latest?from=$symbol&to=TRY'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return (data['rates']['TRY'] as num).toDouble();
      }
    } catch (e) {
      print('Döviz API hatası ($symbol): $e');
    }
    return 0.0;
  }

  Future<double> _fetchCryptoPrice(String symbol) async {
    try {
      // CoinGecko API istedigi ID isimleri
      String cgId = "bitcoin";
      if (symbol == 'ETH' || symbol == 'ETHEREUM') {
         cgId = "ethereum";
      }

      // CoinGecko API: https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum&vs_currencies=try
      final response = await http.get(Uri.parse('https://api.coingecko.com/api/v3/simple/price?ids=$cgId&vs_currencies=try'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return (data[cgId]['try'] as num).toDouble();
      }
    } catch (e) {
      print('Kripto API hatası ($symbol): $e');
    }
    return 0.0;
  }

  // Altın ONS fiyatını çekmek için geçici olarak (Hisseler kalksa da altın için Yahoo kalabilir)
  Future<double> _fetchYahooFinancePrice(String ticker) async {
    try {
      final url = 'https://query1.finance.yahoo.com/v8/finance/chart/$ticker?interval=1d&range=1d';
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final meta = data['chart']['result'][0]['meta'];
        return (meta['regularMarketPrice'] as num).toDouble();
      }
    } catch (e) {}
    return 0.0;
  }
}
